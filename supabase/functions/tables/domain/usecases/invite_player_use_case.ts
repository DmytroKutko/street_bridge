import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import {
  INVITE_TTL_SECONDS,
  serializeTableInvite,
  serializeTableLobby,
} from "../../../_shared/multiplayer/index.ts";
import type { RealtimeBroadcaster } from "../../../_shared/realtime/broadcaster.ts";
import type { InvitePlayerResult } from "../entities/table.ts";
import type { TableRepository } from "../repositories/table_repository.ts";

/** Host-only use case to send a 5-minute table invite to an available player. */
export class InvitePlayerUseCase {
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
    readonly inviteeUserId: string;
  }): Promise<Result<InvitePlayerResult, BackendError>> {
    const { tableId, callerUserId, inviteeUserId } = params;

    if (inviteeUserId === callerUserId) {
      return err(
        backendError("VALIDATION_ERROR", "You cannot invite yourself."),
      );
    }

    const tableRes = await this.#repository.findTableById(tableId);
    if (!tableRes.ok) {
      return tableRes;
    }
    if (!tableRes.value) {
      return err(backendError("NOT_FOUND", "Table not found."));
    }
    if (tableRes.value.hostUserId !== callerUserId) {
      return err(
        backendError("FORBIDDEN", "Only the table host can send invites."),
      );
    }
    if (tableRes.value.status !== "waiting") {
      return err(
        backendError(
          "TABLE_NOT_WAITING",
          "Invites can only be sent while the table is waiting.",
        ),
      );
    }

    const inviteeProfileRes = await this.#repository.findProfileByUserId(
      inviteeUserId,
    );
    if (!inviteeProfileRes.ok) {
      return inviteeProfileRes;
    }
    if (!inviteeProfileRes.value) {
      return err(backendError("NOT_FOUND", "Invitee profile not found."));
    }

    const inviteeActiveRes = await this.#repository.findActiveTableIdForUser(
      inviteeUserId,
    );
    if (!inviteeActiveRes.ok) {
      return inviteeActiveRes;
    }
    if (inviteeActiveRes.value !== null) {
      return err(
        backendError(
          "ALREADY_IN_TABLE",
          "Invited player is already seated at an active table.",
        ),
      );
    }

    const nowDate = this.#now();
    const nowIso = nowDate.toISOString();
    const expireRes = await this.#repository.expireStaleInvitesForTable(
      tableId,
      nowIso,
    );
    if (!expireRes.ok) {
      return expireRes;
    }

    const playersRes = await this.#repository.listActivePlayers(tableId);
    if (!playersRes.ok) {
      return playersRes;
    }
    const pendingRes = await this.#repository.listPendingInvitesForTable(
      tableId,
      nowIso,
    );
    if (!pendingRes.ok) {
      return pendingRes;
    }

    const duplicatePending = pendingRes.value.some(
      (invite) => invite.inviteeUserId === inviteeUserId,
    );
    if (duplicatePending) {
      return err(
        backendError(
          "INVITE_ALREADY_PENDING",
          "An active invite is already pending for this player.",
        ),
      );
    }

    if (
      playersRes.value.length + pendingRes.value.length >=
        tableRes.value.maxPlayers
    ) {
      return err(
        backendError(
          "TABLE_FULL",
          "Table has no open seats or invite slots remaining.",
        ),
      );
    }

    const expiresAtIso = new Date(
      nowDate.getTime() + INVITE_TTL_SECONDS * 1000,
    ).toISOString();

    const createdInviteRes = await this.#repository.createInvite({
      tableId,
      inviterUserId: callerUserId,
      inviteeUserId,
      expiresAtIso,
    });
    if (!createdInviteRes.ok) {
      return createdInviteRes;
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
        topic: `user:${inviteeUserId}`,
        event: "invite_received",
        payload: {
          invite: serializeTableInvite(createdInviteRes.value),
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

    return ok({
      invite: createdInviteRes.value,
      lobby: lobbyRes.value,
    });
  }
}
