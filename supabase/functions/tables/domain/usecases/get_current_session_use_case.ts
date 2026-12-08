import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import { buildMatchPauseState } from "../../../_shared/multiplayer/index.ts";
import {
  type ActiveMatchSummary,
  type CurrentSessionContext,
  sanitizeLobbyForViewer,
} from "../entities/table.ts";
import type { TableRepository } from "../repositories/table_repository.ts";

/** Loads caller's profile, active table lobby, reconnectable match, and pending invites. */
export class GetCurrentSessionUseCase {
  readonly #repository: TableRepository;
  readonly #now: () => Date;

  constructor(repository: TableRepository, now: () => Date = () => new Date()) {
    this.#repository = repository;
    this.#now = now;
  }

  async execute(
    userId: string,
  ): Promise<Result<CurrentSessionContext, BackendError>> {
    const profileRes = await this.#repository.findProfileByUserId(userId);
    if (!profileRes.ok) {
      return profileRes;
    }
    if (!profileRes.value) {
      return err(backendError("NOT_FOUND", "Guest profile not found."));
    }

    const nowIso = this.#now().toISOString();
    const activeTableIdRes = await this.#repository.findActiveTableIdForUser(
      userId,
    );
    if (!activeTableIdRes.ok) {
      return activeTableIdRes;
    }

    if (activeTableIdRes.value !== null) {
      const tableId = activeTableIdRes.value;
      const expireRes = await this.#repository.expireStaleInvitesForTable(
        tableId,
        nowIso,
      );
      if (!expireRes.ok) {
        return expireRes;
      }

      const lobbyRes = await this.#repository.loadTableLobby(tableId, nowIso);
      if (!lobbyRes.ok) {
        return lobbyRes;
      }

      if (lobbyRes.value && lobbyRes.value.status !== "closed") {
        const activeTable = sanitizeLobbyForViewer(lobbyRes.value, userId);
        const matchRes = await this.#repository.findActiveMatchForTable(
          tableId,
        );
        if (!matchRes.ok) {
          return matchRes;
        }

        let activeMatch: ActiveMatchSummary | null = null;
        if (matchRes.value) {
          const displayNameByUserId: Record<string, string> = {};
          for (const player of activeTable.players) {
            displayNameByUserId[player.userId] = player.displayName;
          }
          activeMatch = {
            matchId: matchRes.value.matchId,
            tableId: matchRes.value.tableId,
            matchNumber: matchRes.value.matchNumber,
            status: matchRes.value.status,
            stateVersion: matchRes.value.stateVersion,
            pauseState: buildMatchPauseState({
              disconnectedUserIds: matchRes.value.disconnectedUserIds,
              pausedAt: matchRes.value.pausedAt,
              pauseExpiresAt: matchRes.value.pauseExpiresAt,
              displayNameByUserId,
            }),
            canReconnect: true,
          };
        }

        return ok({
          profile: profileRes.value,
          activeTable,
          activeMatch,
          pendingInvites: [],
        });
      }
    }

    const expireInviteeRes = await this.#repository
      .expireStaleInvitesForInvitee(userId, nowIso);
    if (!expireInviteeRes.ok) {
      return expireInviteeRes;
    }

    const invitesRes = await this.#repository.listPendingInvitesForInvitee(
      userId,
      nowIso,
    );
    if (!invitesRes.ok) {
      return invitesRes;
    }

    return ok({
      profile: profileRes.value,
      activeTable: null,
      activeMatch: null,
      pendingInvites: invitesRes.value,
    });
  }
}
