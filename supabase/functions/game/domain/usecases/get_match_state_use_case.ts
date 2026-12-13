import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import type { MultiplayerPlayerView } from "../../../_shared/multiplayer/index.ts";
import {
  buildViewerPlayerView,
  findActiveSeatedPlayer,
} from "../entities/match.ts";
import { isRoundContinueExpired } from "../entities/round_continue_helpers.ts";
import type { ContinueRoundUseCase } from "./continue_round_use_case.ts";
import type { GameRepository } from "../repositories/game_repository.ts";

export interface GetMatchStateInput {
  readonly matchId: string;
  readonly callerUserId: string;
}

export interface GetMatchStateOutput {
  readonly playerView: MultiplayerPlayerView;
}

/** Loads a viewer-scoped anti-cheat match snapshot including their private hand topic. */
export interface GetMatchStateUseCase {
  execute(
    input: GetMatchStateInput,
  ): Promise<Result<GetMatchStateOutput, BackendError>>;
}

export class GetMatchStateUseCaseImpl implements GetMatchStateUseCase {
  readonly #repository: GameRepository;
  readonly #continueRound: ContinueRoundUseCase | null;
  readonly #now: () => Date;

  constructor(
    repository: GameRepository,
    continueRound: ContinueRoundUseCase | null = null,
    now: () => Date = () => new Date(),
  ) {
    this.#repository = repository;
    this.#continueRound = continueRound;
    this.#now = now;
  }

  async execute(
    input: GetMatchStateInput,
  ): Promise<Result<GetMatchStateOutput, BackendError>> {
    const contextRes = await this.#repository.loadMatchContext(input.matchId);
    if (!contextRes.ok) {
      return contextRes;
    }
    const context = contextRes.value;
    if (!context) {
      return err(backendError("NOT_FOUND", "Match not found."));
    }

    const viewer = findActiveSeatedPlayer(context, input.callerUserId);
    if (!viewer) {
      return err(
        backendError(
          "FORBIDDEN",
          "Only active seated participants can access match state.",
        ),
      );
    }

    // Lazy AFK trigger: a state read past the round-continue deadline
    // auto-confirms silent seats and deals the next round.
    if (
      this.#continueRound !== null &&
      context.match.status === "in_progress" &&
      isRoundContinueExpired(context.privateState.session, this.#now())
    ) {
      const continued = await this.#continueRound.execute({
        matchId: input.matchId,
        callerUserId: input.callerUserId,
        mode: "expire_only",
      });
      if (continued.ok) return ok({ playerView: continued.value.playerView });
    }

    const viewRes = buildViewerPlayerView(context, viewer);
    if (!viewRes.ok) {
      return viewRes;
    }

    return ok({ playerView: viewRes.value });
  }
}
