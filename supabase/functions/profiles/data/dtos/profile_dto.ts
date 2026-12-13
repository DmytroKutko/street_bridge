import type { Tables } from "../../../_shared/supabase/database.types.ts";
import type {
  AccountType,
  GuestMergeResult,
  GuestProfile,
  MatchHistoryEntry,
  NicknameAvailability,
  PlayerSearchItem,
} from "../../domain/entities/profile.ts";

/** Full `public.profiles` Postgres row shape. */
export type ProfileRow = Tables<"profiles">;

/** Column projection mapped into the `GuestProfile` entity. */
export const PROFILE_ENTITY_COLUMNS =
  "user_id, guest_code, display_name, account_type, merged_into_user_id, created_at";

/** Projected `public.profiles` row selected with `PROFILE_ENTITY_COLUMNS`. */
export type ProfileEntityRow = Pick<
  ProfileRow,
  | "user_id"
  | "guest_code"
  | "display_name"
  | "account_type"
  | "merged_into_user_id"
  | "created_at"
>;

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

/** Wire snake_case representation of `GuestProfile` (merge bookkeeping stays server-side). */
export interface GuestProfileWireDto {
  readonly user_id: string;
  readonly guest_code: string;
  readonly display_name: string;
  readonly account_type: AccountType;
  readonly created_at: string;
}

/** Wire body of `GET /profiles/nickname-available`. */
export interface NicknameAvailabilityWireDto {
  readonly display_name: string;
  readonly available: boolean;
  readonly reason: "invalid" | "taken" | null;
}

/** Wire body of `POST /profiles/merge-guest`. */
export interface GuestMergeResultWireDto {
  readonly merged: boolean;
  readonly already_merged: boolean;
  readonly moved_matches: number;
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
export function mapProfileRowToEntity(row: ProfileEntityRow): GuestProfile {
  return {
    userId: row.user_id,
    guestCode: row.guest_code,
    displayName: row.display_name,
    // The `profiles_account_type_check` constraint allows only these two values.
    accountType: row.account_type === "registered" ? "registered" : "guest",
    mergedIntoUserId: row.merged_into_user_id,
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
    account_type: profile.accountType,
    created_at: profile.createdAt,
  };
}

/** Serializes `NicknameAvailability` into the HTTP wire snake_case contract. */
export function serializeNicknameAvailability(
  availability: NicknameAvailability,
): NicknameAvailabilityWireDto {
  return {
    display_name: availability.displayName,
    available: availability.available,
    reason: availability.reason,
  };
}

/** Serializes `GuestMergeResult` into the HTTP wire snake_case contract. */
export function serializeGuestMergeResult(
  result: GuestMergeResult,
): GuestMergeResultWireDto {
  return {
    merged: result.merged,
    already_merged: result.alreadyMerged,
    moved_matches: result.movedMatches,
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
