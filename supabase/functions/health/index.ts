// Setup type definitions for built-in Supabase Runtime APIs
import "@supabase/functions-js/edge-runtime.d.ts";
import { withSupabase } from "@supabase/server";
import { corsHeaders } from "../_shared/cors.ts";

export default {
  fetch: withSupabase({ auth: ["publishable", "secret"] }, (req, _ctx) => {
    if (req.method === "OPTIONS") {
      return new Response("ok", { headers: corsHeaders });
    }

    const environment = Deno.env.get("APP_ENV") ?? "dev";

    return Response.json(
      {
        status: "ok",
        service: "street-bridge",
        environment,
        timestamp: new Date().toISOString(),
      },
      { headers: corsHeaders },
    );
  }),
};
