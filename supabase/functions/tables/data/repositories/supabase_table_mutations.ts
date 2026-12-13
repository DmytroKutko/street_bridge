import {
  type BackendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import { botCodeFromUserId } from "../../../_shared/multiplayer/index.ts";
import type { SupabaseAdminClient } from "../../../_shared/supabase/clients.ts";
import type { Json } from "../../../_shared/supabase/database.types.ts";
import type {
  MatchAbortReason,
  SeatedPlayer,
  TableMatchRecord,
  TableRecord,
  TableStatus,
} from "../../domain/entities/table.ts";
import type { CreateMatchInput } from "../../domain/repositories/table_repository.ts";
import {
  mapPostgresError,
  toSeatedPlayer,
  toTableMatchRecord,
  toTableRecord,
} from "../dtos/table_dto.ts";
import {
  fetchDisplayNamesByUserId,
  queryTableById,
} from "./supabase_table_queries.ts";

export async function mutateCreateTableWithHost(
  client: SupabaseAdminClient,
  hostUserId: string,
  maxPlayers: number,
): Promise<Result<TableRecord, BackendError>> {
  const { data: tableRow, error: tableError } = await client
    .from("tables")
    .insert({
      host_user_id: hostUserId,
      status: "waiting",
      max_players: maxPlayers,
    })
    .select("*")
    .single();

  if (tableError || !tableRow) {
    return err(
      tableError
        ? mapPostgresError(tableError, "Failed to create table")
        : { code: "INTERNAL_ERROR", message: "Failed to create table." },
    );
  }

  const { error: seatError } = await client.from("table_players").insert({
    table_id: tableRow.id,
    user_id: hostUserId,
    seat_index: 0,
    table_losses: 0,
  });

  if (seatError) {
    // Clean up orphan table if host raced into another active table.
    await client.from("tables").delete().eq("id", tableRow.id);
    return err(mapPostgresError(seatError, "Failed to seat table host"));
  }

  return ok(toTableRecord(tableRow));
}

export async function mutateAddPlayerToTable(
  client: SupabaseAdminClient,
  params: {
    readonly tableId: string;
    readonly userId: string;
    readonly seatIndex: number;
  },
): Promise<Result<SeatedPlayer, BackendError>> {
  const tableRes = await queryTableById(client, params.tableId);
  if (!tableRes.ok) {
    return tableRes;
  }

  const { data: row, error } = await client
    .from("table_players")
    .insert({
      table_id: params.tableId,
      user_id: params.userId,
      seat_index: params.seatIndex,
      table_losses: 0,
    })
    .select("*")
    .single();

  if (error || !row) {
    return err(
      error
        ? mapPostgresError(error, "Failed to seat player at table")
        : { code: "INTERNAL_ERROR", message: "Failed to seat player." },
    );
  }

  const namesRes = await fetchDisplayNamesByUserId(client, [params.userId]);
  if (!namesRes.ok) {
    return namesRes;
  }

  return ok(
    toSeatedPlayer({
      row,
      hostUserId: tableRes.value?.hostUserId ?? "",
      displayNameByUserId: namesRes.value,
      disconnectedUserIds: new Set<string>(),
    }),
  );
}

export async function mutateMarkPlayerLeft(
  client: SupabaseAdminClient,
  params: {
    readonly tableId: string;
    readonly userId: string;
    readonly leftAtIso: string;
  },
): Promise<Result<void, BackendError>> {
  // Bot seats have no `user_id`; they are addressed by their per-table code.
  const botCode = botCodeFromUserId(params.userId);
  const base = client
    .from("table_players")
    .update({ left_at: params.leftAtIso })
    .eq("table_id", params.tableId)
    .is("left_at", null);
  const { error } = botCode === null
    ? await base.eq("user_id", params.userId)
    : await base.eq("is_bot", true).eq("bot_code", botCode);

  if (error) {
    return err(mapPostgresError(error, "Failed to mark player as left"));
  }
  return ok(undefined);
}

/** Seats a server bot (`user_id = null`, `is_bot = true`, 4-digit code). */
export async function mutateAddBotToTable(
  client: SupabaseAdminClient,
  params: {
    readonly tableId: string;
    readonly botCode: string;
    readonly seatIndex: number;
  },
): Promise<Result<SeatedPlayer, BackendError>> {
  const tableRes = await queryTableById(client, params.tableId);
  if (!tableRes.ok) {
    return tableRes;
  }

  const { data: row, error } = await client
    .from("table_players")
    .insert({
      table_id: params.tableId,
      user_id: null,
      is_bot: true,
      bot_code: params.botCode,
      seat_index: params.seatIndex,
      table_losses: 0,
    })
    .select("*")
    .single();

  if (error || !row) {
    return err(
      error
        ? mapPostgresError(error, "Failed to seat bot at table")
        : { code: "INTERNAL_ERROR", message: "Failed to seat bot." },
    );
  }

  return ok(
    toSeatedPlayer({
      row,
      hostUserId: tableRes.value?.hostUserId ?? "",
      displayNameByUserId: {},
      disconnectedUserIds: new Set<string>(),
    }),
  );
}

export async function mutateMarkAllActivePlayersLeft(
  client: SupabaseAdminClient,
  tableId: string,
  leftAtIso: string,
): Promise<Result<void, BackendError>> {
  const { error } = await client
    .from("table_players")
    .update({ left_at: leftAtIso })
    .eq("table_id", tableId)
    .is("left_at", null);

  if (error) {
    return err(mapPostgresError(error, "Failed to clear seated players"));
  }
  return ok(undefined);
}

export async function mutateUpdateTableStatus(
  client: SupabaseAdminClient,
  tableId: string,
  status: TableStatus,
): Promise<Result<void, BackendError>> {
  const { error } = await client
    .from("tables")
    .update({ status })
    .eq("id", tableId);

  if (error) {
    return err(mapPostgresError(error, "Failed to update table status"));
  }
  return ok(undefined);
}

export async function mutateCreateMatchWithPrivateState(
  client: SupabaseAdminClient,
  input: CreateMatchInput,
): Promise<Result<TableMatchRecord, BackendError>> {
  const { data: matchRow, error: matchError } = await client
    .from("matches")
    .insert({
      table_id: input.tableId,
      match_number: input.matchNumber,
      status: "in_progress",
      state_version: 1,
      public_state: input.publicState as unknown as NonNullable<Json>,
      disconnected_user_ids: [],
    })
    .select("*")
    .single();

  if (matchError || !matchRow) {
    return err(
      matchError
        ? mapPostgresError(matchError, "Failed to create match")
        : { code: "INTERNAL_ERROR", message: "Failed to create match." },
    );
  }

  const { error: privateError } = await client
    .from("match_private_states")
    .insert({
      match_id: matchRow.id,
      private_state: input.privateState as unknown as NonNullable<Json>,
    });

  if (privateError) {
    await client.from("matches").delete().eq("id", matchRow.id);
    return err(
      mapPostgresError(privateError, "Failed to persist match private state"),
    );
  }

  return ok(toTableMatchRecord(matchRow));
}

export async function mutateAbortActiveMatchesForTable(
  client: SupabaseAdminClient,
  params: {
    readonly tableId: string;
    readonly reason: MatchAbortReason;
    readonly abortedAtIso: string;
  },
): Promise<Result<readonly TableMatchRecord[], BackendError>> {
  const { data: rows, error } = await client
    .from("matches")
    .update({
      status: "aborted",
      aborted_reason: params.reason,
      finished_at: params.abortedAtIso,
      paused_at: null,
      pause_expires_at: null,
    })
    .eq("table_id", params.tableId)
    .in("status", ["in_progress", "paused"])
    .select("*");

  if (error) {
    return err(mapPostgresError(error, "Failed to abort active match"));
  }
  return ok((rows ?? []).map(toTableMatchRecord));
}
