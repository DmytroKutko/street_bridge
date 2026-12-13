import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import {
  applyDrawCard,
  applyPassTurn,
  applyTurn,
  createSeededPrng,
  type RuleResult,
  type TableSessionState,
  type TurnEvent,
  type TurnResolution,
} from "../../../_shared/game_rules/index.ts";
import {
  type MatchHistorySummaryPayload,
  type MultiplayerPlayerView,
  type PersistedMatchPrivateState,
  serializeMultiplayerPlayerView,
  serializeTurnEvent,
} from "../../../_shared/multiplayer/index.ts";
import type { RealtimeBroadcastMessage } from "../../../_shared/realtime/broadcaster.ts";
import {
  type ActiveSeatedPlayer,
  buildPlayerViewForSession,
  buildViewerPlayerView,
  type GameMoveCommand,
  type MatchAggregate,
} from "./match.ts";

export type MatchEndedEvent = Extract<TurnEvent, { type: "match_ended" }>;

export interface MatchFinishMetadata {
  readonly matchEndedEvent: MatchEndedEvent;
  readonly updatedTableLosses: Readonly<Record<string, number>>;
  readonly historyParticipantIds: readonly string[];
  readonly historySummary: MatchHistorySummaryPayload;
}

/** Dispatches a validated gameplay command to the deterministic Street Bridge rules engine. */
export function executeRulesCommand(
  session: TableSessionState,
  seatIndex: number,
  command: GameMoveCommand,
  seed: number,
): RuleResult<TurnResolution> {
  const rng = createSeededPrng(seed);
  switch (command.type) {
    case "play_turn":
      return applyTurn(
        session,
        seatIndex,
        {
          cards: command.cards,
          ...(command.declaredSuit !== undefined
            ? { declaredSuit: command.declaredSuit }
            : {}),
        },
        rng,
      );
    case "draw_card":
      return applyDrawCard(session, seatIndex, rng);
    case "pass_turn":
      return applyPassTurn(session, seatIndex);
  }
}

/** Formats command arguments for persistence in `match_moves.command_payload`. */
export function buildCommandPayload(
  command: GameMoveCommand,
): Readonly<Record<string, unknown>> {
  if (command.type !== "play_turn") {
    return {};
  }
  return {
    cards: command.cards.map((card) => ({ suit: card.suit, rank: card.rank })),
    ...(command.declaredSuit !== undefined
      ? { declared_suit: command.declaredSuit }
      : {}),
  };
}

/** Extracts `match_history` & `table_losses` payload when a match completes via ±125 rules. */
export function buildFinishMetadata(
  nextSession: TableSessionState,
  events: readonly TurnEvent[],
): Result<MatchFinishMetadata, BackendError> {
  const match = nextSession.match;
  const matchEndedEvent = events.find(
    (event): event is MatchEndedEvent => event.type === "match_ended",
  );
  if (!match || !matchEndedEvent) {
    return err(
      backendError(
        "INTERNAL_ERROR",
        "Finished match is missing a match_ended rule event.",
      ),
    );
  }

  const updatedTableLosses: Record<string, number> = {};
  for (const [seatKey, losses] of Object.entries(nextSession.tableLosses)) {
    updatedTableLosses[seatKey] = losses;
  }

  const loserSet = new Set(match.loserSeatIndices);
  const withBots = nextSession.seats.some((seat) => seat.isBot === true);
  const historySummary: MatchHistorySummaryPayload = {
    matchNumber: match.matchNumber,
    endReason: matchEndedEvent.reason,
    winnerSeatIndex: match.winnerSeatIndex,
    loserSeatIndices: [...match.loserSeatIndices],
    withBots,
    players: nextSession.seats.map((seat) => ({
      seatIndex: seat.seatIndex,
      userId: seat.userId,
      displayName: seat.displayName,
      finalMatchScore: match.matchScores[seat.seatIndex] ?? 0,
      tableLossesAfter: nextSession.tableLosses[seat.seatIndex] ?? 0,
      isWinner: match.winnerSeatIndex === seat.seatIndex,
      isLoser: loserSet.has(seat.seatIndex),
      isBot: seat.isBot === true,
    })),
  };

  return ok({
    matchEndedEvent,
    updatedTableLosses,
    // Bots never own history rows: only humans are participants.
    historyParticipantIds: nextSession.seats
      .filter((seat) => seat.isBot !== true)
      .map((seat) => seat.userId),
    historySummary,
  });
}

/** Builds public `table:<id>` events and scoped per-player `hand:<matchId>:<secret>` syncs. */
export function buildPostMoveBroadcasts(params: {
  readonly context: MatchAggregate;
  /** Seat that made the move (a human caller or a server bot). */
  readonly actorSeatIndex: number;
  /** Human whose refreshed view is returned in the HTTP response. */
  readonly viewer: ActiveSeatedPlayer;
  readonly moveId: string;
  readonly nextVersion: number;
  readonly nextMatchStatus: "in_progress" | "finished";
  readonly nextSession: TableSessionState;
  readonly nextPrivateState: PersistedMatchPrivateState;
  readonly events: readonly TurnEvent[];
  readonly matchEndedEvent: MatchEndedEvent | null;
}): Result<
  {
    readonly messages: readonly RealtimeBroadcastMessage[];
    readonly callerView: MultiplayerPlayerView;
  },
  BackendError
> {
  const { context, viewer } = params;
  const tableTopic = `table:${context.match.tableId}`;
  const messages: RealtimeBroadcastMessage[] = [
    {
      topic: tableTopic,
      event: "turn_resolved",
      payload: {
        match_id: context.match.matchId,
        table_id: context.match.tableId,
        state_version: params.nextVersion,
        move_id: params.moveId,
        actor_seat_index: params.actorSeatIndex,
        events: params.events.map(serializeTurnEvent),
      },
    },
  ];

  if (params.matchEndedEvent) {
    messages.push({
      topic: tableTopic,
      event: "match_ended",
      payload: {
        match_id: context.match.matchId,
        table_id: context.match.tableId,
        state_version: params.nextVersion,
        match_number: params.matchEndedEvent.matchNumber,
        reason: params.matchEndedEvent.reason,
        winner_seat_index: params.matchEndedEvent.winnerSeatIndex,
        loser_seat_indices: [...params.matchEndedEvent.loserSeatIndices],
        final_match_scores: { ...params.matchEndedEvent.finalMatchScores },
        updated_table_losses: { ...params.matchEndedEvent.updatedTableLosses },
      },
    });
  }

  let callerView: MultiplayerPlayerView | null = null;
  for (const player of context.seatedPlayers) {
    const viewRes = buildPlayerViewForSession({
      matchId: context.match.matchId,
      stateVersion: params.nextVersion,
      matchStatus: params.nextMatchStatus,
      pauseState: null,
      session: params.nextSession,
      playerChannelSecrets: params.nextPrivateState.playerChannelSecrets,
      viewerSeatIndex: player.seatIndex,
      viewerUserId: player.userId,
    });
    if (!viewRes.ok) return viewRes;
    if (player.userId === viewer.userId) {
      callerView = viewRes.value;
    }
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

/** Builds a `409 MATCH_PAUSED` or `409 VERSION_CONFLICT` error with `current_player_view`. */
export function buildResyncError(
  code: "MATCH_PAUSED" | "VERSION_CONFLICT",
  message: string,
  context: MatchAggregate,
  caller: ActiveSeatedPlayer,
): BackendError {
  const viewRes = buildViewerPlayerView(context, caller);
  if (!viewRes.ok) return viewRes.error;
  return backendError(code, message, {
    currentPlayerView: serializeMultiplayerPlayerView(viewRes.value),
  });
}
