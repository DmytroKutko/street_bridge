import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import {
  type MultiplayerPlayerView,
  serializeMatchPauseState,
} from "../../../_shared/multiplayer/index.ts";
import type { RealtimeBroadcaster } from "../../../_shared/realtime/broadcaster.ts";
import {
  buildPauseStateForMatch,
  buildViewerPlayerView,
  findActiveSeatedPlayer,
} from "../entities/match.ts";
import type { GameRepository } from "../repositories/game_repository.ts";

export interface ResumeMatchInput {
  readonly matchId: string;
  readonly callerUserId: string;
}

export interface ResumeMatchOutput {
  readonly resumed: boolean;
  readonly playerView: MultiplayerPlayerView;
}

/** Reconnects a seated participant and resumes the match once all players are connected. */
export interface ResumeMatchUseCase {
  execute(
    input: ResumeMatchInput,
  ): Promise<Result<ResumeMatchOutput, BackendError>>;
}

export class ResumeMatchUseCaseImpl implements ResumeMatchUseCase {
  readonly #repository: GameRepository;
  readonly #broadcaster: RealtimeBroadcaster;

  constructor(repository: GameRepository, broadcaster: RealtimeBroadcaster) {
    this.#repository = repository;
    this.#broadcaster = broadcaster;
  }

  async execute(
    input: ResumeMatchInput,
  ): Promise<Result<ResumeMatchOutput, BackendError>> {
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
          "Only active seated participants can resume this match.",
        ),
      );
    }

    const { match } = context;
    if (match.status === "finished" || match.status === "aborted") {
      return err(
        backendError(
          "MATCH_NOT_PAUSED",
          "Match has already finished or been aborted.",
        ),
      );
    }

    const nextDisconnected = match.disconnectedUserIds.filter(
      (uid) => uid !== input.callerUserId,
    );
    const wasPaused = match.status === "paused";
    const shouldResume = wasPaused && nextDisconnected.length === 0;
    const removedCaller =
      nextDisconnected.length !== match.disconnectedUserIds.length;

    let effectiveMatch = match;

    if (shouldResume || removedCaller) {
      const updatedRes = await this.#repository.updateMatchPauseState({
        matchId: match.matchId,
        status: shouldResume ? "in_progress" : match.status,
        disconnectedUserIds: nextDisconnected,
        pausedAt: shouldResume ? null : match.pausedAt,
        pauseExpiresAt: shouldResume ? null : match.pauseExpiresAt,
      });
      if (!updatedRes.ok) {
        return updatedRes;
      }
      if (!updatedRes.value) {
        return err(
          backendError(
            "MATCH_NOT_PAUSED",
            "Match is no longer active or resumable.",
          ),
        );
      }
      effectiveMatch = updatedRes.value;
    }

    if (shouldResume) {
      await this.#broadcaster.publishBatch([
        {
          topic: `table:${match.tableId}`,
          event: "match_resumed",
          payload: {
            match_id: match.matchId,
            table_id: match.tableId,
            state_version: effectiveMatch.stateVersion,
            resumed_user_id: input.callerUserId,
          },
        },
      ]);
    } else if (removedCaller && effectiveMatch.status === "paused") {
      const pauseState = buildPauseStateForMatch(
        effectiveMatch,
        context.seatedPlayers,
        context.privateState.session.seats,
      );
      if (pauseState) {
        await this.#broadcaster.publishBatch([
          {
            topic: `table:${match.tableId}`,
            event: "match_paused",
            payload: {
              match_id: match.matchId,
              table_id: match.tableId,
              state_version: effectiveMatch.stateVersion,
              pause_state: serializeMatchPauseState(pauseState),
            },
          },
        ]);
      }
    }

    const viewRes = buildViewerPlayerView(context, caller, effectiveMatch);
    if (!viewRes.ok) {
      return viewRes;
    }

    return ok({
      resumed: shouldResume,
      playerView: viewRes.value,
    });
  }
}
