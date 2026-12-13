import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import {
  isBotUserId,
  serializeTableLobby,
} from "../../../_shared/multiplayer/index.ts";
import type { RealtimeBroadcaster } from "../../../_shared/realtime/broadcaster.ts";
import type { TableLobby } from "../entities/table.ts";
import type { TableRepository } from "../repositories/table_repository.ts";

/**
 * Host-only use case to kick a seated guest — or remove a bot (`bot:XXXX`) —
 * while waiting or between matches.
 */
export class KickPlayerUseCase {
  readonly #repository: TableRepository;
  readonly #broadcaster: RealtimeBroadcaster;
  readonly #now: () => Date;

  constructor(
    repository: TableRepository,
    broadcaster: RealtimeBroadcaster,
    now: () => Date = () => new Date(),
  ) {
    this.#repository = repository;
    this.#broadcaster = broadcaster;
    this.#now = now;
  }

  async execute(params: {
    readonly tableId: string;
    readonly callerUserId: string;
    readonly targetUserId: string;
  }): Promise<Result<TableLobby, BackendError>> {
    const { tableId, callerUserId, targetUserId } = params;

    const tableRes = await this.#repository.findTableById(tableId);
    if (!tableRes.ok) {
      return tableRes;
    }
    if (!tableRes.value) {
      return err(backendError("NOT_FOUND", "Table not found."));
    }
    if (tableRes.value.hostUserId !== callerUserId) {
      return err(
        backendError("FORBIDDEN", "Only the table host can kick players."),
      );
    }
    if (
      tableRes.value.status !== "waiting" &&
      tableRes.value.status !== "match_finished"
    ) {
      return err(
        backendError(
          "TABLE_NOT_WAITING",
          "Players can only be kicked while waiting or after a match finishes.",
        ),
      );
    }
    if (targetUserId === callerUserId) {
      return err(
        backendError(
          "CANNOT_KICK_HOST",
          "The table host cannot kick themselves.",
        ),
      );
    }

    const playersRes = await this.#repository.listActivePlayers(tableId);
    if (!playersRes.ok) {
      return playersRes;
    }
    const targetPlayer = playersRes.value.find(
      (player) => player.userId === targetUserId,
    );
    if (!targetPlayer) {
      return err(
        backendError(
          "NOT_FOUND",
          "Target player is not actively seated at this table.",
        ),
      );
    }

    const nowIso = this.#now().toISOString();
    const leaveRes = await this.#repository.markPlayerLeft({
      tableId,
      userId: targetUserId,
      leftAtIso: nowIso,
    });
    if (!leaveRes.ok) {
      return leaveRes;
    }

    const lobbyRes = await this.#repository.loadTableLobby(tableId, nowIso);
    if (!lobbyRes.ok) {
      return lobbyRes;
    }
    if (!lobbyRes.value) {
      return err(backendError("NOT_FOUND", "Table not found."));
    }

    await this.#broadcaster.publishBatch([
      {
        topic: `table:${tableId}`,
        event: "player_kicked",
        payload: {
          table_id: tableId,
          user_id: targetPlayer.userId,
          display_name: targetPlayer.displayName,
          seat_index: targetPlayer.seatIndex,
          sent_at: nowIso,
        },
      },
      // Bots have no personal channel to notify.
      ...(isBotUserId(targetPlayer.userId) ? [] : [{
        topic: `user:${targetPlayer.userId}`,
        event: "player_kicked",
        payload: {
          table_id: tableId,
          kicked_user_id: targetPlayer.userId,
          reason: "kicked_by_host",
          sent_at: nowIso,
        },
      }]),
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
