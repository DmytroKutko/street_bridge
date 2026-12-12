import type { BackendError, Result } from "../../../_shared/errors/result.ts";
import type { MatchHistoryEntry } from "../entities/profile.ts";
import type { ProfileRepository } from "../repositories/profile_repository.ts";

export interface GetMatchHistoryInput {
  readonly callerUserId: string;
  readonly limit: number;
}

/** Loads completed (`±125`) match history records for the authenticated caller. */
export class GetMatchHistoryUseCase {
  constructor(private readonly repository: ProfileRepository) {}

  execute(
    input: GetMatchHistoryInput,
  ): Promise<Result<readonly MatchHistoryEntry[], BackendError>> {
    return this.repository.listMatchHistory(input.callerUserId, input.limit);
  }
}
