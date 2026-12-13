import type { BackendError, Result } from "../../../_shared/errors/result.ts";
import type {
  PersistedMatchPrivateState,
  PersistedMatchPublicState,
} from "../../../_shared/multiplayer/index.ts";
import type {
  MatchAbortReason,
  SeatedPlayer,
  TableGuestProfile,
  TableInvite,
  TableInviteStatus,
  TableLobby,
  TableMatchRecord,
  TableRecord,
  TableStatus,
} from "../entities/table.ts";

export interface CreateMatchInput {
  readonly tableId: string;
  readonly matchNumber: number;
  readonly publicState: PersistedMatchPublicState;
  readonly privateState: PersistedMatchPrivateState;
}

/**
 * Pure persistence contract for the `tables` domain.
 * Implemented by `SupabaseTableRepository` in production and an in-memory fake in unit tests.
 */
export interface TableRepository {
  findProfileByUserId(
    userId: string,
  ): Promise<Result<TableGuestProfile | null, BackendError>>;

  findActiveTableIdForUser(
    userId: string,
  ): Promise<Result<string | null, BackendError>>;

  findTableById(
    tableId: string,
  ): Promise<Result<TableRecord | null, BackendError>>;

  loadTableLobby(
    tableId: string,
    nowIso: string,
  ): Promise<Result<TableLobby | null, BackendError>>;

  createTableWithHost(
    hostUserId: string,
    maxPlayers: number,
  ): Promise<Result<TableRecord, BackendError>>;

  listActivePlayers(
    tableId: string,
  ): Promise<Result<readonly SeatedPlayer[], BackendError>>;

  addPlayerToTable(params: {
    readonly tableId: string;
    readonly userId: string;
    readonly seatIndex: number;
  }): Promise<Result<SeatedPlayer, BackendError>>;

  /** Seats a server bot with a per-table unique 4-digit `botCode`. */
  addBotToTable(params: {
    readonly tableId: string;
    readonly botCode: string;
    readonly seatIndex: number;
  }): Promise<Result<SeatedPlayer, BackendError>>;

  /** Marks a human (`userId`) or bot (`bot:XXXX`) seat as left. */
  markPlayerLeft(params: {
    readonly tableId: string;
    readonly userId: string;
    readonly leftAtIso: string;
  }): Promise<Result<void, BackendError>>;

  markAllActivePlayersLeft(
    tableId: string,
    leftAtIso: string,
  ): Promise<Result<void, BackendError>>;

  updateTableStatus(
    tableId: string,
    status: TableStatus,
  ): Promise<Result<void, BackendError>>;

  expireStaleInvitesForTable(
    tableId: string,
    nowIso: string,
  ): Promise<Result<void, BackendError>>;

  expireStaleInvitesForInvitee(
    inviteeUserId: string,
    nowIso: string,
  ): Promise<Result<void, BackendError>>;

  listPendingInvitesForTable(
    tableId: string,
    nowIso: string,
  ): Promise<Result<readonly TableInvite[], BackendError>>;

  listPendingInvitesForInvitee(
    inviteeUserId: string,
    nowIso: string,
  ): Promise<Result<readonly TableInvite[], BackendError>>;

  findInviteById(
    inviteId: string,
  ): Promise<Result<TableInvite | null, BackendError>>;

  createInvite(params: {
    readonly tableId: string;
    readonly inviterUserId: string;
    readonly inviteeUserId: string;
    readonly expiresAtIso: string;
  }): Promise<Result<TableInvite, BackendError>>;

  updateInviteStatus(params: {
    readonly inviteId: string;
    readonly status: TableInviteStatus;
    readonly respondedAtIso: string | null;
  }): Promise<Result<void, BackendError>>;

  cancelPendingInvitesForTable(
    tableId: string,
    respondedAtIso: string,
  ): Promise<Result<readonly TableInvite[], BackendError>>;

  findActiveMatchForTable(
    tableId: string,
  ): Promise<Result<TableMatchRecord | null, BackendError>>;

  findLatestFinishedMatchForTable(
    tableId: string,
  ): Promise<Result<TableMatchRecord | null, BackendError>>;

  getMaxMatchNumberForTable(
    tableId: string,
  ): Promise<Result<number | null, BackendError>>;

  createMatchWithPrivateState(
    input: CreateMatchInput,
  ): Promise<Result<TableMatchRecord, BackendError>>;

  abortActiveMatchesForTable(params: {
    readonly tableId: string;
    readonly reason: MatchAbortReason;
    readonly abortedAtIso: string;
  }): Promise<Result<readonly TableMatchRecord[], BackendError>>;
}
