import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import type {
  Card,
  PlayerSeat,
  Suit,
  TableSessionState,
  TurnEvent,
} from "../../../_shared/game_rules/index.ts";
import {
  buildMatchPauseState,
  buildMultiplayerPlayerView,
  type MatchAbortReason,
  type MatchPauseState,
  type MultiplayerMatchStatus,
  type MultiplayerPlayerView,
  type PersistedMatchPrivateState,
} from "../../../_shared/multiplayer/index.ts";

/** Canonical gameplay command types stored in `public.match_moves`. */
export type MatchCommandType =
  | "play_turn"
  | "draw_card"
  | "pass_turn"
  | "round_continue";

/** Discriminated gameplay command validated by transport and executed in `SubmitMoveUseCase`. */
export type GameMoveCommand =
  | {
    readonly type: "play_turn";
    readonly cards: readonly Card[];
    readonly declaredSuit?: Suit;
  }
  | { readonly type: "draw_card" }
  | { readonly type: "pass_turn" };

/** Active seated participant at the match's table (`table_players.left_at is null`). */
export interface ActiveSeatedPlayer {
  readonly seatIndex: number;
  readonly userId: string;
  readonly displayName: string;
  readonly isHost: boolean;
  readonly tableLosses: number;
  readonly joinedAt: string;
}

/** Authoritative persisted metadata for a match row in `public.matches`. */
export interface MatchRecord {
  readonly matchId: string;
  readonly tableId: string;
  readonly hostUserId: string;
  readonly matchNumber: number;
  readonly status: MultiplayerMatchStatus;
  readonly stateVersion: number;
  readonly disconnectedUserIds: readonly string[];
  readonly pausedAt: string | null;
  readonly pauseExpiresAt: string | null;
  readonly abortedReason: MatchAbortReason | null;
  readonly winnerSeatIndex: number | null;
  readonly lastMoveId: string | null;
  readonly startedAt: string;
  readonly finishedAt: string | null;
}

/** Full server-only match aggregate loaded by gameplay UseCases. */
export interface MatchAggregate {
  readonly match: MatchRecord;
  readonly privateState: PersistedMatchPrivateState;
  readonly seatedPlayers: readonly ActiveSeatedPlayer[];
}

/** Previously committed move row from `public.match_moves` for idempotent replays. */
export interface RecordedMove {
  readonly moveId: string;
  readonly matchId: string;
  readonly stateVersion: number;
  /** `null` when a server bot made the move. */
  readonly actorUserId: string | null;
  readonly actorSeatIndex: number;
  readonly commandType: MatchCommandType;
  readonly resultEvents: readonly TurnEvent[];
}

/** Finds an active seated player by Firebase UID. */
export function findActiveSeatedPlayer(
  aggregate: MatchAggregate,
  userId: string,
): ActiveSeatedPlayer | undefined {
  return aggregate.seatedPlayers.find((player) => player.userId === userId);
}

/** Builds a userId -> displayName lookup combining session seats and active table players. */
export function buildDisplayNameMap(
  seatedPlayers: readonly ActiveSeatedPlayer[],
  sessionSeats: readonly PlayerSeat[],
): Readonly<Record<string, string>> {
  const map: Record<string, string> = {};
  for (const seat of sessionSeats) {
    map[seat.userId] = seat.displayName;
  }
  for (const player of seatedPlayers) {
    map[player.userId] = player.displayName;
  }
  return map;
}

/** Builds a `MatchPauseState` when pause timestamps are present on the match record. */
export function buildPauseStateForMatch(
  match: Pick<
    MatchRecord,
    "disconnectedUserIds" | "pausedAt" | "pauseExpiresAt"
  >,
  seatedPlayers: readonly ActiveSeatedPlayer[],
  sessionSeats: readonly PlayerSeat[],
): MatchPauseState | null {
  return buildMatchPauseState({
    disconnectedUserIds: match.disconnectedUserIds,
    pausedAt: match.pausedAt,
    pauseExpiresAt: match.pauseExpiresAt,
    displayNameByUserId: buildDisplayNameMap(seatedPlayers, sessionSeats),
  });
}

/** Builds a scoped `MultiplayerPlayerView` for a specific viewer and session snapshot. */
export function buildPlayerViewForSession(params: {
  readonly matchId: string;
  readonly stateVersion: number;
  readonly matchStatus: MultiplayerMatchStatus;
  readonly pauseState: MatchPauseState | null;
  readonly session: TableSessionState;
  readonly playerChannelSecrets: Readonly<Record<string, string>>;
  readonly viewerSeatIndex: number;
  readonly viewerUserId: string;
}): Result<MultiplayerPlayerView, BackendError> {
  const handSecret = params.playerChannelSecrets[params.viewerUserId];
  if (!handSecret) {
    return err(
      backendError(
        "INTERNAL_ERROR",
        "Missing private hand channel secret for seated participant.",
      ),
    );
  }

  try {
    return ok(
      buildMultiplayerPlayerView({
        matchId: params.matchId,
        stateVersion: params.stateVersion,
        matchStatus: params.matchStatus,
        pauseState: params.pauseState,
        session: params.session,
        viewerSeatIndex: params.viewerSeatIndex,
        handSecret,
      }),
    );
  } catch (error) {
    return err(
      backendError(
        "INTERNAL_ERROR",
        error instanceof Error
          ? error.message
          : "Failed to build sanitized player view.",
      ),
    );
  }
}

/** Convenience wrapper building a viewer's `MultiplayerPlayerView` from a `MatchAggregate`. */
export function buildViewerPlayerView(
  aggregate: MatchAggregate,
  viewer: ActiveSeatedPlayer,
  overrideMatch?: Pick<
    MatchRecord,
    | "status"
    | "stateVersion"
    | "disconnectedUserIds"
    | "pausedAt"
    | "pauseExpiresAt"
  >,
): Result<MultiplayerPlayerView, BackendError> {
  const match = overrideMatch ?? aggregate.match;
  const pauseState = buildPauseStateForMatch(
    match,
    aggregate.seatedPlayers,
    aggregate.privateState.session.seats,
  );
  return buildPlayerViewForSession({
    matchId: aggregate.match.matchId,
    stateVersion: match.stateVersion,
    matchStatus: match.status,
    pauseState,
    session: aggregate.privateState.session,
    playerChannelSecrets: aggregate.privateState.playerChannelSecrets,
    viewerSeatIndex: viewer.seatIndex,
    viewerUserId: viewer.userId,
  });
}
