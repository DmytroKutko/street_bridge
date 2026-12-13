import type { BackendError, Result } from "../../../_shared/errors/result.ts";
import type { ProfileRepository } from "../repositories/profile_repository.ts";

/**
 * Counts the caller's completed match history rows, so the client can decide
 * whether offering a guest history import is worthwhile.
 */
export class GetHistoryCountUseCase {
  constructor(private readonly repository: ProfileRepository) {}

  execute(callerUserId: string): Promise<Result<number, BackendError>> {
    return this.repository.countMatchHistory(callerUserId);
  }
}
