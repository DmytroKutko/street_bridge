import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import { serializeTableLobby } from "../../../_shared/multiplayer/index.ts";
import type { RealtimeBroadcaster } from "../../../_shared/realtime/broadcaster.ts";
import type { TableLobby } from "../entities/table.ts";
import type { TableRepository } from "../repositories/table_repository.ts";

/** Host-only use case to cancel a pending invite on their table. */
export class CancelInviteUseCase {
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
    readonly inviteId: string;
    readonly callerUserId: string;
  }): Promise<Result<TableLobby, BackendError>> {
    const { tableId, inviteId, callerUserId } = params;

    const tableRes = await this.#repository.findTableById(tableId);
    if (!tableRes.ok) {
      return tableRes;
    }
    if (!tableRes.value) {
      return err(backendError("NOT_FOUND", "Table not found."));
    }
    if (tableRes.value.hostUserId !== callerUserId) {
      return err(
        backendError("FORBIDDEN", "Only the table host can cancel invites."),
      );
    }

    const inviteRes = await this.#repository.findInviteById(inviteId);
    if (!inviteRes.ok) {
      return inviteRes;
    }
    if (!inviteRes.value || inviteRes.value.tableId !== tableId) {
      return err(backendError("NOT_FOUND", "Table invite not found."));
    }
    if (inviteRes.value.status !== "pending") {
      return err(
        backendError("INVITE_NOT_PENDING", "This invite is no longer pending."),
      );
    }

    const nowIso = this.#now().toISOString();
    const updateRes = await this.#repository.updateInviteStatus({
      inviteId,
      status: "cancelled",
      respondedAtIso: nowIso,
    });
    if (!updateRes.ok) {
      return updateRes;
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
        topic: `user:${inviteRes.value.inviteeUserId}`,
        event: "invite_cancelled",
        payload: {
          invite_id: inviteId,
          table_id: tableId,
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

    return ok(lobbyRes.value);
  }
}
