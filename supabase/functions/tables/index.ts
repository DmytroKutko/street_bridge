import "@supabase/functions-js/edge-runtime.d.ts";
import { withSupabase } from "@supabase/server";
import { loadBackendEnv } from "../_shared/config/env.ts";
import { preflightResponse } from "../_shared/http/cors.ts";
import { normalizeFunctionRequest } from "../_shared/http/hono_app.ts";
import { errorJson } from "../_shared/http/response.ts";
import { HttpRealtimeBroadcaster } from "../_shared/realtime/broadcaster.ts";
import { createAdminClient } from "../_shared/supabase/clients.ts";
import { SupabaseTableRepository } from "./data/repositories/supabase_table_repository.ts";
import { createTablesApp } from "./transport/app.ts";

const authenticatedHandler = withSupabase(
  { auth: ["publishable", "secret"] },
  async (req) => {
    const envResult = loadBackendEnv();
    if (!envResult.ok) {
      return errorJson(envResult.error);
    }

    const env = envResult.value;
    const adminClient = createAdminClient(env);
    const repository = new SupabaseTableRepository(adminClient);
    const broadcaster = new HttpRealtimeBroadcaster({
      supabaseUrl: env.supabaseUrl,
      serviceKey: env.supabaseServiceRoleKey,
    });

    const app = createTablesApp({
      repository,
      broadcaster,
      authOptions: { firebaseProjectId: env.firebaseProjectId },
    });

    return await app.fetch(normalizeFunctionRequest(req, "tables"));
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
