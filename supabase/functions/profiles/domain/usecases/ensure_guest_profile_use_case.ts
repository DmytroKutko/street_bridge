import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import type { EnsureProfileResult } from "../entities/profile.ts";
import type { ProfileRepository } from "../repositories/profile_repository.ts";

/** Maximum unique 4-digit guest code insertion attempts before returning 503. */
export const MAX_GUEST_CODE_ATTEMPTS = 15;

/** Function that returns a 4-digit numeric string (`"0000"`–`"9999"`). */
export type GuestCodeGenerator = () => string;

/** Generates a random 4-digit guest code using Web Crypto `Uint32Array`. */
export function defaultGuestCodeGenerator(): string {
  const randomBuffer = new Uint32Array(1);
  crypto.getRandomValues(randomBuffer);
  const value = (randomBuffer[0] ?? 0) % 10_000;
  return value.toString().padStart(4, "0");
}

/** Verified caller identity relevant to profile provisioning. */
export interface EnsureProfileCaller {
  readonly userId: string;
  /** `true` only for Firebase `sign_in_provider == "anonymous"` tokens. */
  readonly isAnonymous: boolean;
}

/**
 * Ensures the authenticated Firebase UID has a profile.
 * Anonymous callers get a unique `Guest_XXXX` profile (retrying up to 15 times
 * on code collisions). Registered callers only ever read their existing row:
 * a missing row yields `REGISTRATION_REQUIRED`, never an auto-created guest.
 */
export class EnsureGuestProfileUseCase {
  constructor(
    private readonly repository: ProfileRepository,
    private readonly generateGuestCode: GuestCodeGenerator =
      defaultGuestCodeGenerator,
    private readonly maxAttempts: number = MAX_GUEST_CODE_ATTEMPTS,
  ) {}

  async execute(
    caller: EnsureProfileCaller,
  ): Promise<Result<EnsureProfileResult, BackendError>> {
    const { userId } = caller;
    if (userId.trim().length === 0) {
      return err(backendError("VALIDATION_ERROR", "User ID is required."));
    }

    const existingResult = await this.repository.findByUserId(userId);
    if (!existingResult.ok) {
      return existingResult;
    }

    if (existingResult.value !== null) {
      return ok({
        profile: existingResult.value,
        created: false,
      });
    }

    if (!caller.isAnonymous) {
      return err(
        backendError(
          "REGISTRATION_REQUIRED",
          "Registered accounts must choose a nickname via /register.",
        ),
      );
    }

    for (let attempt = 0; attempt < this.maxAttempts; attempt += 1) {
      const guestCode = this.generateGuestCode();
      const displayName = `Guest_${guestCode}`;

      const insertResult = await this.repository.insertGuestProfile({
        userId,
        guestCode,
        displayName,
      });
      if (!insertResult.ok) {
        return insertResult;
      }

      if (!insertResult.value.duplicateCode) {
        return ok({
          profile: insertResult.value.profile,
          created: insertResult.value.alreadyExisted !== true,
        });
      }
    }

    return err(
      backendError(
        "PROFILE_CODE_EXHAUSTED",
        "Unable to allocate a unique guest code after maximum retry attempts.",
      ),
    );
  }
}
