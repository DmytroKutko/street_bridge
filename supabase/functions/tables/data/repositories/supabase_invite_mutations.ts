import {
  type BackendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import type { SupabaseAdminClient } from "../../../_shared/supabase/clients.ts";
import type {
  TableInvite,
  TableInviteStatus,
} from "../../domain/entities/table.ts";
import { mapPostgresError, toTableInvite } from "../dtos/table_dto.ts";
import { fetchDisplayNamesByUserId } from "./supabase_table_queries.ts";

export async function mutateExpireStaleInvitesForTable(
  client: SupabaseAdminClient,
  tableId: string,
  nowIso: string,
): Promise<Result<void, BackendError>> {
  const { error } = await client
    .from("table_invites")
    .update({ status: "expired" })
    .eq("table_id", tableId)
    .eq("status", "pending")
    .lte("expires_at", nowIso);

  if (error) {
    return err(mapPostgresError(error, "Failed to expire table invites"));
  }
  return ok(undefined);
}

export async function mutateExpireStaleInvitesForInvitee(
  client: SupabaseAdminClient,
  inviteeUserId: string,
  nowIso: string,
): Promise<Result<void, BackendError>> {
  const { error } = await client
    .from("table_invites")
    .update({ status: "expired" })
    .eq("invitee_user_id", inviteeUserId)
    .eq("status", "pending")
    .lte("expires_at", nowIso);

  if (error) {
    return err(mapPostgresError(error, "Failed to expire invitee invites"));
  }
  return ok(undefined);
}

export async function mutateCreateInvite(
  client: SupabaseAdminClient,
  params: {
    readonly tableId: string;
    readonly inviterUserId: string;
    readonly inviteeUserId: string;
    readonly expiresAtIso: string;
  },
): Promise<Result<TableInvite, BackendError>> {
  const { data: row, error } = await client
    .from("table_invites")
    .insert({
      table_id: params.tableId,
      inviter_user_id: params.inviterUserId,
      invitee_user_id: params.inviteeUserId,
      status: "pending",
      expires_at: params.expiresAtIso,
    })
    .select("*")
    .single();

  if (error || !row) {
    return err(
      error
        ? mapPostgresError(error, "Failed to create table invite")
        : { code: "INTERNAL_ERROR", message: "Failed to create table invite." },
    );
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

export async function mutateUpdateInviteStatus(
  client: SupabaseAdminClient,
  params: {
    readonly inviteId: string;
    readonly status: TableInviteStatus;
    readonly respondedAtIso: string | null;
  },
): Promise<Result<void, BackendError>> {
  const { error } = await client
    .from("table_invites")
    .update({
      status: params.status,
      responded_at: params.respondedAtIso,
    })
    .eq("id", params.inviteId);

  if (error) {
    return err(mapPostgresError(error, "Failed to update invite status"));
  }
  return ok(undefined);
}

export async function mutateCancelPendingInvitesForTable(
  client: SupabaseAdminClient,
  tableId: string,
  respondedAtIso: string,
): Promise<Result<readonly TableInvite[], BackendError>> {
  const { data: rows, error } = await client
    .from("table_invites")
    .update({ status: "cancelled", responded_at: respondedAtIso })
    .eq("table_id", tableId)
    .eq("status", "pending")
    .select("*");

  if (error) {
    return err(mapPostgresError(error, "Failed to cancel pending invites"));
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
