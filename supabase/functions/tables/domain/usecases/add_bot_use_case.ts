import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import {
  botCodeFromUserId,
  pickFreeBotCode,
  serializeTableLobby,
} from "../../../_shared/multiplayer/index.ts";
import type { RealtimeBroadcaster } from "../../../_shared/realtime/broadcaster.ts";
import type { TableLobby } from "../entities/table.ts";
import type { TableRepository } from "../repositories/table_repository.ts";

/**
 * Host-only: seats a "Normal" server bot (`Bot_XXXX`) in the lowest free seat
 * while the table waits or between matches. Bots count as seats, so the host
 * may start solo with 1–3 bots; seats + pending invites never exceed
 * `max_players`. Bot tables are casual-only (ranked play will reject them).
 */
export class AddBotUseCase {
  readonly #repository: TableRepository;
  readonly #broadcaster: RealtimeBroadcaster;
  readonly #now: () => Date;
  readonly #random: () => number;

  constructor(
    repository: TableRepository,
    broadcaster: RealtimeBroadcaster,
    now: () => Date = () => new Date(),
    random: () => number = Math.random,
  ) {
    this.#repository = repository;
    this.#broadcaster = broadcaster;
    this.#now = now;
    this.#random = random;
  }

  async execute(params: {
    readonly tableId: string;
    readonly callerUserId: string;
  }): Promise<Result<TableLobby, BackendError>> {
    const { tableId, callerUserId } = params;
    const nowIso = this.#now().toISOString();

    const tableRes = await this.#repository.findTableById(tableId);
    if (!tableRes.ok) return tableRes;
    const table = tableRes.value;
    if (!table) return err(backendError("NOT_FOUND", "Table not found."));
    if (table.hostUserId !== callerUserId) {
      return err(
        backendError("FORBIDDEN", "Only the table host can add bots."),
      );
    }
    if (table.status !== "waiting" && table.status !== "match_finished") {
      return err(
        backendError(
          "TABLE_NOT_WAITING",
          "Bots can only be added while waiting or after a match finishes.",
        ),
      );
    }

    const expireRes = await this.#repository.expireStaleInvitesForTable(
      tableId,
      nowIso,
    );
    if (!expireRes.ok) return expireRes;
    const [playersRes, pendingRes] = await Promise.all([
      this.#repository.listActivePlayers(tableId),
      this.#repository.listPendingInvitesForTable(tableId, nowIso),
    ]);
    if (!playersRes.ok) return playersRes;
    if (!pendingRes.ok) return pendingRes;
    const players = playersRes.value;
    if (players.length + pendingRes.value.length >= table.maxPlayers) {
      return err(backendError("TABLE_FULL", "This table has no free seat."));
    }

    const occupied = new Set(players.map((player) => player.seatIndex));
    let seatIndex = -1;
    for (let seat = 1; seat < table.maxPlayers; seat++) {
      if (!occupied.has(seat)) {
        seatIndex = seat;
        break;
      }
    }
    if (seatIndex < 0) {
      return err(backendError("TABLE_FULL", "This table has no free seat."));
    }

    const takenCodes = new Set<string>();
    for (const player of players) {
      const code = botCodeFromUserId(player.userId);
      if (code !== null) takenCodes.add(code);
    }
    const addRes = await this.#repository.addBotToTable({
      tableId,
      botCode: pickFreeBotCode(takenCodes, this.#random),
      seatIndex,
    });
    if (!addRes.ok) return addRes;

    const lobbyRes = await this.#repository.loadTableLobby(tableId, nowIso);
    if (!lobbyRes.ok) return lobbyRes;
    if (!lobbyRes.value) {
      return err(backendError("NOT_FOUND", "Table not found."));
    }

    await this.#broadcaster.publishBatch([
      {
        topic: `table:${tableId}`,
        event: "table_updated",
        payload: {
          lobby: serializeTableLobby(lobbyRes.value),
          sent_at: nowIso,
        },
      },
    ]);
    return ok(lobbyRes.value);
  }
}
