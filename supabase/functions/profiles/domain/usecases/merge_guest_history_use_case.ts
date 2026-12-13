import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import type { GuestMergeResult } from "../entities/profile.ts";
import type { ProfileRepository } from "../repositories/profile_repository.ts";

/**
 * Verifies a Firebase ID token presented as proof of owning the guest UID.
 * Structurally compatible with the auth guard's `FirebaseTokenVerifier`, so the
 * transport injects the exact same verifier the guard uses.
 */
export type GuestTokenVerifier = (token: string) => Promise<
  | {
    readonly ok: true;
    readonly user: { readonly uid: string; readonly isAnonymous: boolean };
  }
  | { readonly ok: false; readonly reason: string }
>;

/** Verified account caller plus the guest's own ID token. */
export interface MergeGuestHistoryInput {
  readonly accountUserId: string;
  readonly accountIsAnonymous: boolean;
  readonly guestIdToken: string;
}

/**
 * One-time import of an anonymous guest's match history into the caller's
 * registered account. The guest proves ownership with its own (fresh) Firebase
 * ID token; the actual move runs in one row-locked SQL transaction.
 */
export class MergeGuestHistoryUseCase {
  constructor(
    private readonly repository: ProfileRepository,
    private readonly verifyGuestToken: GuestTokenVerifier,
  ) {}

  async execute(
    input: MergeGuestHistoryInput,
  ): Promise<Result<GuestMergeResult, BackendError>> {
    if (input.accountIsAnonymous) {
      return err(
        backendError(
          "ANONYMOUS_ACCOUNT",
          "Sign in with a registered account before importing guest history.",
        ),
      );
    }

    const verified = await this.verifyGuestToken(input.guestIdToken);
    if (!verified.ok) {
      // The verifier reason is deliberately not echoed: it may describe the token.
      return err(
        backendError(
          "GUEST_TOKEN_INVALID",
          "Guest token is invalid or expired.",
        ),
      );
    }
    if (!verified.user.isAnonymous) {
      return err(
        backendError(
          "GUEST_NOT_ANONYMOUS",
          "Only anonymous guest history can be imported.",
        ),
      );
    }
    if (verified.user.uid === input.accountUserId) {
      return err(
        backendError(
          "VALIDATION_ERROR",
          "Guest and account must be different users.",
        ),
      );
    }

    const mergeResult = await this.repository.mergeGuestIntoAccount(
      verified.user.uid,
      input.accountUserId,
    );
    if (!mergeResult.ok) {
      return mergeResult;
    }

    const { status, movedMatches } = mergeResult.value;
    switch (status) {
      case "merged":
        return ok({ merged: true, alreadyMerged: false, movedMatches });
      case "already_merged":
        return ok({ merged: true, alreadyMerged: true, movedMatches: 0 });
      case "nothing_to_merge":
        return ok({ merged: false, alreadyMerged: false, movedMatches: 0 });
      case "account_not_registered":
        return err(
          backendError(
            "REGISTRATION_REQUIRED",
            "Choose a nickname via /register before importing guest history.",
          ),
        );
      case "guest_not_guest":
        return err(
          backendError(
            "GUEST_NOT_ANONYMOUS",
            "Only anonymous guest history can be imported.",
          ),
        );
      case "merged_elsewhere":
        return err(
          backendError(
            "GUEST_ALREADY_MERGED",
            "This guest's history was already imported into another account.",
          ),
        );
    }
  }
}
