import {
  type BackendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import { humanUserIdsFromRows } from "../../../_shared/multiplayer/index.ts";
import type { SupabaseAdminClient } from "../../../_shared/supabase/clients.ts";
import type {
  SeatedPlayer,
  TableGuestProfile,
  TableLobby,
  TableMatchRecord,
  TableRecord,
} from "../../domain/entities/table.ts";
import {
  mapPostgresError,
  toGuestProfile,
  toSeatedPlayer,
  toTableInvite,
  toTableMatchRecord,
  toTableRecord,
} from "../dtos/table_dto.ts";

/** Batch-loads `display_name` values for a list of user IDs in a single PK query. */
export async function fetchDisplayNamesByUserId(
  client: SupabaseAdminClient,
  userIds: readonly string[],
): Promise<Result<Record<string, string>, BackendError>> {
  const uniqueIds = [...new Set(userIds)];
  if (uniqueIds.length === 0) {
    return ok({});
  }

  const { data, error } = await client
    .from("profiles")
    .select("user_id, display_name")
    .in("user_id", uniqueIds);

  if (error) {
    return err(mapPostgresError(error, "Failed to load player display names"));
  }

  const map: Record<string, string> = {};
  for (const row of data ?? []) {
    map[row.user_id] = row.display_name;
  }
  return ok(map);
}

export async function queryProfileByUserId(
  client: SupabaseAdminClient,
  userId: string,
): Promise<Result<TableGuestProfile | null, BackendError>> {
  const { data, error } = await client
    .from("profiles")
    .select("*")
    .eq("user_id", userId)
    .maybeSingle();

  if (error) {
    return err(mapPostgresError(error, "Failed to fetch profile"));
  }
  return ok(data ? toGuestProfile(data) : null);
}

export async function queryActiveTableIdForUser(
  client: SupabaseAdminClient,
  userId: string,
): Promise<Result<string | null, BackendError>> {
  const { data, error } = await client
    .from("table_players")
    .select("table_id")
    .eq("user_id", userId)
    .is("left_at", null)
    .maybeSingle();

  if (error) {
    return err(mapPostgresError(error, "Failed to query active table"));
  }
  return ok(data?.table_id ?? null);
}

export async function queryTableById(
  client: SupabaseAdminClient,
  tableId: string,
): Promise<Result<TableRecord | null, BackendError>> {
  const { data, error } = await client
    .from("tables")
    .select("*")
    .eq("id", tableId)
    .maybeSingle();

  if (error) {
    return err(mapPostgresError(error, "Failed to fetch table"));
  }
  return ok(data ? toTableRecord(data) : null);
}

export async function queryActiveMatchForTable(
  client: SupabaseAdminClient,
  tableId: string,
): Promise<Result<TableMatchRecord | null, BackendError>> {
  const { data, error } = await client
    .from("matches")
    .select("*")
    .eq("table_id", tableId)
    .in("status", ["in_progress", "paused"])
    .order("match_number", { ascending: false })
    .limit(1)
    .maybeSingle();

  if (error) {
    return err(mapPostgresError(error, "Failed to fetch active match"));
  }
  return ok(data ? toTableMatchRecord(data) : null);
}

export async function queryLatestFinishedMatchForTable(
  client: SupabaseAdminClient,
  tableId: string,
): Promise<Result<TableMatchRecord | null, BackendError>> {
  const { data, error } = await client
    .from("matches")
    .select("*")
    .eq("table_id", tableId)
    .eq("status", "finished")
    .order("match_number", { ascending: false })
    .limit(1)
    .maybeSingle();

  if (error) {
    return err(mapPostgresError(error, "Failed to fetch finished match"));
  }
  return ok(data ? toTableMatchRecord(data) : null);
}

export async function queryMaxMatchNumberForTable(
  client: SupabaseAdminClient,
  tableId: string,
): Promise<Result<number | null, BackendError>> {
  const { data, error } = await client
    .from("matches")
    .select("match_number")
    .eq("table_id", tableId)
    .order("match_number", { ascending: false })
    .limit(1)
    .maybeSingle();

  if (error) {
    return err(mapPostgresError(error, "Failed to query max match number"));
  }
  return ok(data?.match_number ?? null);
}

export async function queryActivePlayers(
  client: SupabaseAdminClient,
  tableId: string,
): Promise<Result<readonly SeatedPlayer[], BackendError>> {
  const tableRes = await queryTableById(client, tableId);
  if (!tableRes.ok) {
    return tableRes;
  }
  const table = tableRes.value;
  if (!table) {
    return ok([]);
  }

  const { data: rows, error } = await client
    .from("table_players")
    .select("*")
    .eq("table_id", tableId)
    .is("left_at", null)
    .order("seat_index", { ascending: true });

  if (error) {
    return err(mapPostgresError(error, "Failed to list seated players"));
  }

  const activeMatchRes = await queryActiveMatchForTable(client, tableId);
  if (!activeMatchRes.ok) {
    return activeMatchRes;
  }

  const namesRes = await fetchDisplayNamesByUserId(
    client,
    humanUserIdsFromRows(rows ?? []),
  );
  if (!namesRes.ok) {
    return namesRes;
  }

  const disconnected = new Set(activeMatchRes.value?.disconnectedUserIds ?? []);
  return ok(
    (rows ?? []).map((row) =>
      toSeatedPlayer({
        row,
        hostUserId: table.hostUserId,
        displayNameByUserId: namesRes.value,
        disconnectedUserIds: disconnected,
      })
    ),
  );
}

export async function queryTableLobby(
  client: SupabaseAdminClient,
  tableId: string,
  nowIso: string,
): Promise<Result<TableLobby | null, BackendError>> {
  const tableRes = await queryTableById(client, tableId);
  if (!tableRes.ok) {
    return tableRes;
  }
  const table = tableRes.value;
  if (!table) {
    return ok(null);
  }

  const [playersRes, invitesRes, activeMatchRes] = await Promise.all([
    client
      .from("table_players")
      .select("*")
      .eq("table_id", tableId)
      .is("left_at", null)
      .order("seat_index", { ascending: true }),
    client
      .from("table_invites")
      .select("*")
      .eq("table_id", tableId)
      .eq("status", "pending")
      .gt("expires_at", nowIso)
      .order("created_at", { ascending: true }),
    queryActiveMatchForTable(client, tableId),
  ]);

  if (playersRes.error) {
    return err(
      mapPostgresError(playersRes.error, "Failed to load lobby players"),
    );
  }
  if (invitesRes.error) {
    return err(
      mapPostgresError(invitesRes.error, "Failed to load lobby invites"),
    );
  }
  if (!activeMatchRes.ok) {
    return activeMatchRes;
  }

  const playerRows = playersRes.data ?? [];
  const inviteRows = invitesRes.data ?? [];
  const namesRes = await fetchDisplayNamesByUserId(client, [
    ...humanUserIdsFromRows(playerRows),
    ...inviteRows.flatMap((i) => [i.inviter_user_id, i.invitee_user_id]),
  ]);
  if (!namesRes.ok) {
    return namesRes;
  }

  const disconnected = new Set(activeMatchRes.value?.disconnectedUserIds ?? []);
  return ok({
    tableId: table.tableId,
    hostUserId: table.hostUserId,
    status: table.status,
    maxPlayers: table.maxPlayers,
    players: playerRows.map((row) =>
      toSeatedPlayer({
        row,
        hostUserId: table.hostUserId,
        displayNameByUserId: namesRes.value,
        disconnectedUserIds: disconnected,
      })
    ),
    pendingInvites: inviteRows.map((row) => toTableInvite(row, namesRes.value)),
    activeMatchId: activeMatchRes.value?.matchId ?? null,
    updatedAt: table.updatedAt,
  });
}
