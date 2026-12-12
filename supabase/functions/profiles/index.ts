import "@supabase/functions-js/edge-runtime.d.ts";
import { withSupabase } from "@supabase/server";
import { HmacRealtimeTokenSigner } from "../_shared/auth/realtime_token.ts";
import { loadBackendEnv } from "../_shared/config/env.ts";
import { preflightResponse } from "../_shared/http/cors.ts";
import { normalizeFunctionRequest } from "../_shared/http/hono_app.ts";
import { errorJson } from "../_shared/http/response.ts";
import { createAdminClient } from "../_shared/supabase/clients.ts";
import { createProfilesApp, type ProfilesAppDeps } from "./app.ts";
import { SupabaseProfileRepository } from "./data/repositories/supabase_profile_repository.ts";

export { createProfilesApp, type ProfilesAppDeps };

const authenticatedHandler = withSupabase(
  { auth: ["publishable", "secret"] },
  async (req, _ctx) => {
    const envResult = loadBackendEnv();
    if (!envResult.ok) {
      return errorJson(envResult.error);
    }

    const adminClient = createAdminClient(envResult.value);
    const repository = new SupabaseProfileRepository(adminClient);
    const app = createProfilesApp({
      repository,
      authOptions: { firebaseProjectId: envResult.value.firebaseProjectId },
      realtimeTokenSigner: envResult.value.realtimeJwtSecret
        ? new HmacRealtimeTokenSigner({
          secret: envResult.value.realtimeJwtSecret,
        })
        : null,
    });

    return await app.fetch(normalizeFunctionRequest(req, "profiles"));
  },
);

export default {
  fetch(req: Request): Promise<Response> | Response {
    if (req.method === "OPTIONS") {
      return preflightResponse();
    }
    return authenticatedHandler(req);
  },
};
