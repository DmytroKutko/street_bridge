import type { BackendError, Result } from "../../../_shared/errors/result.ts";
import type { SupabaseAdminClient } from "../../../_shared/supabase/clients.ts";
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
} from "../../domain/entities/table.ts";
import type {
  CreateMatchInput,
  TableRepository,
} from "../../domain/repositories/table_repository.ts";
import {
  mutateCancelPendingInvitesForTable,
  mutateCreateInvite,
  mutateExpireStaleInvitesForInvitee,
  mutateExpireStaleInvitesForTable,
  mutateUpdateInviteStatus,
} from "./supabase_invite_mutations.ts";
import {
  queryInviteById,
  queryPendingInvitesForInvitee,
  queryPendingInvitesForTable,
} from "./supabase_invite_queries.ts";
import {
  mutateAbortActiveMatchesForTable,
  mutateAddBotToTable,
  mutateAddPlayerToTable,
  mutateCreateMatchWithPrivateState,
  mutateCreateTableWithHost,
  mutateMarkAllActivePlayersLeft,
  mutateMarkPlayerLeft,
  mutateUpdateTableStatus,
} from "./supabase_table_mutations.ts";
import {
  queryActiveMatchForTable,
  queryActivePlayers,
  queryActiveTableIdForUser,
  queryLatestFinishedMatchForTable,
  queryMaxMatchNumberForTable,
  queryProfileByUserId,
  queryTableById,
  queryTableLobby,
} from "./supabase_table_queries.ts";

/** Supabase Postgres implementation of `TableRepository` using the admin client. */
export class SupabaseTableRepository implements TableRepository {
  readonly #client: SupabaseAdminClient;

  constructor(client: SupabaseAdminClient) {
    this.#client = client;
  }

  findProfileByUserId(
    userId: string,
  ): Promise<Result<TableGuestProfile | null, BackendError>> {
    return queryProfileByUserId(this.#client, userId);
  }

  findActiveTableIdForUser(
    userId: string,
  ): Promise<Result<string | null, BackendError>> {
    return queryActiveTableIdForUser(this.#client, userId);
  }

  findTableById(
    tableId: string,
  ): Promise<Result<TableRecord | null, BackendError>> {
    return queryTableById(this.#client, tableId);
  }

  loadTableLobby(
    tableId: string,
    nowIso: string,
  ): Promise<Result<TableLobby | null, BackendError>> {
    return queryTableLobby(this.#client, tableId, nowIso);
  }

  createTableWithHost(
    hostUserId: string,
    maxPlayers: number,
  ): Promise<Result<TableRecord, BackendError>> {
    return mutateCreateTableWithHost(this.#client, hostUserId, maxPlayers);
  }

  listActivePlayers(
    tableId: string,
  ): Promise<Result<readonly SeatedPlayer[], BackendError>> {
    return queryActivePlayers(this.#client, tableId);
  }

  addPlayerToTable(params: {
    readonly tableId: string;
    readonly userId: string;
    readonly seatIndex: number;
  }): Promise<Result<SeatedPlayer, BackendError>> {
    return mutateAddPlayerToTable(this.#client, params);
  }

  addBotToTable(params: {
    readonly tableId: string;
    readonly botCode: string;
    readonly seatIndex: number;
  }): Promise<Result<SeatedPlayer, BackendError>> {
    return mutateAddBotToTable(this.#client, params);
  }

  markPlayerLeft(params: {
    readonly tableId: string;
    readonly userId: string;
    readonly leftAtIso: string;
  }): Promise<Result<void, BackendError>> {
    return mutateMarkPlayerLeft(this.#client, params);
  }

  markAllActivePlayersLeft(
    tableId: string,
    leftAtIso: string,
  ): Promise<Result<void, BackendError>> {
    return mutateMarkAllActivePlayersLeft(this.#client, tableId, leftAtIso);
  }

  updateTableStatus(
    tableId: string,
    status: TableStatus,
  ): Promise<Result<void, BackendError>> {
    return mutateUpdateTableStatus(this.#client, tableId, status);
  }

  expireStaleInvitesForTable(
    tableId: string,
    nowIso: string,
  ): Promise<Result<void, BackendError>> {
    return mutateExpireStaleInvitesForTable(this.#client, tableId, nowIso);
  }

  expireStaleInvitesForInvitee(
    inviteeUserId: string,
    nowIso: string,
  ): Promise<Result<void, BackendError>> {
    return mutateExpireStaleInvitesForInvitee(
      this.#client,
      inviteeUserId,
      nowIso,
    );
  }

  listPendingInvitesForTable(
    tableId: string,
    nowIso: string,
  ): Promise<Result<readonly TableInvite[], BackendError>> {
    return queryPendingInvitesForTable(this.#client, tableId, nowIso);
  }

  listPendingInvitesForInvitee(
    inviteeUserId: string,
    nowIso: string,
  ): Promise<Result<readonly TableInvite[], BackendError>> {
    return queryPendingInvitesForInvitee(this.#client, inviteeUserId, nowIso);
  }

  findInviteById(
    inviteId: string,
  ): Promise<Result<TableInvite | null, BackendError>> {
    return queryInviteById(this.#client, inviteId);
  }

  createInvite(params: {
    readonly tableId: string;
    readonly inviterUserId: string;
    readonly inviteeUserId: string;
    readonly expiresAtIso: string;
  }): Promise<Result<TableInvite, BackendError>> {
    return mutateCreateInvite(this.#client, params);
  }

  updateInviteStatus(params: {
    readonly inviteId: string;
    readonly status: TableInviteStatus;
    readonly respondedAtIso: string | null;
  }): Promise<Result<void, BackendError>> {
    return mutateUpdateInviteStatus(this.#client, params);
  }

  cancelPendingInvitesForTable(
    tableId: string,
    respondedAtIso: string,
  ): Promise<Result<readonly TableInvite[], BackendError>> {
    return mutateCancelPendingInvitesForTable(
      this.#client,
      tableId,
      respondedAtIso,
    );
  }

  findActiveMatchForTable(
    tableId: string,
  ): Promise<Result<TableMatchRecord | null, BackendError>> {
    return queryActiveMatchForTable(this.#client, tableId);
  }

  findLatestFinishedMatchForTable(
    tableId: string,
  ): Promise<Result<TableMatchRecord | null, BackendError>> {
    return queryLatestFinishedMatchForTable(this.#client, tableId);
  }

  getMaxMatchNumberForTable(
    tableId: string,
  ): Promise<Result<number | null, BackendError>> {
    return queryMaxMatchNumberForTable(this.#client, tableId);
  }

  createMatchWithPrivateState(
    input: CreateMatchInput,
  ): Promise<Result<TableMatchRecord, BackendError>> {
    return mutateCreateMatchWithPrivateState(this.#client, input);
  }

  abortActiveMatchesForTable(params: {
    readonly tableId: string;
    readonly reason: MatchAbortReason;
    readonly abortedAtIso: string;
  }): Promise<Result<readonly TableMatchRecord[], BackendError>> {
    return mutateAbortActiveMatchesForTable(this.#client, params);
  }
}
