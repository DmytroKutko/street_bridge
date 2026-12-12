import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";
import type { PlayerSearchItem } from "../entities/profile.ts";
import type { ProfileRepository } from "../repositories/profile_repository.ts";

/** Input parameters for searching players by `Guest_XXXX` digits. */
export interface SearchPlayersInput {
  readonly callerUserId: string;
  readonly digits: string;
  readonly limit: number;
}

const DIGITS_PATTERN = /^[0-9]{0,4}$/;

/** Validates digit search parameters and returns matching players excluding the caller. */
export class SearchPlayersUseCase {
  constructor(private readonly repository: ProfileRepository) {}

  async execute(
    input: SearchPlayersInput,
  ): Promise<Result<readonly PlayerSearchItem[], BackendError>> {
    if (input.callerUserId.trim().length === 0) {
      return err(
        backendError("VALIDATION_ERROR", "Caller user ID is required."),
      );
    }

    if (!DIGITS_PATTERN.test(input.digits)) {
      return err(
        backendError(
          "VALIDATION_ERROR",
          "Search digits must contain 0 to 4 numeric characters.",
        ),
      );
    }

    if (!Number.isInteger(input.limit) || input.limit < 1 || input.limit > 50) {
      return err(
        backendError(
          "VALIDATION_ERROR",
          "Search limit must be an integer between 1 and 50.",
        ),
      );
    }

    const result = await this.repository.searchByDigits(
      input.callerUserId,
      input.digits,
      input.limit,
    );
    if (!result.ok) {
      return result;
    }

    // Enforce caller exclusion as a domain invariant even if repository filtering drifts.
    return ok(
      result.value.filter((item) => item.userId !== input.callerUserId),
    );
  }
}
