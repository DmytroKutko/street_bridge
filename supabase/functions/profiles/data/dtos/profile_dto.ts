import type { Tables } from "../../../_shared/supabase/database.types.ts";
import type {
  GuestProfile,
  MatchHistoryEntry,
  PlayerSearchItem,
} from "../../domain/entities/profile.ts";

/** Full `public.profiles` Postgres row shape. */
export type ProfileRow = Tables<"profiles">;

/** Projected `public.profiles` columns used by player search. */
export type ProfileSearchRow = Pick<
  ProfileRow,
  "user_id" | "guest_code" | "display_name"
>;

/** Projected `public.match_history` row returned for participant history queries. */
export type MatchHistoryRow = Pick<
  Tables<"match_history">,
  "id" | "table_id" | "match_id" | "summary" | "finished_at"
>;

/** Wire snake_case representation of `GuestProfile`. */
export interface GuestProfileWireDto {
  readonly user_id: string;
  readonly guest_code: string;
  readonly display_name: string;
  readonly created_at: string;
}

/** Wire snake_case representation of `PlayerSearchItem`. */
export interface PlayerSearchItemWireDto {
  readonly user_id: string;
  readonly guest_code: string;
  readonly display_name: string;
  readonly in_table: boolean;
}

/** Wire snake_case representation of `MatchHistoryEntry`. */
export interface MatchHistoryEntryWireDto {
  readonly id: string;
  readonly table_id: string;
  readonly match_id: string | null;
  readonly summary: Readonly<Record<string, unknown>>;
  readonly finished_at: string;
}

/** Maps a `public.profiles` row to the pure `GuestProfile` domain entity. */
export function mapProfileRowToEntity(row: ProfileRow): GuestProfile {
  return {
    userId: row.user_id,
    guestCode: row.guest_code,
    displayName: row.display_name,
    createdAt: row.created_at,
  };
}

/** Maps a projected profile row and active seat flag to `PlayerSearchItem`. */
export function mapProfileSearchRowToEntity(
  row: ProfileSearchRow,
  inTable: boolean,
): PlayerSearchItem {
  return {
    userId: row.user_id,
    guestCode: row.guest_code,
    displayName: row.display_name,
    inTable,
  };
}

/** Serializes `GuestProfile` into the HTTP wire snake_case contract. */
export function serializeGuestProfile(
  profile: GuestProfile,
): GuestProfileWireDto {
  return {
    user_id: profile.userId,
    guest_code: profile.guestCode,
    display_name: profile.displayName,
    created_at: profile.createdAt,
  };
}

/** Serializes `PlayerSearchItem` into the HTTP wire snake_case contract. */
export function serializePlayerSearchItem(
  item: PlayerSearchItem,
): PlayerSearchItemWireDto {
  return {
    user_id: item.userId,
    guest_code: item.guestCode,
    display_name: item.displayName,
    in_table: item.inTable,
  };
}

/** Maps a projected `public.match_history` row to `MatchHistoryEntry`. */
export function mapMatchHistoryRowToEntity(
  row: MatchHistoryRow,
): MatchHistoryEntry | null {
  if (
    row.summary === null ||
    typeof row.summary !== "object" ||
    Array.isArray(row.summary)
  ) {
    return null;
  }
  return {
    id: row.id,
    tableId: row.table_id,
    matchId: row.match_id,
    summary: row.summary as Readonly<Record<string, unknown>>,
    finishedAt: row.finished_at,
  };
}

/** Serializes `MatchHistoryEntry` into the HTTP wire snake_case contract. */
export function serializeMatchHistoryEntry(
  entry: MatchHistoryEntry,
): MatchHistoryEntryWireDto {
  return {
    id: entry.id,
    table_id: entry.tableId,
    match_id: entry.matchId,
    summary: entry.summary,
    finished_at: entry.finishedAt,
  };
}
