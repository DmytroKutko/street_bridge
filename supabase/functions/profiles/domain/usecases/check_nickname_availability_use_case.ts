import {
  type BackendError,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import { normalizeNickname } from "../entities/nickname.ts";
import type { NicknameAvailability } from "../entities/profile.ts";
import type { ProfileRepository } from "../repositories/profile_repository.ts";

/** Caller plus the nickname candidate to probe. */
export interface CheckNicknameAvailabilityInput {
  readonly callerUserId: string;
  readonly displayName: string;
}

/**
 * Probes whether a nickname could be registered right now. Advisory only:
 * `/register` re-checks atomically through the `lower(display_name)` unique index.
 * The caller's own current name counts as available (idempotent re-register).
 */
export class CheckNicknameAvailabilityUseCase {
  constructor(private readonly repository: ProfileRepository) {}

  async execute(
    input: CheckNicknameAvailabilityInput,
  ): Promise<Result<NicknameAvailability, BackendError>> {
    const nickname = normalizeNickname(input.displayName);
    if (!nickname.valid) {
      return ok({
        displayName: nickname.displayName,
        available: false,
        reason: "invalid",
      });
    }

    const takenResult = await this.repository.isDisplayNameTaken(
      nickname.displayName,
      input.callerUserId,
    );
    if (!takenResult.ok) {
      return takenResult;
    }

    return ok({
      displayName: nickname.displayName,
      available: !takenResult.value,
      reason: takenResult.value ? "taken" : null,
    });
  }
}
