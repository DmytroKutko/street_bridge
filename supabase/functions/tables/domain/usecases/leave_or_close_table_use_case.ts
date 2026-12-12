import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import { serializeTableLobby } from "../../../_shared/multiplayer/index.ts";
import type {
  RealtimeBroadcaster,
  RealtimeBroadcastMessage,
} from "../../../_shared/realtime/broadcaster.ts";
import type {
  CloseTableResult,
  LeaveTableResult,
  MatchAbortReason,
} from "../entities/table.ts";
import type { TableRepository } from "../repositories/table_repository.ts";

/** Handles `POST /:tableId/leave` (any seated player) and `POST /:tableId/close` (host). */
export class LeaveOrCloseTableUseCase {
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

  async leave(params: {
    readonly tableId: string;
    readonly callerUserId: string;
  }): Promise<Result<LeaveTableResult, BackendError>> {
    const { tableId, callerUserId } = params;
    const tableRes = await this.#repository.findTableById(tableId);
    if (!tableRes.ok) return tableRes;
    if (!tableRes.value) {
      return err(backendError("NOT_FOUND", "Table not found."));
    }

    const playersRes = await this.#repository.listActivePlayers(tableId);
    if (!playersRes.ok) return playersRes;
    const caller = playersRes.value.find((p) => p.userId === callerUserId);
    if (!caller) {
      return err(
        backendError(
          "FORBIDDEN",
          "Only active seated players can leave this table.",
        ),
      );
    }

    const nowIso = this.#now().toISOString();
    if (tableRes.value.hostUserId === callerUserId) {
      const closed = await this.#teardownTable(
        tableId,
        "player_left",
        "host_left",
        nowIso,
      );
      return closed.ok ? ok({ outcome: "table_closed" }) : closed;
    }

    if (tableRes.value.status === "playing") {
      return this.#guestLeaveDuringPlaying(tableId, callerUserId, nowIso);
    }

    const leaveRes = await this.#repository.markPlayerLeft({
      tableId,
      userId: callerUserId,
      leftAtIso: nowIso,
    });
    if (!leaveRes.ok) return leaveRes;

    const lobbyRes = await this.#repository.loadTableLobby(tableId, nowIso);
    if (!lobbyRes.ok) return lobbyRes;
    if (!lobbyRes.value) {
      return err(backendError("NOT_FOUND", "Table not found."));
    }

    await this.#broadcaster.publishBatch([
      {
        topic: `table:${tableId}`,
        event: "player_left",
        payload: {
          table_id: tableId,
          user_id: caller.userId,
          display_name: caller.displayName,
          seat_index: caller.seatIndex,
          sent_at: nowIso,
        },
      },
      {
        topic: `table:${tableId}`,
        event: "table_updated",
        payload: {
          lobby: serializeTableLobby(lobbyRes.value),
          sent_at: nowIso,
        },
      },
    ]);
    return ok({ outcome: "left_lobby" });
  }

  async close(params: {
    readonly tableId: string;
    readonly callerUserId: string;
  }): Promise<Result<CloseTableResult, BackendError>> {
    const { tableId, callerUserId } = params;
    const tableRes = await this.#repository.findTableById(tableId);
    if (!tableRes.ok) return tableRes;
    if (!tableRes.value) {
      return err(backendError("NOT_FOUND", "Table not found."));
    }
    if (tableRes.value.hostUserId !== callerUserId) {
      return err(
        backendError("FORBIDDEN", "Only the table host can close this table."),
      );
    }
    if (tableRes.value.status === "closed") {
      return ok({ tableId, status: "closed" });
    }

    const teardownRes = await this.#teardownTable(
      tableId,
      "host_closed",
      "host_closed",
      this.#now().toISOString(),
    );
    return teardownRes.ok ? ok({ tableId, status: "closed" }) : teardownRes;
  }

  async #guestLeaveDuringPlaying(
    tableId: string,
    callerUserId: string,
    nowIso: string,
  ): Promise<Result<LeaveTableResult, BackendError>> {
    const abortedRes = await this.#repository.abortActiveMatchesForTable({
      tableId,
      reason: "player_left",
      abortedAtIso: nowIso,
    });
    if (!abortedRes.ok) return abortedRes;

    const leaveRes = await this.#repository.markPlayerLeft({
      tableId,
      userId: callerUserId,
      leftAtIso: nowIso,
    });
    if (!leaveRes.ok) return leaveRes;

    const statusRes = await this.#repository.updateTableStatus(
      tableId,
      "waiting",
    );
    if (!statusRes.ok) return statusRes;

    const lobbyRes = await this.#repository.loadTableLobby(tableId, nowIso);
    if (!lobbyRes.ok) return lobbyRes;
    if (!lobbyRes.value) {
      return err(backendError("NOT_FOUND", "Table not found."));
    }

    const serializedLobby = serializeTableLobby(lobbyRes.value);
    const messages: RealtimeBroadcastMessage[] = [];
    const abortedMatch = abortedRes.value[0];
    if (abortedMatch) {
      messages.push({
        topic: `table:${tableId}`,
        event: "match_aborted",
        payload: {
          match_id: abortedMatch.matchId,
          table_id: tableId,
          reason: "player_left",
          removed_user_ids: [callerUserId],
          lobby: serializedLobby,
          sent_at: nowIso,
        },
      });
    }
    messages.push({
      topic: `table:${tableId}`,
      event: "table_updated",
      payload: { lobby: serializedLobby, sent_at: nowIso },
    });
    await this.#broadcaster.publishBatch(messages);
    return ok({ outcome: "aborted_to_lobby" });
  }

  async #teardownTable(
    tableId: string,
    abortReason: MatchAbortReason,
    closeReason: "host_left" | "host_closed",
    nowIso: string,
  ): Promise<Result<void, BackendError>> {
    const abortRes = await this.#repository.abortActiveMatchesForTable({
      tableId,
      reason: abortReason,
      abortedAtIso: nowIso,
    });
    if (!abortRes.ok) return abortRes;

    const cancelledRes = await this.#repository.cancelPendingInvitesForTable(
      tableId,
      nowIso,
    );
    if (!cancelledRes.ok) return cancelledRes;

    const clearRes = await this.#repository.markAllActivePlayersLeft(
      tableId,
      nowIso,
    );
    if (!clearRes.ok) return clearRes;

    const closeRes = await this.#repository.updateTableStatus(
      tableId,
      "closed",
    );
    if (!closeRes.ok) return closeRes;

    const messages: RealtimeBroadcastMessage[] = cancelledRes.value.map(
      (invite) => ({
        topic: `user:${invite.inviteeUserId}`,
        event: "invite_cancelled",
        payload: {
          invite_id: invite.inviteId,
          table_id: tableId,
          sent_at: nowIso,
        },
      }),
    );
    messages.push({
      topic: `table:${tableId}`,
      event: "table_closed",
      payload: { table_id: tableId, reason: closeReason, sent_at: nowIso },
    });
    await this.#broadcaster.publishBatch(messages);
    return ok(undefined);
  }
}
