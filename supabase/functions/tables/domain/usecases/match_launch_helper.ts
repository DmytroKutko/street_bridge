import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import {
  createTableSession,
  type PlayerSeat,
  startFirstMatch,
  type TableSessionState,
} from "../../../_shared/game_rules/index.ts";
import {
  buildMultiplayerPlayerView,
  buildPersistedPublicState,
  type MultiplayerPlayerView,
  type PersistedMatchPrivateState,
  serializeMultiplayerPlayerView,
} from "../../../_shared/multiplayer/index.ts";
import type {
  RealtimeBroadcaster,
  RealtimeBroadcastMessage,
} from "../../../_shared/realtime/broadcaster.ts";
import type {
  SeatedPlayer,
  StartMatchResult,
  TableInvite,
} from "../entities/table.ts";
import type { TableRepository } from "../repositories/table_repository.ts";

export interface LaunchMatchParams {
  readonly repository: TableRepository;
  readonly broadcaster: RealtimeBroadcaster;
  readonly tableId: string;
  readonly hostUserId: string;
  readonly players: readonly SeatedPlayer[];
  readonly nextMatchNumber: number;
  readonly leadSeatIndex: number;
  readonly rngSeed: number;
  readonly nowIso: string;
  readonly generateSecret: () => string;
  readonly cancelledInvites?: readonly TableInvite[];
}

/**
 * Shared pure launch pipeline for both `start` and `play-again`:
 * builds a fresh `TableSessionState` strictly from currently seated players
 * while preserving their cumulative `tableLosses`, persists `matches` +
 * `match_private_states`, updates `tables.status = 'playing'`, and broadcasts
 * `match_started` plus per-player private `player_state_synced` views.
 */
export async function launchFreshMatch(
  params: LaunchMatchParams,
): Promise<Result<StartMatchResult, BackendError>> {
  const {
    repository,
    broadcaster,
    tableId,
    hostUserId,
    players,
    nextMatchNumber,
    leadSeatIndex,
    rngSeed,
    nowIso,
    generateSecret,
    cancelledInvites = [],
  } = params;

  const seats: PlayerSeat[] = players.map((player) => ({
    seatIndex: player.seatIndex,
    userId: player.userId,
    displayName: player.displayName,
    ...(player.isBot ? { isBot: true } : {}),
  }));
  // Bots have no client: no private hand channel and no per-seat sync.
  const humans = players.filter((player) => !player.isBot);

  const sessionRes = createTableSession({ tableId, hostUserId, seats });
  if (!sessionRes.ok) {
    return err(backendError("INTERNAL_ERROR", sessionRes.message));
  }

  const startedRes = startFirstMatch(sessionRes.value, rngSeed, leadSeatIndex);
  if (!startedRes.ok || !startedRes.value.match) {
    return err(
      backendError(
        "INTERNAL_ERROR",
        startedRes.ok ? "Match failed to initialize." : startedRes.message,
      ),
    );
  }

  const preservedTableLosses: Record<number, number> = {};
  for (const player of players) {
    preservedTableLosses[player.seatIndex] = player.tableLosses;
  }

  const finalSession: TableSessionState = {
    ...startedRes.value,
    tableLosses: preservedTableLosses,
    match: {
      ...startedRes.value.match,
      matchNumber: nextMatchNumber,
    },
  };

  const playerChannelSecrets: Record<string, string> = {};
  for (const player of humans) {
    playerChannelSecrets[player.userId] = generateSecret();
  }

  const publicState = buildPersistedPublicState(finalSession);
  const privateState: PersistedMatchPrivateState = {
    session: finalSession,
    playerChannelSecrets,
    rngSeed,
  };

  const createdMatchRes = await repository.createMatchWithPrivateState({
    tableId,
    matchNumber: nextMatchNumber,
    publicState,
    privateState,
  });
  if (!createdMatchRes.ok) {
    return createdMatchRes;
  }
  const createdMatch = createdMatchRes.value;

  const statusRes = await repository.updateTableStatus(tableId, "playing");
  if (!statusRes.ok) {
    return statusRes;
  }

  const lobbyRes = await repository.loadTableLobby(tableId, nowIso);
  if (!lobbyRes.ok) {
    return lobbyRes;
  }
  if (!lobbyRes.value) {
    return err(backendError("NOT_FOUND", "Table not found."));
  }

  const messages: RealtimeBroadcastMessage[] = [];
  for (const invite of cancelledInvites) {
    messages.push({
      topic: `user:${invite.inviteeUserId}`,
      event: "invite_cancelled",
      payload: {
        invite_id: invite.inviteId,
        table_id: tableId,
        sent_at: nowIso,
      },
    });
  }

  messages.push({
    topic: `table:${tableId}`,
    event: "match_started",
    payload: {
      table_id: tableId,
      match_id: createdMatch.matchId,
      match_number: createdMatch.matchNumber,
      state_version: createdMatch.stateVersion,
      started_at: createdMatch.startedAt,
      sent_at: nowIso,
    },
  });

  let hostView: MultiplayerPlayerView | null = null;
  for (const player of humans) {
    const secret = playerChannelSecrets[player.userId];
    if (!secret) {
      return err(
        backendError(
          "INTERNAL_ERROR",
          "Missing private hand channel secret for seated player.",
        ),
      );
    }
    const playerView = buildMultiplayerPlayerView({
      matchId: createdMatch.matchId,
      stateVersion: createdMatch.stateVersion,
      matchStatus: createdMatch.status,
      pauseState: null,
      session: finalSession,
      viewerSeatIndex: player.seatIndex,
      handSecret: secret,
    });
    if (player.userId === hostUserId) {
      hostView = playerView;
    }
    messages.push({
      topic: playerView.handChannelTopic,
      event: "player_state_synced",
      payload: {
        match_id: createdMatch.matchId,
        state_version: createdMatch.stateVersion,
        player_view: serializeMultiplayerPlayerView(playerView),
        sent_at: nowIso,
      },
    });
  }

  if (!hostView) {
    return err(
      backendError(
        "INTERNAL_ERROR",
        "Host player view could not be built for started match.",
      ),
    );
  }

  await broadcaster.publishBatch(messages);
  return ok({ lobby: lobbyRes.value, playerView: hostView });
}
