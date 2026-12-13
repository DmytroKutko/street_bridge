import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import {
  humanUserIdsFromRows,
  type TableLobby,
} from "../../../_shared/multiplayer/index.ts";
import type { SupabaseAdminClient } from "../../../_shared/supabase/clients.ts";
import type {
  AbortMatchAndCloseTableInput,
  AbortMatchToLobbyInput,
} from "../../domain/repositories/game_repository.ts";
import { mapTableLobby, type TableRow } from "../dtos/match_dto.ts";

/** Builds a standardized `500 INTERNAL_ERROR` result for unexpected Postgres failures. */
export function dbError(
  message: string,
  detail: string,
): Result<never, BackendError> {
  return err(backendError("INTERNAL_ERROR", message, { details: { detail } }));
}

/** Loads `user_id -> display_name` mappings from `public.profiles`. */
export async function loadDisplayNames(
  client: SupabaseAdminClient,
  userIds: readonly string[],
): Promise<Result<ReadonlyMap<string, string>, BackendError>> {
  if (userIds.length === 0) {
    return ok(new Map());
  }
  const res = await client
    .from("profiles")
    .select("user_id, display_name")
    .in("user_id", [...userIds]);
  if (res.error) {
    return dbError("Failed to load player profiles.", res.error.message);
  }
  const map = new Map<string, string>();
  for (const row of res.data ?? []) {
    map.set(row.user_id, row.display_name);
  }
  return ok(map);
}

/** Loads the current `TableLobby` snapshot for a waiting table after match abort. */
export async function loadTableLobby(
  client: SupabaseAdminClient,
  tableRow: TableRow,
): Promise<Result<TableLobby, BackendError>> {
  const [playersRes, invitesRes] = await Promise.all([
    client
      .from("table_players")
      .select("*")
      .eq("table_id", tableRow.id)
      .is("left_at", null)
      .order("seat_index", { ascending: true }),
    client
      .from("table_invites")
      .select("*")
      .eq("table_id", tableRow.id)
      .eq("status", "pending")
      .order("created_at", { ascending: true }),
  ]);

  if (playersRes.error || invitesRes.error) {
    return dbError(
      "Failed to load updated table lobby.",
      playersRes.error?.message ?? invitesRes.error?.message ?? "Unknown error",
    );
  }

  const playerRows = playersRes.data ?? [];
  const inviteRows = invitesRes.data ?? [];
  const userIds = new Set<string>();
  for (const id of humanUserIdsFromRows(playerRows)) userIds.add(id);
  for (const row of inviteRows) {
    userIds.add(row.inviter_user_id);
    userIds.add(row.invitee_user_id);
  }

  const nameMapRes = await loadDisplayNames(client, [...userIds]);
  if (!nameMapRes.ok) return nameMapRes;

  return ok(
    mapTableLobby({
      tableRow,
      playerRows,
      inviteRows,
      displayNameByUserId: nameMapRes.value,
      activeMatchId: null,
    }),
  );
}

/**
 * Runs the row-locked `abort_paused_match` RPC so the match abort, table
 * transition, seat removals and invite cancellation commit (or fail) together.
 */
async function abortPausedMatch(
  client: SupabaseAdminClient,
  params: {
    readonly matchId: string;
    readonly tableId: string;
    readonly abortedReason: string;
    readonly closeTable: boolean;
    readonly removedUserIds: readonly string[];
    readonly nowIso: string;
  },
): Promise<Result<boolean, BackendError>> {
  const rpcRes = await client.rpc("abort_paused_match", {
    p_match_id: params.matchId,
    p_table_id: params.tableId,
    p_aborted_reason: params.abortedReason,
    p_close_table: params.closeTable,
    p_removed_user_ids: [...params.removedUserIds],
    p_now: params.nowIso,
  });
  if (rpcRes.error) {
    return dbError("Failed to abort paused match.", rpcRes.error.message);
  }
  return ok(rpcRes.data === true);
}

/** Atomically aborts a paused match, closes the table and removes all seated players. */
export function executeAbortAndCloseTable(
  client: SupabaseAdminClient,
  input: AbortMatchAndCloseTableInput,
): Promise<Result<boolean, BackendError>> {
  return abortPausedMatch(client, {
    matchId: input.matchId,
    tableId: input.tableId,
    abortedReason: input.abortedReason,
    closeTable: true,
    removedUserIds: [],
    nowIso: input.nowIso,
  });
}

/** Atomically aborts a paused match, removes disconnected guests, then reads the waiting lobby. */
export async function executeAbortToLobby(
  client: SupabaseAdminClient,
  input: AbortMatchToLobbyInput,
): Promise<Result<TableLobby | null, BackendError>> {
  const abortRes = await abortPausedMatch(client, {
    matchId: input.matchId,
    tableId: input.tableId,
    abortedReason: input.abortedReason,
    closeTable: false,
    removedUserIds: input.removedUserIds,
    nowIso: input.nowIso,
  });
  if (!abortRes.ok) return abortRes;
  if (!abortRes.value) return ok(null);

  const tableRes = await client
    .from("tables")
    .select("*")
    .eq("id", input.tableId)
    .single();
  if (tableRes.error) {
    return dbError(
      "Failed to load table after match abort.",
      tableRes.error.message,
    );
  }

  return loadTableLobby(client, tableRes.data);
}
