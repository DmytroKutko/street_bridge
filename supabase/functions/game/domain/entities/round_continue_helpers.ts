import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import type {
  TableSessionState,
  TurnEvent,
} from "../../../_shared/game_rules/index.ts";
import {
  type MultiplayerPlayerView,
  type PersistedMatchPrivateState,
  serializeMultiplayerPlayerView,
} from "../../../_shared/multiplayer/index.ts";
import type { RealtimeBroadcastMessage } from "../../../_shared/realtime/broadcaster.ts";
import {
  type ActiveSeatedPlayer,
  buildPlayerViewForSession,
  type MatchAggregate,
} from "./match.ts";

/** Returns true once the round-continue AFK deadline has passed. */
export function isRoundContinueExpired(
  session: TableSessionState,
  now: Date,
): boolean {
  const deadlineAt = session.match?.roundContinue?.deadlineAt ?? null;
  if (deadlineAt === null) return false;
  const deadlineMs = Date.parse(deadlineAt);
  return Number.isFinite(deadlineMs) && now.getTime() >= deadlineMs;
}

/**
 * Builds `round_continue_updated` (+ `round_started` once the next round is
 * dealt) on `table:<id>` and a fresh `player_state_synced` per seat.
 */
export function buildRoundContinueBroadcasts(params: {
  readonly context: MatchAggregate;
  readonly caller: ActiveSeatedPlayer;
  readonly nextVersion: number;
  readonly nextSession: TableSessionState;
  readonly nextPrivateState: PersistedMatchPrivateState;
  readonly events: readonly TurnEvent[];
  readonly deadlineAt: string | null;
}): Result<
  {
    readonly messages: readonly RealtimeBroadcastMessage[];
    readonly callerView: MultiplayerPlayerView;
  },
  BackendError
> {
  const { context, caller } = params;
  const tableTopic = `table:${context.match.tableId}`;
  const base = {
    match_id: context.match.matchId,
    table_id: context.match.tableId,
    state_version: params.nextVersion,
  };
  const messages: RealtimeBroadcastMessage[] = [];
  for (const event of params.events) {
    if (event.type === "round_continue_updated") {
      messages.push({
        topic: tableTopic,
        event: "round_continue_updated",
        payload: {
          ...base,
          round_number: event.roundNumber,
          confirmed_seat_indices: [...event.confirmedSeatIndices],
          pending_seat_indices: [...event.pendingSeatIndices],
          auto_confirmed_seat_indices: [...event.autoConfirmedSeatIndices],
          deadline_at: params.deadlineAt,
        },
      });
    } else if (event.type === "round_started") {
      messages.push({
        topic: tableTopic,
        event: "round_started",
        payload: {
          ...base,
          round_number: event.roundNumber,
          starting_seat_index: event.startingSeatIndex,
        },
      });
    }
  }

  let callerView: MultiplayerPlayerView | null = null;
  for (const player of context.seatedPlayers) {
    const viewRes = buildPlayerViewForSession({
      matchId: context.match.matchId,
      stateVersion: params.nextVersion,
      matchStatus: "in_progress",
      pauseState: null,
      session: params.nextSession,
      playerChannelSecrets: params.nextPrivateState.playerChannelSecrets,
      viewerSeatIndex: player.seatIndex,
      viewerUserId: player.userId,
    });
    if (!viewRes.ok) return viewRes;
    if (player.userId === caller.userId) callerView = viewRes.value;
    messages.push({
      topic: viewRes.value.handChannelTopic,
      event: "player_state_synced",
      payload: {
        match_id: context.match.matchId,
        state_version: params.nextVersion,
        player_view: serializeMultiplayerPlayerView(viewRes.value),
      },
    });
  }
  if (!callerView) {
    return err(
      backendError("INTERNAL_ERROR", "Failed to build caller player view."),
    );
  }
  return ok({ messages, callerView });
}
