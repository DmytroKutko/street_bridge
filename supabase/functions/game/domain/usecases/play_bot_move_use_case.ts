import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import {
  chooseBotCommand,
  createSeededPrng,
  type TurnEvent,
} from "../../../_shared/game_rules/index.ts";
import type { MultiplayerPlayerView } from "../../../_shared/multiplayer/index.ts";
import type { RealtimeBroadcaster } from "../../../_shared/realtime/broadcaster.ts";
import {
  type ActiveSeatedPlayer,
  buildViewerPlayerView,
  findActiveSeatedPlayer,
  type MatchAggregate,
} from "../entities/match.ts";
import { commitRulesMove } from "../entities/rules_move_commit.ts";
import type { GameRepository } from "../repositories/game_repository.ts";

export interface PlayBotMoveInput {
  readonly matchId: string;
  readonly callerUserId: string;
  readonly expectedVersion: number;
}

export interface BotMoveReceipt {
  readonly matchId: string;
  /** `false` when nothing was due (not a bot's turn, stale version, gate, pause). */
  readonly advanced: boolean;
  readonly stateVersion: number;
  readonly events: readonly TurnEvent[];
  readonly playerView: MultiplayerPlayerView;
}

/**
 * Client-paced bot tick: any seated human asks the server to play the active
 * bot seat's next command. Exactly one command (play/draw/pass) is committed
 * per call as its own `state_version`, so every client sees bot moves as
 * ordinary, paced `turn_resolved` events. Ticks that are not due (stale
 * version, human turn, paused/finished match, open Continue gate) or that
 * lose the OCC race are harmless no-ops returning the current view.
 */
export interface PlayBotMoveUseCase {
  execute(
    input: PlayBotMoveInput,
  ): Promise<Result<BotMoveReceipt, BackendError>>;
}

/** Separates the bot's tie-break stream from the deck shuffle stream. */
const BOT_SEED_SALT = 0x9e3779b9;

export class PlayBotMoveUseCaseImpl implements PlayBotMoveUseCase {
  readonly #repository: GameRepository;
  readonly #broadcaster: RealtimeBroadcaster;
  readonly #now: () => Date;
  readonly #newMoveId: () => string;

  constructor(
    repository: GameRepository,
    broadcaster: RealtimeBroadcaster,
    now: () => Date = () => new Date(),
    newMoveId: () => string = () => crypto.randomUUID(),
  ) {
    this.#repository = repository;
    this.#broadcaster = broadcaster;
    this.#now = now;
    this.#newMoveId = newMoveId;
  }

  async execute(
    input: PlayBotMoveInput,
  ): Promise<Result<BotMoveReceipt, BackendError>> {
    const loadedRes = await this.#load(input.matchId, input.callerUserId);
    if (!loadedRes.ok) return loadedRes;
    const { context, caller } = loadedRes.value;
    const { match } = context;
    const session = context.privateState.session;
    const round = session.match?.round ?? null;

    const botSeat = round === null
      ? undefined
      : session.seats.find((seat) =>
        seat.seatIndex === round.activeSeatIndex && seat.isBot === true
      );
    const isDue = match.status === "in_progress" &&
      match.stateVersion === input.expectedVersion &&
      session.match?.status === "in_progress" &&
      !session.match.roundContinue &&
      botSeat !== undefined;
    if (!isDue || botSeat === undefined) {
      return this.#snapshot(context, caller);
    }

    const commandRes = chooseBotCommand(
      session,
      botSeat.seatIndex,
      createSeededPrng(
        ((context.privateState.rngSeed ^ BOT_SEED_SALT) +
          match.stateVersion) >>>
          0,
      ),
    );
    if (!commandRes.ok) {
      return err(
        backendError(
          "INTERNAL_ERROR",
          `Bot could not choose a move: ${commandRes.message}`,
        ),
      );
    }

    const commitRes = await commitRulesMove({
      repository: this.#repository,
      broadcaster: this.#broadcaster,
      now: this.#now(),
      context,
      actorSeatIndex: botSeat.seatIndex,
      actorUserId: null,
      viewer: caller,
      moveId: this.#newMoveId(),
      command: commandRes.value,
    });
    if (!commitRes.ok) return commitRes;
    const outcome = commitRes.value;
    if (outcome.kind !== "committed") {
      // Another client's tick (or a pause) won the version race: replay the
      // fresh state so the caller simply resyncs.
      const reloadedRes = await this.#load(input.matchId, input.callerUserId);
      if (!reloadedRes.ok) return reloadedRes;
      return this.#snapshot(
        reloadedRes.value.context,
        reloadedRes.value.caller,
      );
    }

    return ok({
      matchId: match.matchId,
      advanced: true,
      stateVersion: outcome.stateVersion,
      events: outcome.events,
      playerView: outcome.viewerView,
    });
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
          "Only active seated participants can advance bot turns.",
        ),
      );
    }
    return ok({ context: contextRes.value, caller });
  }

  #snapshot(
    context: MatchAggregate,
    caller: ActiveSeatedPlayer,
  ): Result<BotMoveReceipt, BackendError> {
    const viewRes = buildViewerPlayerView(context, caller);
    if (!viewRes.ok) return viewRes;
    return ok({
      matchId: context.match.matchId,
      advanced: false,
      stateVersion: context.match.stateVersion,
      events: [],
      playerView: viewRes.value,
    });
  }
}
