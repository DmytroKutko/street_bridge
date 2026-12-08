import {
  type BackendError,
  backendError,
  err,
  type Result,
} from "../../../_shared/errors/result.ts";
import { generateCryptoSeed } from "../../../_shared/multiplayer/index.ts";
import type { RealtimeBroadcaster } from "../../../_shared/realtime/broadcaster.ts";
import type { StartMatchResult } from "../entities/table.ts";
import type { TableRepository } from "../repositories/table_repository.ts";
import { launchFreshMatch } from "./match_launch_helper.ts";

export interface PlayAgainUseCaseDeps {
  readonly repository: TableRepository;
  readonly broadcaster: RealtimeBroadcaster;
  readonly now?: () => Date;
  readonly generateSeed?: () => number;
  readonly generateSecret?: () => string;
}

/**
 * Host-only "Play Again" use case from `match_finished`.
 * Rebuilds seats and `tableLosses` strictly from currently active `table_players`
 * so kicked or departed players are never carried into the new match.
 */
export class PlayAgainUseCase {
  readonly #repository: TableRepository;
  readonly #broadcaster: RealtimeBroadcaster;
  readonly #now: () => Date;
  readonly #generateSeed: () => number;
  readonly #generateSecret: () => string;

  constructor(deps: PlayAgainUseCaseDeps) {
    this.#repository = deps.repository;
    this.#broadcaster = deps.broadcaster;
    this.#now = deps.now ?? (() => new Date());
    this.#generateSeed = deps.generateSeed ?? generateCryptoSeed;
    this.#generateSecret = deps.generateSecret ?? (() => crypto.randomUUID());
  }

  async execute(params: {
    readonly tableId: string;
    readonly callerUserId: string;
  }): Promise<Result<StartMatchResult, BackendError>> {
    const { tableId, callerUserId } = params;

    const tableRes = await this.#repository.findTableById(tableId);
    if (!tableRes.ok) {
      return tableRes;
    }
    if (!tableRes.value) {
      return err(backendError("NOT_FOUND", "Table not found."));
    }
    if (tableRes.value.hostUserId !== callerUserId) {
      return err(
        backendError("FORBIDDEN", "Only the table host can start Play Again."),
      );
    }
    if (tableRes.value.status !== "match_finished") {
      return err(
        backendError(
          "TABLE_NOT_FINISHED",
          "Play Again is only available after the current match finishes.",
        ),
      );
    }

    const playersRes = await this.#repository.listActivePlayers(tableId);
    if (!playersRes.ok) {
      return playersRes;
    }
    const firstPlayer = playersRes.value[0];
    if (playersRes.value.length < 2 || !firstPlayer) {
      return err(
        backendError(
          "NOT_ENOUGH_PLAYERS",
          "At least 2 seated players are required to play again.",
        ),
      );
    }

    const latestFinishedRes = await this.#repository
      .findLatestFinishedMatchForTable(tableId);
    if (!latestFinishedRes.ok) {
      return latestFinishedRes;
    }
    const prevWinner = latestFinishedRes.value?.winnerSeatIndex ?? null;
    const winnerStillSeated = prevWinner !== null &&
      playersRes.value.some((player) => player.seatIndex === prevWinner);
    const leadSeatIndex = winnerStillSeated
      ? prevWinner
      : firstPlayer.seatIndex;

    const maxNumberRes = await this.#repository.getMaxMatchNumberForTable(
      tableId,
    );
    if (!maxNumberRes.ok) {
      return maxNumberRes;
    }
    const nextMatchNumber = (maxNumberRes.value ?? 0) + 1;

    return launchFreshMatch({
      repository: this.#repository,
      broadcaster: this.#broadcaster,
      tableId,
      hostUserId: tableRes.value.hostUserId,
      players: playersRes.value,
      nextMatchNumber,
      leadSeatIndex,
      rngSeed: this.#generateSeed(),
      nowIso: this.#now().toISOString(),
      generateSecret: this.#generateSecret,
    });
  }
}
