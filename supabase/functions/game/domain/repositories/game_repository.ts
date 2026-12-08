import type { BackendError, Result } from "../../../_shared/errors/result.ts";
import type { TurnEvent } from "../../../_shared/game_rules/index.ts";
import type {
  MatchAbortReason,
  MatchHistorySummaryPayload,
  MultiplayerMatchStatus,
  PersistedMatchPrivateState,
  PersistedMatchPublicState,
  TableLobby,
} from "../../../_shared/multiplayer/index.ts";
import type {
  MatchAggregate,
  MatchCommandType,
  MatchRecord,
  RecordedMove,
} from "../entities/match.ts";

/** Atomic move persistence parameters passed to `commit_match_move` RPC. */
export interface CommitMoveInput {
  readonly matchId: string;
  readonly tableId: string;
  readonly expectedVersion: number;
  readonly moveId: string;
  readonly actorUserId: string;
  readonly actorSeatIndex: number;
  readonly commandType: MatchCommandType;
  readonly commandPayload: Readonly<Record<string, unknown>>;
  readonly resultEvents: readonly TurnEvent[];
  readonly nextPublicState: PersistedMatchPublicState;
  readonly nextPrivateState: PersistedMatchPrivateState;
  readonly nextMatchStatus: "in_progress" | "finished";
  readonly winnerSeatIndex?: number | null;
  readonly updatedTableLosses?: Readonly<Record<string, number>>;
  readonly historyParticipantIds?: readonly string[];
  readonly historySummary?: MatchHistorySummaryPayload;
}

/** Result of an atomic optimistic-lock move commit attempt. */
export type CommitMoveOutcome =
  | { readonly kind: "committed"; readonly stateVersion: number }
  | { readonly kind: "duplicate_move" }
  | {
    readonly kind: "conflict";
    readonly currentVersion: number | null;
    readonly currentStatus: MultiplayerMatchStatus | null;
  };

/** Parameters for updating disconnect pause metadata on `public.matches`. */
export interface UpdateMatchPauseInput {
  readonly matchId: string;
  readonly status: "in_progress" | "paused";
  readonly disconnectedUserIds: readonly string[];
  readonly pausedAt: string | null;
  readonly pauseExpiresAt: string | null;
}

/** Parameters for aborting a paused match and closing the table (host disconnected). */
export interface AbortMatchAndCloseTableInput {
  readonly matchId: string;
  readonly tableId: string;
  readonly abortedReason: MatchAbortReason;
  readonly nowIso: string;
}

/** Parameters for aborting a paused match and returning connected players to the lobby. */
export interface AbortMatchToLobbyInput {
  readonly matchId: string;
  readonly tableId: string;
  readonly abortedReason: MatchAbortReason;
  readonly removedUserIds: readonly string[];
  readonly nowIso: string;
}

/** Pure repository contract for authoritative Street Bridge match persistence. */
export interface GameRepository {
  loadMatchContext(
    matchId: string,
  ): Promise<Result<MatchAggregate | null, BackendError>>;

  findMoveById(
    matchId: string,
    moveId: string,
  ): Promise<Result<RecordedMove | null, BackendError>>;

  commitMove(
    input: CommitMoveInput,
  ): Promise<Result<CommitMoveOutcome, BackendError>>;

  updateMatchPauseState(
    input: UpdateMatchPauseInput,
  ): Promise<Result<MatchRecord | null, BackendError>>;

  abortMatchAndCloseTable(
    input: AbortMatchAndCloseTableInput,
  ): Promise<Result<boolean, BackendError>>;

  abortMatchToLobby(
    input: AbortMatchToLobbyInput,
  ): Promise<Result<TableLobby | null, BackendError>>;
}
