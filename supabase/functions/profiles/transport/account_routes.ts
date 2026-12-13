import type { Hono } from "@hono/hono";
import type { AuthVariables } from "../../_shared/auth/guard.ts";
import { parseJsonBody } from "../../_shared/http/hono_app.ts";
import { errorJson, okJson } from "../../_shared/http/response.ts";
import {
  serializeGuestMergeResult,
  serializeGuestProfile,
  serializeNicknameAvailability,
} from "../data/dtos/profile_dto.ts";
import type { CheckNicknameAvailabilityUseCase } from "../domain/usecases/check_nickname_availability_use_case.ts";
import type { GetHistoryCountUseCase } from "../domain/usecases/get_history_count_use_case.ts";
import type { MergeGuestHistoryUseCase } from "../domain/usecases/merge_guest_history_use_case.ts";
import type { RegisterProfileUseCase } from "../domain/usecases/register_profile_use_case.ts";
import {
  mergeGuestBodySchema,
  nicknameQuerySchema,
  queryValidationError,
  registerBodySchema,
} from "./schemas.ts";

/** Use cases behind the registered-account routes. */
export interface AccountRouteUseCases {
  readonly checkNickname: CheckNicknameAvailabilityUseCase;
  readonly registerProfile: RegisterProfileUseCase;
  readonly getHistoryCount: GetHistoryCountUseCase;
  readonly mergeGuestHistory: MergeGuestHistoryUseCase;
}

/** Registers `/nickname-available`, `/register`, `/history-count`, `/merge-guest`. */
export function registerAccountRoutes(
  app: Hono<{ Variables: AuthVariables }>,
  useCases: AccountRouteUseCases,
): void {
  app.get("/nickname-available", async (c) => {
    const parsed = nicknameQuerySchema.safeParse({
      display_name: c.req.query("display_name"),
    });
    if (!parsed.success) {
      return errorJson(
        queryValidationError("Nickname query validation failed.", parsed.error),
      );
    }

    const result = await useCases.checkNickname.execute({
      callerUserId: c.get("authUser").uid,
      displayName: parsed.data.display_name,
    });
    if (!result.ok) {
      return errorJson(result.error);
    }
    return okJson(serializeNicknameAvailability(result.value));
  });

  app.post("/register", async (c) => {
    const bodyResult = await parseJsonBody(c.req.raw, registerBodySchema);
    if (!bodyResult.ok) {
      return errorJson(bodyResult.error);
    }

    const authUser = c.get("authUser");
    const result = await useCases.registerProfile.execute({
      userId: authUser.uid,
      isAnonymous: authUser.isAnonymous,
      displayName: bodyResult.value.display_name,
    });
    if (!result.ok) {
      return errorJson(result.error);
    }

    const status = result.value.created ? 201 : 200;
    return okJson(serializeGuestProfile(result.value.profile), status);
  });

  app.get("/history-count", async (c) => {
    const result = await useCases.getHistoryCount.execute(
      c.get("authUser").uid,
    );
    if (!result.ok) {
      return errorJson(result.error);
    }
    return okJson({ count: result.value });
  });

  app.post("/merge-guest", async (c) => {
    const bodyResult = await parseJsonBody(c.req.raw, mergeGuestBodySchema);
    if (!bodyResult.ok) {
      return errorJson(bodyResult.error);
    }

    const authUser = c.get("authUser");
    const result = await useCases.mergeGuestHistory.execute({
      accountUserId: authUser.uid,
      accountIsAnonymous: authUser.isAnonymous,
      guestIdToken: bodyResult.value.guest_id_token,
    });
    if (!result.ok) {
      return errorJson(result.error);
    }
    return okJson(serializeGuestMergeResult(result.value));
  });
}
