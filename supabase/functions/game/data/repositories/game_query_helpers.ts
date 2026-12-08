import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import type { TableLobby } from "../../../_shared/multiplayer/index.ts";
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
  for (const row of playerRows) userIds.add(row.user_id);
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

/** Marks a paused match aborted and closes the table + removes all seated players. */
export async function executeAbortAndCloseTable(
  client: SupabaseAdminClient,
  input: AbortMatchAndCloseTableInput,
): Promise<Result<boolean, BackendError>> {
  const matchRes = await client
    .from("matches")
    .update({
      status: "aborted",
      aborted_reason: input.abortedReason,
      finished_at: input.nowIso,
      paused_at: null,
      pause_expires_at: null,
    })
    .eq("id", input.matchId)
    .eq("status", "paused")
    .select("id")
    .maybeSingle();

  if (matchRes.error) {
    return dbError("Failed to abort paused match.", matchRes.error.message);
  }
  if (!matchRes.data) {
    return ok(false);
  }

  const [tableRes, playersRes, invitesRes] = await Promise.all([
    client
      .from("tables")
      .update({ status: "closed" })
      .eq("id", input.tableId),
    client
      .from("table_players")
      .update({ left_at: input.nowIso })
      .eq("table_id", input.tableId)
      .is("left_at", null),
    client
      .from("table_invites")
      .update({ status: "cancelled", responded_at: input.nowIso })
      .eq("table_id", input.tableId)
      .eq("status", "pending"),
  ]);

  if (tableRes.error || playersRes.error || invitesRes.error) {
    return dbError(
      "Failed to close table after match abort.",
      tableRes.error?.message ?? playersRes.error?.message ??
        invitesRes.error?.message ?? "Unknown error",
    );
  }
  return ok(true);
}

/** Marks a paused match aborted, removes disconnected guests, and returns the waiting lobby. */
export async function executeAbortToLobby(
  client: SupabaseAdminClient,
  input: AbortMatchToLobbyInput,
): Promise<Result<TableLobby | null, BackendError>> {
  const matchRes = await client
    .from("matches")
    .update({
      status: "aborted",
      aborted_reason: input.abortedReason,
      finished_at: input.nowIso,
      paused_at: null,
      pause_expires_at: null,
    })
    .eq("id", input.matchId)
    .eq("status", "paused")
    .select("id")
    .maybeSingle();

  if (matchRes.error) {
    return dbError("Failed to abort paused match.", matchRes.error.message);
  }
  if (!matchRes.data) {
    return ok(null);
  }

  if (input.removedUserIds.length > 0) {
    const removeRes = await client
      .from("table_players")
      .update({ left_at: input.nowIso })
      .eq("table_id", input.tableId)
      .is("left_at", null)
      .in("user_id", [...input.removedUserIds]);
    if (removeRes.error) {
      return dbError(
        "Failed to remove disconnected players from table.",
        removeRes.error.message,
      );
    }
  }

  const tableRes = await client
    .from("tables")
    .update({ status: "waiting" })
    .eq("id", input.tableId)
    .select("*")
    .single();
  if (tableRes.error) {
    return dbError(
      "Failed to transition table back to waiting.",
      tableRes.error.message,
    );
  }

  return loadTableLobby(client, tableRes.data);
}
