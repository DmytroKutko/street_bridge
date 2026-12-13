import type { Hono } from "@hono/hono";
import type { AuthVariables } from "../../_shared/auth/guard.ts";
import { parseJsonBody } from "../../_shared/http/hono_app.ts";
import { errorJson, okJson } from "../../_shared/http/response.ts";
import {
  serializeGuestProfile,
  serializeMatchHistoryEntry,
  serializePlayerSearchItem,
} from "../data/dtos/profile_dto.ts";
import type { EnsureGuestProfileUseCase } from "../domain/usecases/ensure_guest_profile_use_case.ts";
import type { GetMatchHistoryUseCase } from "../domain/usecases/get_match_history_use_case.ts";
import type { IssueRealtimeTokenUseCase } from "../domain/usecases/issue_realtime_token_use_case.ts";
import type { SearchPlayersUseCase } from "../domain/usecases/search_players_use_case.ts";
import {
  emptyBodySchema,
  historyQuerySchema,
  queryValidationError,
  searchQuerySchema,
} from "./schemas.ts";

/** Use cases behind the session-level profile routes. */
export interface ProfileRouteUseCases {
  readonly ensureProfile: EnsureGuestProfileUseCase;
  readonly searchPlayers: SearchPlayersUseCase;
  readonly getMatchHistory: GetMatchHistoryUseCase;
  readonly issueRealtimeToken: IssueRealtimeTokenUseCase;
}

/** Registers `/ensure`, `/search`, `/history`, and `/realtime-token`. */
export function registerProfileRoutes(
  app: Hono<{ Variables: AuthVariables }>,
  useCases: ProfileRouteUseCases,
): void {
  app.post("/ensure", async (c) => {
    const bodyResult = await parseJsonBody(c.req.raw, emptyBodySchema, {
      allowEmpty: true,
    });
    if (!bodyResult.ok) {
      return errorJson(bodyResult.error);
    }

    const authUser = c.get("authUser");
    const result = await useCases.ensureProfile.execute({
      userId: authUser.uid,
      isAnonymous: authUser.isAnonymous,
    });
    if (!result.ok) {
      return errorJson(result.error);
    }

    const status = result.value.created ? 201 : 200;
    return okJson(serializeGuestProfile(result.value.profile), status);
  });

  app.get("/search", async (c) => {
    const parsed = searchQuerySchema.safeParse({
      digits: c.req.query("digits"),
      limit: c.req.query("limit"),
    });
    if (!parsed.success) {
      return errorJson(
        queryValidationError("Search query validation failed.", parsed.error),
      );
    }

    const result = await useCases.searchPlayers.execute({
      callerUserId: c.get("authUser").uid,
      digits: parsed.data.digits,
      limit: parsed.data.limit,
    });
    if (!result.ok) {
      return errorJson(result.error);
    }

    return okJson({ items: result.value.map(serializePlayerSearchItem) });
  });

  app.get("/history", async (c) => {
    const parsed = historyQuerySchema.safeParse({
      limit: c.req.query("limit"),
    });
    if (!parsed.success) {
      return errorJson(
        queryValidationError("History query validation failed.", parsed.error),
      );
    }

    const result = await useCases.getMatchHistory.execute({
      callerUserId: c.get("authUser").uid,
      limit: parsed.data.limit,
    });
    if (!result.ok) {
      return errorJson(result.error);
    }

    return okJson({ items: result.value.map(serializeMatchHistoryEntry) });
  });

  app.post("/realtime-token", async (c) => {
    const bodyResult = await parseJsonBody(c.req.raw, emptyBodySchema, {
      allowEmpty: true,
    });
    if (!bodyResult.ok) {
      return errorJson(bodyResult.error);
    }

    const result = await useCases.issueRealtimeToken.execute(
      c.get("authUser").uid,
    );
    if (!result.ok) {
      return errorJson(result.error);
    }

    return okJson({
      token: result.value.token,
      expires_at: result.value.expiresAt,
    });
  });
}
