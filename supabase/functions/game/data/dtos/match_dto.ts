import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import type { TurnEvent } from "../../../_shared/game_rules/index.ts";
import type {
  MatchAbortReason,
  MultiplayerMatchStatus,
  PersistedMatchPrivateState,
  SeatedPlayer,
  TableInvite,
  TableInviteStatus,
  TableLobby,
  TableStatus,
} from "../../../_shared/multiplayer/index.ts";
import {
  seatDisplayNameFromRow,
  seatUserIdFromRow,
} from "../../../_shared/multiplayer/index.ts";
import type { Json, Tables } from "../../../_shared/supabase/database.types.ts";
import type {
  ActiveSeatedPlayer,
  MatchCommandType,
  MatchRecord,
  RecordedMove,
} from "../../domain/entities/match.ts";

export type MatchRow = Tables<"matches">;
export type MatchPrivateStateRow = Tables<"match_private_states">;
export type MatchMoveRow = Tables<"match_moves">;
export type TableRow = Tables<"tables">;
export type TablePlayerRow = Tables<"table_players">;
export type TableInviteRow = Tables<"table_invites">;
export type ProfileRow = Tables<"profiles">;

/** Maps a `public.matches` row and table `host_user_id` into a domain `MatchRecord`. */
export function mapMatchRowToRecord(
  row: MatchRow,
  hostUserId: string,
): MatchRecord {
  return {
    matchId: row.id,
    tableId: row.table_id,
    hostUserId,
    matchNumber: row.match_number,
    status: row.status as MultiplayerMatchStatus,
    stateVersion: row.state_version,
    disconnectedUserIds: [...row.disconnected_user_ids],
    pausedAt: row.paused_at,
    pauseExpiresAt: row.pause_expires_at,
    abortedReason: (row.aborted_reason as MatchAbortReason | null) ?? null,
    winnerSeatIndex: row.winner_seat_index,
    lastMoveId: row.last_move_id,
    startedAt: row.started_at,
    finishedAt: row.finished_at,
  };
}

/** Maps active `table_players` rows into ordered `ActiveSeatedPlayer` domain entities. */
export function mapActiveSeatedPlayers(
  rows: readonly TablePlayerRow[],
  displayNameByUserId: ReadonlyMap<string, string>,
  hostUserId: string,
): readonly ActiveSeatedPlayer[] {
  // Humans only: bot seats live in the session (`PlayerSeat.isBot`) and have
  // no hand channel, presence or pause lifecycle.
  return [...rows]
    .filter((row) => !row.is_bot && row.user_id !== null)
    .sort((a, b) => a.seat_index - b.seat_index)
    .map((row) => ({
      seatIndex: row.seat_index,
      userId: seatUserIdFromRow(row),
      displayName: seatDisplayNameFromRow(row, displayNameByUserId),
      isHost: row.user_id === hostUserId,
      tableLosses: row.table_losses,
      joinedAt: row.joined_at,
    }));
}

/** Maps a `public.match_moves` row into a domain `RecordedMove` for idempotent replays. */
export function mapRecordedMoveRow(row: MatchMoveRow): RecordedMove {
  const resultEvents = Array.isArray(row.result_events)
    ? (row.result_events as unknown as readonly TurnEvent[])
    : [];
  return {
    moveId: row.id,
    matchId: row.match_id,
    stateVersion: row.state_version,
    actorUserId: row.actor_user_id,
    actorSeatIndex: row.actor_seat_index,
    commandType: row.command_type as MatchCommandType,
    resultEvents,
  };
}

/** Validates the structural integrity of a persisted `match_private_states.private_state` JSONB. */
export function parsePersistedPrivateState(
  raw: Json,
): Result<PersistedMatchPrivateState, BackendError> {
  if (typeof raw !== "object" || raw === null || Array.isArray(raw)) {
    return err(
      backendError(
        "INTERNAL_ERROR",
        "Persisted match private_state is malformed.",
      ),
    );
  }
  const candidate = raw as Record<string, unknown>;
  if (
    typeof candidate.session !== "object" ||
    candidate.session === null ||
    typeof candidate.playerChannelSecrets !== "object" ||
    candidate.playerChannelSecrets === null ||
    typeof candidate.rngSeed !== "number"
  ) {
    return err(
      backendError(
        "INTERNAL_ERROR",
        "Persisted match private_state is missing required fields.",
      ),
    );
  }
  return ok(raw as unknown as PersistedMatchPrivateState);
}

/** Maps a table row, active seats, and pending invites into a `TableLobby` snapshot. */
export function mapTableLobby(params: {
  readonly tableRow: TableRow;
  readonly playerRows: readonly TablePlayerRow[];
  readonly inviteRows: readonly TableInviteRow[];
  readonly displayNameByUserId: ReadonlyMap<string, string>;
  readonly activeMatchId: string | null;
}): TableLobby {
  const { tableRow, playerRows, inviteRows, displayNameByUserId } = params;
  const players: SeatedPlayer[] = [...playerRows]
    .sort((a, b) => a.seat_index - b.seat_index)
    .map((row) => ({
      seatIndex: row.seat_index,
      userId: seatUserIdFromRow(row),
      displayName: seatDisplayNameFromRow(row, displayNameByUserId),
      isHost: row.user_id === tableRow.host_user_id,
      tableLosses: row.table_losses,
      isConnected: true,
      joinedAt: row.joined_at,
      isBot: row.is_bot,
    }));

  const pendingInvites: TableInvite[] = inviteRows.map((row) => ({
    inviteId: row.id,
    tableId: row.table_id,
    inviterUserId: row.inviter_user_id,
    inviterDisplayName: displayNameByUserId.get(row.inviter_user_id) ??
      row.inviter_user_id,
    inviteeUserId: row.invitee_user_id,
    inviteeDisplayName: displayNameByUserId.get(row.invitee_user_id) ??
      row.invitee_user_id,
    status: row.status as TableInviteStatus,
    createdAt: row.created_at,
    expiresAt: row.expires_at,
  }));

  return {
    tableId: tableRow.id,
    hostUserId: tableRow.host_user_id,
    status: tableRow.status as TableStatus,
    maxPlayers: tableRow.max_players,
    players,
    pendingInvites,
    activeMatchId: params.activeMatchId,
    updatedAt: tableRow.updated_at,
  };
}
