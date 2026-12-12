import type {
  IssuedRealtimeToken,
  RealtimeTokenSigner,
} from "../../../_shared/auth/realtime_token.ts";
import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../../../_shared/errors/result.ts";

/**
 * Exchanges the caller's verified Firebase identity for a short-lived
 * Supabase-signed token that authorizes their private Realtime channels.
 * Fails closed when the server has no signing secret configured.
 */
export class IssueRealtimeTokenUseCase {
  constructor(private readonly signer: RealtimeTokenSigner | null) {}

  async execute(
    callerUserId: string,
  ): Promise<Result<IssuedRealtimeToken, BackendError>> {
    if (!this.signer) {
      return err(
        backendError(
          "INTERNAL_ERROR",
          "Realtime authorization is not configured on the server.",
        ),
      );
    }
    return ok(await this.signer.sign(callerUserId));
  }
}
