import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import type { TableLobby } from "../entities/table.ts";
import type { TableRepository } from "../repositories/table_repository.ts";

const DEFAULT_MAX_PLAYERS = 4;

/** Creates a private waiting table and seats the caller as host at `seat_index = 0`. */
export class CreateTableUseCase {
  readonly #repository: TableRepository;
  readonly #now: () => Date;

  constructor(repository: TableRepository, now: () => Date = () => new Date()) {
    this.#repository = repository;
    this.#now = now;
  }

  async execute(userId: string): Promise<Result<TableLobby, BackendError>> {
    const profileRes = await this.#repository.findProfileByUserId(userId);
    if (!profileRes.ok) {
      return profileRes;
    }
    if (!profileRes.value) {
      return err(
        backendError(
          "NOT_FOUND",
          "Guest profile must be provisioned before creating a table.",
        ),
      );
    }

    const activeTableRes = await this.#repository.findActiveTableIdForUser(
      userId,
    );
    if (!activeTableRes.ok) {
      return activeTableRes;
    }
    if (activeTableRes.value !== null) {
      return err(
        backendError(
          "ALREADY_IN_TABLE",
          "You are already seated at an active table.",
        ),
      );
    }

    const createdRes = await this.#repository.createTableWithHost(
      userId,
      DEFAULT_MAX_PLAYERS,
    );
    if (!createdRes.ok) {
      return createdRes;
    }

    const nowIso = this.#now().toISOString();
    const lobbyRes = await this.#repository.loadTableLobby(
      createdRes.value.tableId,
      nowIso,
    );
    if (!lobbyRes.ok) {
      return lobbyRes;
    }
    if (!lobbyRes.value) {
      return err(
        backendError(
          "INTERNAL_ERROR",
          "Newly created table could not be read.",
        ),
      );
    }
    return ok(lobbyRes.value);
  }
}
