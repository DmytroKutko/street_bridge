// Setup type definitions for built-in Supabase Runtime APIs
import "@supabase/functions-js/edge-runtime.d.ts";
import { withSupabase } from "@supabase/server";
import { corsHeaders } from "../_shared/cors.ts";

const authenticatedHandler = withSupabase(
  { auth: ["publishable", "secret"] },
  (_req, _ctx) => {
    const environment = Deno.env.get("APP_ENV") ?? "dev";

    return Promise.resolve(
      Response.json(
        {
          status: "ok",
          service: "street-bridge",
          message: "Street Bridge table is open!",
          environment,
          timestamp: new Date().toISOString(),
        },
        { headers: corsHeaders },
      ),
    );
  },
);

export default {
  fetch(req: Request): Promise<Response> | Response {
    // Handle browser CORS preflight before API key validation.
    if (req.method === "OPTIONS") {
      return new Response("ok", { headers: corsHeaders });
    }

    return authenticatedHandler(req);
  },
};
