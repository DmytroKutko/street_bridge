import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import { normalizeNickname, sameNickname } from "../entities/nickname.ts";
import type { EnsureProfileResult } from "../entities/profile.ts";
import type {
  ProfileRepository,
  RegisteredProfileWriteOutcome,
} from "../repositories/profile_repository.ts";
import {
  defaultGuestCodeGenerator,
  type GuestCodeGenerator,
  MAX_GUEST_CODE_ATTEMPTS,
} from "./ensure_guest_profile_use_case.ts";

/** Verified caller plus the requested nickname. */
export interface RegisterProfileInput {
  readonly userId: string;
  readonly isAnonymous: boolean;
  readonly displayName: string;
}

/**
 * Re-reads after a concurrent write on the caller's own row (double tap,
 * parallel tabs) instead of failing; a few passes always converge because
 * each conflict means the row moved to a newer state.
 */
const MAX_REGISTER_PASSES = 3;

/**
 * Turns a non-anonymous Firebase UID into a registered profile.
 * - existing registered row: same nickname → idempotent, other → `ALREADY_REGISTERED`
 * - existing guest row (UID kept by account linking) → promoted in place
 * - no row → inserted with a fresh unique 4-digit `guest_code`
 */
export class RegisterProfileUseCase {
  constructor(
    private readonly repository: ProfileRepository,
    private readonly generateGuestCode: GuestCodeGenerator =
      defaultGuestCodeGenerator,
    private readonly maxCodeAttempts: number = MAX_GUEST_CODE_ATTEMPTS,
  ) {}

  async execute(
    input: RegisterProfileInput,
  ): Promise<Result<EnsureProfileResult, BackendError>> {
    if (input.isAnonymous) {
      return err(
        backendError(
          "ANONYMOUS_ACCOUNT",
          "Sign in with a registered account before choosing a nickname.",
        ),
      );
    }

    const nickname = normalizeNickname(input.displayName);
    if (!nickname.valid) {
      return err(
        backendError(
          "NICKNAME_INVALID",
          "Nickname must be 3-16 letters, digits or underscores and must not start with Guest_ or Bot_.",
        ),
      );
    }

    for (let pass = 0; pass < MAX_REGISTER_PASSES; pass += 1) {
      const existingResult = await this.repository.findByUserId(input.userId);
      if (!existingResult.ok) {
        return existingResult;
      }
      const existing = existingResult.value;

      if (existing?.accountType === "registered") {
        if (sameNickname(existing.displayName, nickname.displayName)) {
          return ok({ profile: existing, created: false });
        }
        return err(
          backendError(
            "ALREADY_REGISTERED",
            "This account already has a nickname.",
          ),
        );
      }

      if (existing !== null) {
        if (existing.mergedIntoUserId !== null) {
          return err(
            backendError(
              "GUEST_ALREADY_MERGED",
              "This guest's history was already imported into another account.",
            ),
          );
        }
        const promoted = await this.repository.promoteGuestToRegistered(
          input.userId,
          nickname.displayName,
        );
        const outcome = this.#resolve(promoted, false);
        if (outcome !== "retry") {
          return outcome;
        }
        continue;
      }

      const inserted = await this.#insertWithFreshCode(
        input.userId,
        nickname.displayName,
      );
      if (inserted !== "retry") {
        return inserted;
      }
    }

    return err(
      backendError(
        "INTERNAL_ERROR",
        "Profile changed concurrently; please retry registration.",
      ),
    );
  }

  async #insertWithFreshCode(
    userId: string,
    displayName: string,
  ): Promise<Result<EnsureProfileResult, BackendError> | "retry"> {
    for (let attempt = 0; attempt < this.maxCodeAttempts; attempt += 1) {
      const inserted = await this.repository.insertRegisteredProfile({
        userId,
        guestCode: this.generateGuestCode(),
        displayName,
      });
      if (inserted.ok && inserted.value.kind === "duplicate_code") {
        continue;
      }
      return this.#resolve(inserted, true);
    }
    return err(
      backendError(
        "PROFILE_CODE_EXHAUSTED",
        "Unable to allocate a unique guest code after maximum retry attempts.",
      ),
    );
  }

  #resolve(
    result: Result<RegisteredProfileWriteOutcome, BackendError>,
    created: boolean,
  ): Result<EnsureProfileResult, BackendError> | "retry" {
    if (!result.ok) {
      return result;
    }
    switch (result.value.kind) {
      case "written":
        return ok({ profile: result.value.profile, created });
      case "nickname_taken":
        return err(
          backendError("NICKNAME_TAKEN", "This nickname is already taken."),
        );
      case "duplicate_code":
      case "conflict":
        return "retry";
    }
  }
}
