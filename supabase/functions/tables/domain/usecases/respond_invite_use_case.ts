import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import {
  serializeSeatedPlayer,
  serializeTableLobby,
} from "../../../_shared/multiplayer/index.ts";
import type { RealtimeBroadcaster } from "../../../_shared/realtime/broadcaster.ts";
import {
  type RespondInviteAction,
  type RespondInviteResult,
  sanitizeLobbyForViewer,
} from "../entities/table.ts";
import type { TableRepository } from "../repositories/table_repository.ts";

/** Invitee-only use case to accept or decline a pending table invite. */
export class RespondInviteUseCase {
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
    readonly inviteId: string;
    readonly callerUserId: string;
    readonly action: RespondInviteAction;
  }): Promise<Result<RespondInviteResult, BackendError>> {
    const { inviteId, callerUserId, action } = params;

    const inviteRes = await this.#repository.findInviteById(inviteId);
    if (!inviteRes.ok) {
      return inviteRes;
    }
    const invite = inviteRes.value;
    if (!invite) {
      return err(backendError("NOT_FOUND", "Table invite not found."));
    }
    if (invite.inviteeUserId !== callerUserId) {
      return err(
        backendError(
          "FORBIDDEN",
          "Only the invited player can respond to this invite.",
        ),
      );
    }
    if (invite.status !== "pending") {
      return err(
        backendError("INVITE_NOT_PENDING", "This invite is no longer pending."),
      );
    }

    const nowDate = this.#now();
    const nowIso = nowDate.toISOString();
    if (Date.parse(invite.expiresAt) <= nowDate.getTime()) {
      const expireRes = await this.#repository.updateInviteStatus({
        inviteId,
        status: "expired",
        respondedAtIso: null,
      });
      if (!expireRes.ok) {
        return expireRes;
      }
      return err(
        backendError("INVITE_EXPIRED", "This table invite has expired."),
      );
    }

    if (action === "decline") {
      const declineRes = await this.#repository.updateInviteStatus({
        inviteId,
        status: "declined",
        respondedAtIso: nowIso,
      });
      if (!declineRes.ok) {
        return declineRes;
      }

      const lobbyRes = await this.#repository.loadTableLobby(
        invite.tableId,
        nowIso,
      );
      if (!lobbyRes.ok) {
        return lobbyRes;
      }

      const messages = [
        {
          topic: `table:${invite.tableId}`,
          event: "invite_declined",
          payload: {
            table_id: invite.tableId,
            invite_id: invite.inviteId,
            invitee_user_id: invite.inviteeUserId,
            invitee_display_name: invite.inviteeDisplayName,
            sent_at: nowIso,
          },
        },
        ...(lobbyRes.value
          ? [
            {
              topic: `table:${invite.tableId}`,
              event: "table_updated",
              payload: {
                lobby: serializeTableLobby(lobbyRes.value),
                sent_at: nowIso,
              },
            },
          ]
          : []),
      ];
      await this.#broadcaster.publishBatch(messages);
      return ok({ status: "declined" });
    }

    const tableRes = await this.#repository.findTableById(invite.tableId);
    if (!tableRes.ok) {
      return tableRes;
    }
    if (!tableRes.value) {
      return err(backendError("NOT_FOUND", "Table not found."));
    }
    if (tableRes.value.status !== "waiting") {
      return err(
        backendError(
          "TABLE_NOT_WAITING",
          "Cannot accept invite because the table is no longer waiting.",
        ),
      );
    }

    const activeTableRes = await this.#repository.findActiveTableIdForUser(
      callerUserId,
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

    const seatedRes = await this.#repository.listActivePlayers(invite.tableId);
    if (!seatedRes.ok) {
      return seatedRes;
    }

    const occupied = new Set(seatedRes.value.map((p) => p.seatIndex));
    let freeSeat: number | null = null;
    if (seatedRes.value.length < tableRes.value.maxPlayers) {
      for (let seat = 1; seat < tableRes.value.maxPlayers; seat++) {
        if (!occupied.has(seat)) {
          freeSeat = seat;
          break;
        }
      }
    }
    if (freeSeat === null) {
      return err(backendError("TABLE_FULL", "This table is already full."));
    }

    const joinedRes = await this.#repository.addPlayerToTable({
      tableId: invite.tableId,
      userId: callerUserId,
      seatIndex: freeSeat,
    });
    if (!joinedRes.ok) {
      return joinedRes;
    }

    const acceptRes = await this.#repository.updateInviteStatus({
      inviteId,
      status: "accepted",
      respondedAtIso: nowIso,
    });
    if (!acceptRes.ok) {
      return acceptRes;
    }

    const lobbyRes = await this.#repository.loadTableLobby(
      invite.tableId,
      nowIso,
    );
    if (!lobbyRes.ok) {
      return lobbyRes;
    }
    if (!lobbyRes.value) {
      return err(backendError("NOT_FOUND", "Table not found."));
    }

    await this.#broadcaster.publishBatch([
      {
        topic: `table:${invite.tableId}`,
        event: "player_joined",
        payload: {
          table_id: invite.tableId,
          player: serializeSeatedPlayer(joinedRes.value),
          sent_at: nowIso,
        },
      },
      {
        topic: `table:${invite.tableId}`,
        event: "table_updated",
        payload: {
          lobby: serializeTableLobby(lobbyRes.value),
          sent_at: nowIso,
        },
      },
    ]);

    return ok({
      status: "accepted",
      lobby: sanitizeLobbyForViewer(lobbyRes.value, callerUserId),
    });
  }
}
