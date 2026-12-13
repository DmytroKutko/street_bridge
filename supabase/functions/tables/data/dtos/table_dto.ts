import type { PostgrestError } from "@supabase/supabase-js";
import {
  type BackendError,
  backendError,
} from "../../../_shared/errors/result.ts";
import {
  seatDisplayNameFromRow,
  seatUserIdFromRow,
} from "../../../_shared/multiplayer/index.ts";
import type { Tables } from "../../../_shared/supabase/database.types.ts";
import type {
  MultiplayerMatchStatus,
  SeatedPlayer,
  TableGuestProfile,
  TableInvite,
  TableInviteStatus,
  TableMatchRecord,
  TableRecord,
  TableStatus,
} from "../../domain/entities/table.ts";

export type ProfileRow = Tables<"profiles">;
export type TableRow = Tables<"tables">;
export type TablePlayerRow = Tables<"table_players">;
export type TableInviteRow = Tables<"table_invites">;
export type MatchRow = Tables<"matches">;

export function toGuestProfile(row: ProfileRow): TableGuestProfile {
  return {
    userId: row.user_id,
    guestCode: row.guest_code,
    displayName: row.display_name,
    createdAt: row.created_at,
  };
}

export function toTableRecord(row: TableRow): TableRecord {
  return {
    tableId: row.id,
    hostUserId: row.host_user_id,
    status: row.status as TableStatus,
    maxPlayers: row.max_players,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

/** Maps a seat row; bots get `bot:XXXX` / `Bot_XXXX` and are always connected. */
export function toSeatedPlayer(params: {
  readonly row: TablePlayerRow;
  readonly hostUserId: string;
  readonly displayNameByUserId: Readonly<Record<string, string>>;
  readonly disconnectedUserIds: ReadonlySet<string>;
}): SeatedPlayer {
  const { row, hostUserId, displayNameByUserId, disconnectedUserIds } = params;
  const userId = seatUserIdFromRow(row);
  return {
    seatIndex: row.seat_index,
    userId,
    displayName: seatDisplayNameFromRow(
      row,
      new Map(Object.entries(displayNameByUserId)),
    ),
    isHost: row.user_id === hostUserId,
    tableLosses: row.table_losses,
    isConnected: row.is_bot || !disconnectedUserIds.has(userId),
    joinedAt: row.joined_at,
    isBot: row.is_bot,
  };
}

export function toTableInvite(
  row: TableInviteRow,
  displayNames: Readonly<Record<string, string>>,
): TableInvite {
  return {
    inviteId: row.id,
    tableId: row.table_id,
    inviterUserId: row.inviter_user_id,
    inviterDisplayName: displayNames[row.inviter_user_id] ??
      row.inviter_user_id,
    inviteeUserId: row.invitee_user_id,
    inviteeDisplayName: displayNames[row.invitee_user_id] ??
      row.invitee_user_id,
    status: row.status as TableInviteStatus,
    createdAt: row.created_at,
    expiresAt: row.expires_at,
  };
}

export function toTableMatchRecord(row: MatchRow): TableMatchRecord {
  return {
    matchId: row.id,
    tableId: row.table_id,
    matchNumber: row.match_number,
    status: row.status as MultiplayerMatchStatus,
    stateVersion: row.state_version,
    winnerSeatIndex: row.winner_seat_index,
    disconnectedUserIds: [...row.disconnected_user_ids],
    pausedAt: row.paused_at,
    pauseExpiresAt: row.pause_expires_at,
    startedAt: row.started_at,
  };
}

/** Maps Postgres constraint violations to canonical backend errors. */
export function mapPostgresError(
  error: PostgrestError,
  fallbackMessage: string,
): BackendError {
  if (error.code === "23505") {
    const combined = `${error.message} ${error.details ?? ""}`;
    if (combined.includes("table_players_single_active_table_uidx")) {
      return backendError(
        "ALREADY_IN_TABLE",
        "Player is already seated at an active table.",
      );
    }
    if (combined.includes("table_players_active_seat_uidx")) {
      return backendError("TABLE_FULL", "Seat is no longer available.");
    }
    if (combined.includes("table_invites_pending_unique_uidx")) {
      return backendError(
        "INVITE_ALREADY_PENDING",
        "An active invite is already pending for this player.",
      );
    }
  }
  return backendError("INTERNAL_ERROR", `${fallbackMessage}: ${error.message}`);
}
