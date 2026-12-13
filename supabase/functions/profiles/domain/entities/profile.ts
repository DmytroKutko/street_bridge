/** `guest` = anonymous `Guest_XXXX` player; `registered` = player with a chosen nickname. */
export type AccountType = "guest" | "registered";

/**
 * Canonical player profile provisioned per Firebase UID. Every profile, guest
 * or registered, keeps a unique 4-digit `guestCode` for invite digit search.
 */
export interface GuestProfile {
  readonly userId: string;
  readonly guestCode: string;
  readonly displayName: string;
  readonly accountType: AccountType;
  /** Registered account this guest's history was imported into (server-only, never serialized). */
  readonly mergedIntoUserId: string | null;
  readonly createdAt: string;
}

/** Search result entry returned by live guest-code digit search. */
export interface PlayerSearchItem {
  readonly userId: string;
  readonly guestCode: string;
  readonly displayName: string;
  /** Authoritative DB flag: true if user currently has an active row in `table_players`. */
  readonly inTable: boolean;
}

/** Outcome of ensuring or registering a caller's profile (`created` maps to `201`). */
export interface EnsureProfileResult {
  readonly profile: GuestProfile;
  readonly created: boolean;
}

/** Persisted completed (`±125`) match history record visible to its participants. */
export interface MatchHistoryEntry {
  readonly id: string;
  readonly tableId: string;
  readonly matchId: string | null;
  readonly summary: Readonly<Record<string, unknown>>;
  readonly finishedAt: string;
}

/** Why a nickname cannot be used: bad format/reserved prefix, or held by another player. */
export type NicknameUnavailableReason = "invalid" | "taken";

/** Result of a nickname availability probe. */
export interface NicknameAvailability {
  readonly displayName: string;
  readonly available: boolean;
  readonly reason: NicknameUnavailableReason | null;
}

/** Business outcome of the `merge_guest_into_account` RPC. */
export type GuestMergeStatus =
  | "merged"
  | "already_merged"
  | "nothing_to_merge"
  | "account_not_registered"
  | "guest_not_guest"
  | "merged_elsewhere";

/** Raw outcome of importing a guest's match history into a registered account. */
export interface GuestMergeOutcome {
  readonly status: GuestMergeStatus;
  readonly movedMatches: number;
}

/** Successful guest history import result returned to the client. */
export interface GuestMergeResult {
  readonly merged: boolean;
  readonly alreadyMerged: boolean;
  readonly movedMatches: number;
}
