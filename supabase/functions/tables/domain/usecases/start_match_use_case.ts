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

export interface StartMatchUseCaseDeps {
  readonly repository: TableRepository;
  readonly broadcaster: RealtimeBroadcaster;
  readonly now?: () => Date;
  readonly generateSeed?: () => number;
  readonly generateSecret?: () => string;
}

/**
 * Host-only use case to start a match from a `waiting` lobby.
 * Handles both initial start and restart after an aborted match by computing
 * `nextMatchNumber = (maxMatchNumber ?? 0) + 1` and preserving `tableLosses`.
 */
export class StartMatchUseCase {
  readonly #repository: TableRepository;
  readonly #broadcaster: RealtimeBroadcaster;
  readonly #now: () => Date;
  readonly #generateSeed: () => number;
  readonly #generateSecret: () => string;

  constructor(deps: StartMatchUseCaseDeps) {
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
        backendError("FORBIDDEN", "Only the table host can start a match."),
      );
    }
    if (tableRes.value.status !== "waiting") {
      return err(
        backendError(
          "TABLE_NOT_WAITING",
          "Match can only be started while the table is waiting.",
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
          "At least 2 seated players are required to start a match.",
        ),
      );
    }

    const nowIso = this.#now().toISOString();
    const cancelledRes = await this.#repository.cancelPendingInvitesForTable(
      tableId,
      nowIso,
    );
    if (!cancelledRes.ok) {
      return cancelledRes;
    }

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
      leadSeatIndex: firstPlayer.seatIndex,
      rngSeed: this.#generateSeed(),
      nowIso,
      generateSecret: this.#generateSecret,
      cancelledInvites: cancelledRes.value,
    });
  }
}
