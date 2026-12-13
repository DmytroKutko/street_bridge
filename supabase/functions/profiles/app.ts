import type { Hono } from "@hono/hono";
import {
  type AuthVariables,
  type FirebaseAuthGuardOptions,
  resolveFirebaseTokenVerifier,
} from "../_shared/auth/guard.ts";
import type { RealtimeTokenSigner } from "../_shared/auth/realtime_token.ts";
import { createAuthenticatedFunctionApp } from "../_shared/http/hono_app.ts";
import type { ProfileRepository } from "./domain/repositories/profile_repository.ts";
import { CheckNicknameAvailabilityUseCase } from "./domain/usecases/check_nickname_availability_use_case.ts";
import {
  EnsureGuestProfileUseCase,
  type GuestCodeGenerator,
} from "./domain/usecases/ensure_guest_profile_use_case.ts";
import { GetHistoryCountUseCase } from "./domain/usecases/get_history_count_use_case.ts";
import { GetMatchHistoryUseCase } from "./domain/usecases/get_match_history_use_case.ts";
import { IssueRealtimeTokenUseCase } from "./domain/usecases/issue_realtime_token_use_case.ts";
import { MergeGuestHistoryUseCase } from "./domain/usecases/merge_guest_history_use_case.ts";
import { RegisterProfileUseCase } from "./domain/usecases/register_profile_use_case.ts";
import { SearchPlayersUseCase } from "./domain/usecases/search_players_use_case.ts";
import { registerAccountRoutes } from "./transport/account_routes.ts";
import { registerProfileRoutes } from "./transport/profile_routes.ts";

/** Dependencies injected into `createProfilesApp` for runtime or `app.fetch` tests. */
export interface ProfilesAppDeps {
  readonly repository: ProfileRepository;
  /** Also verifies the guest ID token presented to `/merge-guest`. */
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
  const { repository } = deps;

  registerProfileRoutes(app, {
    ensureProfile: new EnsureGuestProfileUseCase(
      repository,
      deps.generateGuestCode,
    ),
    searchPlayers: new SearchPlayersUseCase(repository),
    getMatchHistory: new GetMatchHistoryUseCase(repository),
    issueRealtimeToken: new IssueRealtimeTokenUseCase(
      deps.realtimeTokenSigner ?? null,
    ),
  });

  registerAccountRoutes(app, {
    checkNickname: new CheckNicknameAvailabilityUseCase(repository),
    registerProfile: new RegisterProfileUseCase(
      repository,
      deps.generateGuestCode,
    ),
    getHistoryCount: new GetHistoryCountUseCase(repository),
    mergeGuestHistory: new MergeGuestHistoryUseCase(
      repository,
      resolveFirebaseTokenVerifier(deps.authOptions),
    ),
  });

  return app;
}
