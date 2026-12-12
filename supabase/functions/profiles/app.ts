import type { Hono } from "@hono/hono";
import { z } from "zod";
import type {
  AuthVariables,
  FirebaseAuthGuardOptions,
} from "../_shared/auth/guard.ts";
import type { RealtimeTokenSigner } from "../_shared/auth/realtime_token.ts";
import { backendError } from "../_shared/errors/result.ts";
import {
  createAuthenticatedFunctionApp,
  parseJsonBody,
} from "../_shared/http/hono_app.ts";
import { errorJson, okJson } from "../_shared/http/response.ts";
import {
  serializeGuestProfile,
  serializeMatchHistoryEntry,
  serializePlayerSearchItem,
} from "./data/dtos/profile_dto.ts";
import type { ProfileRepository } from "./domain/repositories/profile_repository.ts";
import {
  EnsureGuestProfileUseCase,
  type GuestCodeGenerator,
} from "./domain/usecases/ensure_guest_profile_use_case.ts";
import { GetMatchHistoryUseCase } from "./domain/usecases/get_match_history_use_case.ts";
import { IssueRealtimeTokenUseCase } from "./domain/usecases/issue_realtime_token_use_case.ts";
import { SearchPlayersUseCase } from "./domain/usecases/search_players_use_case.ts";

const ensureBodySchema = z.object({});
const realtimeTokenBodySchema = z.object({});

const searchQuerySchema = z.object({
  digits: z
    .string()
    .regex(/^[0-9]{0,4}$/, "digits must be 0 to 4 digits.")
    .default(""),
  limit: z
    .string()
    .default("20")
    .pipe(
      z
        .string()
        .regex(/^[0-9]+$/, "limit must be an integer between 1 and 50.")
        .transform((value) => Number.parseInt(value, 10))
        .pipe(z.number().int().min(1).max(50)),
    ),
});

const historyQuerySchema = z.object({
  limit: z
    .string()
    .default("50")
    .pipe(
      z
        .string()
        .regex(/^[0-9]+$/, "limit must be an integer between 1 and 100.")
        .transform((value) => Number.parseInt(value, 10))
        .pipe(z.number().int().min(1).max(100)),
    ),
});

/** Dependencies injected into `createProfilesApp` for runtime or `app.fetch` tests. */
export interface ProfilesAppDeps {
  readonly repository: ProfileRepository;
  readonly authOptions: FirebaseAuthGuardOptions;
  readonly generateGuestCode?: GuestCodeGenerator;
  /** `null` when `REALTIME_JWT_SECRET` is missing: the token route fails closed. */
  readonly realtimeTokenSigner?: RealtimeTokenSigner | null;
}

/** Builds the Hono transport application for `/functions/v1/profiles`. */
export function createProfilesApp(
  deps: ProfilesAppDeps,
): Hono<{ Variables: AuthVariables }> {
  const app = createAuthenticatedFunctionApp(deps.authOptions);
  const ensureProfileUseCase = new EnsureGuestProfileUseCase(
    deps.repository,
    deps.generateGuestCode,
  );
  const searchPlayersUseCase = new SearchPlayersUseCase(deps.repository);
  const getMatchHistoryUseCase = new GetMatchHistoryUseCase(deps.repository);
  const issueRealtimeTokenUseCase = new IssueRealtimeTokenUseCase(
    deps.realtimeTokenSigner ?? null,
  );

  app.post("/ensure", async (c) => {
    const bodyResult = await parseJsonBody(c.req.raw, ensureBodySchema, {
      allowEmpty: true,
    });
    if (!bodyResult.ok) {
      return errorJson(bodyResult.error);
    }

    const authUser = c.get("authUser");
    const result = await ensureProfileUseCase.execute(authUser.uid);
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
        backendError("VALIDATION_ERROR", "Search query validation failed.", {
          details: {
            issues: parsed.error.issues.map((issue) => ({
              path: issue.path.join("."),
              message: issue.message,
            })),
          },
        }),
      );
    }

    const authUser = c.get("authUser");
    const result = await searchPlayersUseCase.execute({
      callerUserId: authUser.uid,
      digits: parsed.data.digits,
      limit: parsed.data.limit,
    });
    if (!result.ok) {
      return errorJson(result.error);
    }

    return okJson({
      items: result.value.map(serializePlayerSearchItem),
    });
  });

  app.get("/history", async (c) => {
    const parsed = historyQuerySchema.safeParse({
      limit: c.req.query("limit"),
    });
    if (!parsed.success) {
      return errorJson(
        backendError("VALIDATION_ERROR", "History query validation failed.", {
          details: {
            issues: parsed.error.issues.map((issue) => ({
              path: issue.path.join("."),
              message: issue.message,
            })),
          },
        }),
      );
    }

    const authUser = c.get("authUser");
    const result = await getMatchHistoryUseCase.execute({
      callerUserId: authUser.uid,
      limit: parsed.data.limit,
    });
    if (!result.ok) {
      return errorJson(result.error);
    }

    return okJson({
      items: result.value.map(serializeMatchHistoryEntry),
    });
  });

  app.post("/realtime-token", async (c) => {
    const bodyResult = await parseJsonBody(c.req.raw, realtimeTokenBodySchema, {
      allowEmpty: true,
    });
    if (!bodyResult.ok) {
      return errorJson(bodyResult.error);
    }

    const authUser = c.get("authUser");
    const result = await issueRealtimeTokenUseCase.execute(authUser.uid);
    if (!result.ok) {
      return errorJson(result.error);
    }

    return okJson({
      token: result.value.token,
      expires_at: result.value.expiresAt,
    });
  });

  return app;
}
