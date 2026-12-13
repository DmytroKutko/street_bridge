import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
  ruleErrorToBackendError,
} from "../../../_shared/errors/result.ts";
import { withRoundContinueDeadline } from "../../../_shared/game_rules/index.ts";
import {
  buildPersistedPublicState,
  type MoveReceipt,
  type PersistedMatchPrivateState,
  ROUND_CONTINUE_TIMEOUT_SECONDS,
} from "../../../_shared/multiplayer/index.ts";
import type { RealtimeBroadcaster } from "../../../_shared/realtime/broadcaster.ts";
import {
  type ActiveSeatedPlayer,
  buildViewerPlayerView,
  findActiveSeatedPlayer,
  type GameMoveCommand,
  type MatchAggregate,
} from "../entities/match.ts";
import {
  buildCommandPayload,
  buildFinishMetadata,
  buildPostMoveBroadcasts,
  buildResyncError,
  executeRulesCommand,
} from "../entities/move_helpers.ts";
import type { GameRepository } from "../repositories/game_repository.ts";

export interface SubmitMoveInput {
  readonly matchId: string;
  readonly callerUserId: string;
  readonly moveId: string;
  readonly expectedVersion: number;
  readonly command: GameMoveCommand;
}

/** Authoritatively validates, commits, and broadcasts a gameplay move with OCC & idempotency. */
export interface SubmitMoveUseCase {
  execute(input: SubmitMoveInput): Promise<Result<MoveReceipt, BackendError>>;
}

export class SubmitMoveUseCaseImpl implements SubmitMoveUseCase {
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
    input: SubmitMoveInput,
  ): Promise<Result<MoveReceipt, BackendError>> {
    const loadedRes = await this.#loadSeatedCaller(
      input.matchId,
      input.callerUserId,
    );
    if (!loadedRes.ok) return loadedRes;
    const { context, caller } = loadedRes.value;

    // 1. Idempotency check before version/pause guards so mobile retries replay cleanly.
    const replayRes = await this.#tryIdempotentReplay(
      context,
      caller,
      input.moveId,
    );
    if (!replayRes.ok) return replayRes;
    if (replayRes.value) return ok(replayRes.value);

    // 2. Reject moves on paused, finished, aborted, or stale-version matches.
    const { match } = context;
    if (match.status === "paused") {
      return err(
        buildResyncError(
          "MATCH_PAUSED",
          "Match is currently paused.",
          context,
          caller,
        ),
      );
    }
    if (
      match.status !== "in_progress" ||
      match.stateVersion !== input.expectedVersion
    ) {
      return err(
        buildResyncError(
          "VERSION_CONFLICT",
          "Match state has changed; resync with current_player_view.",
          context,
          caller,
        ),
      );
    }

    // 3. Execute pure deterministic Street Bridge rules engine.
    const ruleRes = executeRulesCommand(
      context.privateState.session,
      caller.seatIndex,
      input.command,
      (context.privateState.rngSeed + match.stateVersion) >>> 0,
    );
    if (!ruleRes.ok) {
      return err(ruleErrorToBackendError(ruleRes.code, ruleRes.message));
    }

    const { events } = ruleRes.value;
    // A round that ended without ending the match waits for Continue
    // confirmations; stamp the server-side AFK deadline.
    const nextSession = ruleRes.value.session.match?.roundContinue
      ? withRoundContinueDeadline(
        ruleRes.value.session,
        new Date(
          this.#now().getTime() + ROUND_CONTINUE_TIMEOUT_SECONDS * 1000,
        ).toISOString(),
      )
      : ruleRes.value.session;
    const nextMatch = nextSession.match;
    if (!nextMatch) {
      return err(
        backendError(
          "INTERNAL_ERROR",
          "Rules engine returned session without active match.",
        ),
      );
    }

    const nextMatchStatus = nextMatch.status === "finished"
      ? "finished"
      : "in_progress";
    const nextPrivateState: PersistedMatchPrivateState = {
      ...context.privateState,
      session: nextSession,
    };

    const finishPayloadRes = nextMatchStatus === "finished"
      ? buildFinishMetadata(nextSession, events)
      : ok(null);
    if (!finishPayloadRes.ok) return finishPayloadRes;
    const finishMeta = finishPayloadRes.value;

    const commitRes = await this.#repository.commitMove({
      matchId: match.matchId,
      tableId: match.tableId,
      expectedVersion: input.expectedVersion,
      moveId: input.moveId,
      actorUserId: caller.userId,
      actorSeatIndex: caller.seatIndex,
      commandType: input.command.type,
      commandPayload: buildCommandPayload(input.command),
      resultEvents: events,
      nextPublicState: buildPersistedPublicState(nextSession),
      nextPrivateState,
      nextMatchStatus,
      winnerSeatIndex: nextMatch.winnerSeatIndex,
      ...(finishMeta
        ? {
          updatedTableLosses: finishMeta.updatedTableLosses,
          historyParticipantIds: finishMeta.historyParticipantIds,
          historySummary: finishMeta.historySummary,
        }
        : {}),
    });
    if (!commitRes.ok) return commitRes;

    if (commitRes.value.kind === "duplicate_move") {
      return this.#handleDuplicateMoveRace(
        input.matchId,
        caller.userId,
        input.moveId,
      );
    }
    if (commitRes.value.kind === "conflict") {
      return this.#handleCommitConflict(
        input.matchId,
        caller.userId,
        commitRes.value.currentStatus,
      );
    }

    const nextVersion = commitRes.value.stateVersion;
    const broadcastRes = buildPostMoveBroadcasts({
      context,
      caller,
      moveId: input.moveId,
      nextVersion,
      nextMatchStatus,
      nextSession,
      nextPrivateState,
      events,
      matchEndedEvent: finishMeta?.matchEndedEvent ?? null,
    });
    if (!broadcastRes.ok) return broadcastRes;

    await this.#broadcaster.publishBatch(broadcastRes.value.messages);

    return ok({
      matchId: match.matchId,
      moveId: input.moveId,
      idempotentReplay: false,
      stateVersion: nextVersion,
      events,
      playerView: broadcastRes.value.callerView,
    });
  }

  async #loadSeatedCaller(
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
          "Only active seated participants can submit moves.",
        ),
      );
    }
    return ok({ context: contextRes.value, caller });
  }

  async #tryIdempotentReplay(
    context: MatchAggregate,
    caller: ActiveSeatedPlayer,
    moveId: string,
  ): Promise<Result<MoveReceipt | null, BackendError>> {
    const moveRes = await this.#repository.findMoveById(
      context.match.matchId,
      moveId,
    );
    if (!moveRes.ok) return moveRes;
    if (!moveRes.value) return ok(null);
    const viewRes = buildViewerPlayerView(context, caller);
    if (!viewRes.ok) return viewRes;
    return ok({
      matchId: context.match.matchId,
      moveId,
      idempotentReplay: true,
      stateVersion: moveRes.value.stateVersion,
      events: moveRes.value.resultEvents,
      playerView: viewRes.value,
    });
  }

  async #handleDuplicateMoveRace(
    matchId: string,
    callerUserId: string,
    moveId: string,
  ): Promise<Result<MoveReceipt, BackendError>> {
    const loadedRes = await this.#loadSeatedCaller(matchId, callerUserId);
    if (!loadedRes.ok) return loadedRes;
    const replayRes = await this.#tryIdempotentReplay(
      loadedRes.value.context,
      loadedRes.value.caller,
      moveId,
    );
    if (!replayRes.ok) return replayRes;
    if (replayRes.value) return ok(replayRes.value);
    return err(
      backendError(
        "VALIDATION_ERROR",
        "move_id has already been used by another match.",
      ),
    );
  }

  async #handleCommitConflict(
    matchId: string,
    callerUserId: string,
    reportedStatus: string | null,
  ): Promise<Result<never, BackendError>> {
    const loadedRes = await this.#loadSeatedCaller(matchId, callerUserId);
    if (!loadedRes.ok) return loadedRes;

    const { context, caller } = loadedRes.value;
    const isPaused = context.match.status === "paused" ||
      reportedStatus === "paused";
    return err(
      buildResyncError(
        isPaused ? "MATCH_PAUSED" : "VERSION_CONFLICT",
        isPaused
          ? "Match is currently paused."
          : "Match state was modified concurrently; resync required.",
        context,
        caller,
      ),
    );
  }
}
