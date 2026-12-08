import {
  type BackendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import type { SupabaseAdminClient } from "../../../_shared/supabase/clients.ts";
import type { TableInvite } from "../../domain/entities/table.ts";
import { mapPostgresError, toTableInvite } from "../dtos/table_dto.ts";
import { fetchDisplayNamesByUserId } from "./supabase_table_queries.ts";

export async function queryPendingInvitesForTable(
  client: SupabaseAdminClient,
  tableId: string,
  nowIso: string,
): Promise<Result<readonly TableInvite[], BackendError>> {
  const { data: rows, error } = await client
    .from("table_invites")
    .select("*")
    .eq("table_id", tableId)
    .eq("status", "pending")
    .gt("expires_at", nowIso)
    .order("created_at", { ascending: true });

  if (error) {
    return err(mapPostgresError(error, "Failed to list table invites"));
  }

  const ids = (rows ?? []).flatMap((r) => [
    r.inviter_user_id,
    r.invitee_user_id,
  ]);
  const namesRes = await fetchDisplayNamesByUserId(client, ids);
  if (!namesRes.ok) {
    return namesRes;
  }
  return ok((rows ?? []).map((row) => toTableInvite(row, namesRes.value)));
}

export async function queryPendingInvitesForInvitee(
  client: SupabaseAdminClient,
  inviteeUserId: string,
  nowIso: string,
): Promise<Result<readonly TableInvite[], BackendError>> {
  const { data: rows, error } = await client
    .from("table_invites")
    .select("*")
    .eq("invitee_user_id", inviteeUserId)
    .eq("status", "pending")
    .gt("expires_at", nowIso)
    .order("created_at", { ascending: false });

  if (error) {
    return err(mapPostgresError(error, "Failed to list invitee invites"));
  }

  const ids = (rows ?? []).flatMap((r) => [
    r.inviter_user_id,
    r.invitee_user_id,
  ]);
  const namesRes = await fetchDisplayNamesByUserId(client, ids);
  if (!namesRes.ok) {
    return namesRes;
  }
  return ok((rows ?? []).map((row) => toTableInvite(row, namesRes.value)));
}

export async function queryInviteById(
  client: SupabaseAdminClient,
  inviteId: string,
): Promise<Result<TableInvite | null, BackendError>> {
  const { data: row, error } = await client
    .from("table_invites")
    .select("*")
    .eq("id", inviteId)
    .maybeSingle();

  if (error) {
    return err(mapPostgresError(error, "Failed to fetch table invite"));
  }
  if (!row) {
    return ok(null);
  }

  const namesRes = await fetchDisplayNamesByUserId(client, [
    row.inviter_user_id,
    row.invitee_user_id,
  ]);
  if (!namesRes.ok) {
    return namesRes;
  }
  return ok(toTableInvite(row, namesRes.value));
}
