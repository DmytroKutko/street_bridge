import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import {
  type MatchPauseState,
  PAUSE_AUTO_TIMEOUT_SECONDS,
  serializeMatchPauseState,
} from "../../../_shared/multiplayer/index.ts";
import type { RealtimeBroadcaster } from "../../../_shared/realtime/broadcaster.ts";
import {
  buildPauseStateForMatch,
  findActiveSeatedPlayer,
} from "../entities/match.ts";
import type { GameRepository } from "../repositories/game_repository.ts";

export interface PauseMatchInput {
  readonly matchId: string;
  readonly callerUserId: string;
  readonly disconnectedUserId: string;
}

export interface PauseMatchOutput {
  readonly matchId: string;
  readonly status: "paused";
  readonly pauseState: MatchPauseState;
}

/** Idempotently pauses an active match when a seated participant disconnects past grace window. */
export interface PauseMatchUseCase {
  execute(
    input: PauseMatchInput,
  ): Promise<Result<PauseMatchOutput, BackendError>>;
}

export class PauseMatchUseCaseImpl implements PauseMatchUseCase {
  readonly #repository: GameRepository;
  readonly #broadcaster: RealtimeBroadcaster;
  readonly #now: () => Date;

  constructor(
    repository: GameRepository,
    broadcaster: RealtimeBroadcaster,
    now: () => Date = () => new Date(),
  ) {
    this.#repository = repository;
    this.#broadcaster = broadcaster;
    this.#now = now;
  }

  async execute(
    input: PauseMatchInput,
  ): Promise<Result<PauseMatchOutput, BackendError>> {
    const contextRes = await this.#repository.loadMatchContext(input.matchId);
    if (!contextRes.ok) {
      return contextRes;
    }
    const context = contextRes.value;
    if (!context) {
      return err(backendError("NOT_FOUND", "Match not found."));
    }

    const caller = findActiveSeatedPlayer(context, input.callerUserId);
    if (!caller) {
      return err(
        backendError(
          "FORBIDDEN",
          "Only active seated participants can pause this match.",
        ),
      );
    }

    const disconnectedPlayer = findActiveSeatedPlayer(
      context,
      input.disconnectedUserId,
    );
    if (!disconnectedPlayer) {
      return err(
        backendError(
          "VALIDATION_ERROR",
          "disconnected_user_id must be an active seated player of this table.",
        ),
      );
    }

    const { match } = context;
    if (match.status === "finished" || match.status === "aborted") {
      return err(
        backendError(
          "MATCH_NOT_PAUSED",
          "Cannot pause a match that is already finished or aborted.",
        ),
      );
    }

    // Atomic in SQL: keeps the original 120s deadline when already paused (idempotent).
    const changeRes = await this.#repository.setPlayerConnection({
      matchId: match.matchId,
      userId: input.disconnectedUserId,
      connected: false,
      nowIso: this.#now().toISOString(),
      pauseTimeoutSeconds: PAUSE_AUTO_TIMEOUT_SECONDS,
    });
    if (!changeRes.ok) {
      return changeRes;
    }
    if (!changeRes.value) {
      return err(
        backendError(
          "MATCH_NOT_PAUSED",
          "Match is no longer active or pausable.",
        ),
      );
    }
    const updatedMatch = changeRes.value.match;

    const pauseState = buildPauseStateForMatch(
      updatedMatch,
      context.seatedPlayers,
      context.privateState.session.seats,
    );
    if (!pauseState) {
      return err(
        backendError(
          "INTERNAL_ERROR",
          "Failed to construct match pause state.",
        ),
      );
    }

    await this.#broadcaster.publishBatch([
      {
        topic: `table:${match.tableId}`,
        event: "match_paused",
        payload: {
          match_id: match.matchId,
          table_id: match.tableId,
          state_version: updatedMatch.stateVersion,
          pause_state: serializeMatchPauseState(pauseState),
        },
      },
    ]);

    return ok({
      matchId: match.matchId,
      status: "paused",
      pauseState,
    });
  }
}
