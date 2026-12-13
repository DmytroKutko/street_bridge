import type { BackendError, Result } from "../../../_shared/errors/result.ts";
import type {
  GuestMergeOutcome,
  GuestProfile,
  MatchHistoryEntry,
  PlayerSearchItem,
} from "../entities/profile.ts";

/** Parameters required to persist a new anonymous guest profile. */
export interface InsertGuestProfileInput {
  readonly userId: string;
  readonly guestCode: string;
  readonly displayName: string;
}

/** Result of attempting to insert a unique `Guest_XXXX` profile. */
export type InsertGuestProfileOutcome =
  | {
    readonly duplicateCode: false;
    /** Set when a concurrent request already inserted this `userId` row. */
    readonly alreadyExisted?: boolean;
    readonly profile: GuestProfile;
  }
  | { readonly duplicateCode: true };

/** Parameters required to persist a new registered profile. */
export interface InsertRegisteredProfileInput {
  readonly userId: string;
  readonly guestCode: string;
  readonly displayName: string;
}

/**
 * Outcome of a registered-profile write.
 * `conflict` = the caller's row appeared or changed concurrently (re-read and retry).
 */
export type RegisteredProfileWriteOutcome =
  | { readonly kind: "written"; readonly profile: GuestProfile }
  | { readonly kind: "nickname_taken" }
  | { readonly kind: "duplicate_code" }
  | { readonly kind: "conflict" };

/** Storage contract for profile provisioning, registration, search, and history. */
export interface ProfileRepository {
  /** Looks up an existing profile by verified Firebase UID. */
  findByUserId(
    userId: string,
  ): Promise<Result<GuestProfile | null, BackendError>>;

  /** Inserts a new profile, signalling `duplicateCode: true` on `guest_code` collision. */
  insertGuestProfile(
    input: InsertGuestProfileInput,
  ): Promise<Result<InsertGuestProfileOutcome, BackendError>>;

  /** Inserts a brand-new registered profile for a UID that has no row yet. */
  insertRegisteredProfile(
    input: InsertRegisteredProfileInput,
  ): Promise<Result<RegisteredProfileWriteOutcome, BackendError>>;

  /**
   * Promotes the caller's unmerged guest row (UID kept by Firebase account
   * linking) to `registered` with the chosen nickname.
   */
  promoteGuestToRegistered(
    userId: string,
    displayName: string,
  ): Promise<Result<RegisteredProfileWriteOutcome, BackendError>>;

  /** True when another profile (not `exceptUserId`) holds the name case-insensitively. */
  isDisplayNameTaken(
    displayName: string,
    exceptUserId: string,
  ): Promise<Result<boolean, BackendError>>;

  /** Searches unmerged profiles by `guest_code` substring excluding the caller. */
  searchByDigits(
    callerUserId: string,
    digits: string,
    limit: number,
  ): Promise<Result<readonly PlayerSearchItem[], BackendError>>;

  /** Lists completed (`±125`) matches in which `callerUserId` participated, newest first. */
  listMatchHistory(
    callerUserId: string,
    limit: number,
  ): Promise<Result<readonly MatchHistoryEntry[], BackendError>>;

  /** Exact number of `match_history` rows in which `callerUserId` participated. */
  countMatchHistory(
    callerUserId: string,
  ): Promise<Result<number, BackendError>>;

  /** Runs the row-locked `merge_guest_into_account` RPC in one transaction. */
  mergeGuestIntoAccount(
    guestUserId: string,
    accountUserId: string,
  ): Promise<Result<GuestMergeOutcome, BackendError>>;
}
