import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
  ruleErrorToBackendError,
} from "../../../_shared/errors/result.ts";
import {
  confirmRoundContinue,
  createSeededPrng,
  type TurnEvent,
} from "../../../_shared/game_rules/index.ts";
import {
  buildPersistedPublicState,
  type MultiplayerPlayerView,
  type PersistedMatchPrivateState,
} from "../../../_shared/multiplayer/index.ts";
import type { RealtimeBroadcaster } from "../../../_shared/realtime/broadcaster.ts";
import {
  type ActiveSeatedPlayer,
  buildViewerPlayerView,
  findActiveSeatedPlayer,
  type MatchAggregate,
} from "../entities/match.ts";
import { buildResyncError } from "../entities/move_helpers.ts";
import {
  buildRoundContinueBroadcasts,
  isRoundContinueExpired,
} from "../entities/round_continue_helpers.ts";
import type { GameRepository } from "../repositories/game_repository.ts";

/**
 * `confirm`: the caller pressed Continue on the round results.
 * `expire_only`: lazy AFK check (state reads) — commits only when the
 * deadline already passed, auto-confirming every silent seat.
 */
export type ContinueRoundMode = "confirm" | "expire_only";

export interface ContinueRoundInput {
  readonly matchId: string;
  readonly callerUserId: string;
  readonly mode: ContinueRoundMode;
}

export interface ContinueRoundReceipt {
  readonly matchId: string;
  readonly stateVersion: number;
  /** Empty when nothing changed (repeat confirm, round already dealt). */
  readonly events: readonly TurnEvent[];
  readonly playerView: MultiplayerPlayerView;
}

/** Seat-based, idempotent round-end confirmation gate (Continue). */
export interface ContinueRoundUseCase {
  execute(
    input: ContinueRoundInput,
  ): Promise<Result<ContinueRoundReceipt, BackendError>>;
}

/** Concurrent confirmations race on `state_version`; retry a few times. */
const MAX_COMMIT_ATTEMPTS = 4;

export class ContinueRoundUseCaseImpl implements ContinueRoundUseCase {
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
    input: ContinueRoundInput,
  ): Promise<Result<ContinueRoundReceipt, BackendError>> {
    for (let attempt = 0; attempt < MAX_COMMIT_ATTEMPTS; attempt++) {
      const loadedRes = await this.#load(input.matchId, input.callerUserId);
      if (!loadedRes.ok) return loadedRes;
      const { context, caller } = loadedRes.value;
      const { match } = context;
      const session = context.privateState.session;
      const gate = session.match?.roundContinue ?? null;

      if (match.status === "paused" && input.mode === "confirm") {
        return err(
          buildResyncError(
            "MATCH_PAUSED",
            "Match is currently paused.",
            context,
            caller,
          ),
        );
      }
      // Nothing to confirm (round already dealt, match over, paused read):
      // replay the current snapshot so retries stay idempotent.
      if (match.status !== "in_progress" || gate === null) {
        return this.#currentSnapshot(context, caller);
      }

      const expired = isRoundContinueExpired(session, this.#now());
      const alreadyConfirmed = gate.confirmedSeatIndices.includes(
        caller.seatIndex,
      );
      if (!expired && (input.mode === "expire_only" || alreadyConfirmed)) {
        return this.#currentSnapshot(context, caller);
      }

      const ruleRes = confirmRoundContinue(
        session,
        caller.seatIndex,
        createSeededPrng(
          (context.privateState.rngSeed + match.stateVersion) >>> 0,
        ),
        { autoConfirmAll: expired },
      );
      if (!ruleRes.ok) {
        return err(ruleErrorToBackendError(ruleRes.code, ruleRes.message));
      }
      const { session: nextSession, events } = ruleRes.value;
      if (events.length === 0) return this.#currentSnapshot(context, caller);

      const nextPrivateState: PersistedMatchPrivateState = {
        ...context.privateState,
        session: nextSession,
      };
      const commitRes = await this.#repository.commitMove({
        matchId: match.matchId,
        tableId: match.tableId,
        expectedVersion: match.stateVersion,
        moveId: crypto.randomUUID(),
        actorUserId: caller.userId,
        actorSeatIndex: caller.seatIndex,
        commandType: "round_continue",
        commandPayload: { auto_confirm_all: expired },
        resultEvents: events,
        nextPublicState: buildPersistedPublicState(nextSession),
        nextPrivateState,
        nextMatchStatus: "in_progress",
        winnerSeatIndex: null,
      });
      if (!commitRes.ok) return commitRes;
      if (commitRes.value.kind !== "committed") {
        // Another seat confirmed (or the match paused) concurrently: reload.
        continue;
      }

      const nextVersion = commitRes.value.stateVersion;
      const broadcastRes = buildRoundContinueBroadcasts({
        context,
        caller,
        nextVersion,
        nextSession,
        nextPrivateState,
        events,
        deadlineAt: gate.deadlineAt,
      });
      if (!broadcastRes.ok) return broadcastRes;
      await this.#broadcaster.publishBatch(broadcastRes.value.messages);

      return ok({
        matchId: match.matchId,
        stateVersion: nextVersion,
        events,
        playerView: broadcastRes.value.callerView,
      });
    }

    return err(
      backendError(
        "VERSION_CONFLICT",
        "Round confirmation kept racing concurrent updates; resync required.",
      ),
    );
  }

  async #load(
    matchId: string,
    callerUserId: string,
  ): Promise<
    Result<
      { readonly context: MatchAggregate; readonly caller: ActiveSeatedPlayer },
      BackendError
    >
  > {
    const contextRes = await this.#repository.loadMatchContext(matchId);
    if (!contextRes.ok) return contextRes;
    if (!contextRes.value) {
      return err(backendError("NOT_FOUND", "Match not found."));
    }
    const caller = findActiveSeatedPlayer(contextRes.value, callerUserId);
    if (!caller) {
      return err(
        backendError(
          "FORBIDDEN",
          "Only active seated participants can continue the round.",
        ),
      );
    }
    return ok({ context: contextRes.value, caller });
  }

  #currentSnapshot(
    context: MatchAggregate,
    caller: ActiveSeatedPlayer,
  ): Result<ContinueRoundReceipt, BackendError> {
    const viewRes = buildViewerPlayerView(context, caller);
    if (!viewRes.ok) return viewRes;
    return ok({
      matchId: context.match.matchId,
      stateVersion: context.match.stateVersion,
      events: [],
      playerView: viewRes.value,
    });
  }
}
