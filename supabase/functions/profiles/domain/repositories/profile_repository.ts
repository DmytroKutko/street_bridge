import type { BackendError, Result } from "../../../_shared/errors/result.ts";
import type {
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

/** Storage contract for anonymous guest profile provisioning and player search. */
export interface ProfileRepository {
  /** Looks up an existing profile by verified Firebase UID. */
  findByUserId(
    userId: string,
  ): Promise<Result<GuestProfile | null, BackendError>>;

  /** Inserts a new profile, signalling `duplicateCode: true` on `guest_code` collision. */
  insertGuestProfile(
    input: InsertGuestProfileInput,
  ): Promise<Result<InsertGuestProfileOutcome, BackendError>>;

  /** Searches profiles by `guest_code` substring excluding the caller. */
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
}
