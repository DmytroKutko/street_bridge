// Setup type definitions for built-in Supabase Runtime APIs
import "@supabase/functions-js/edge-runtime.d.ts";
import { withSupabase } from "@supabase/server";
import {
  extractBearerToken,
  verifyFirebaseJwt,
} from "../_shared/auth/firebase_jwt.ts";
import { corsHeaders } from "../_shared/cors.ts";

const authenticatedHandler = withSupabase(
  { auth: ["publishable", "secret"] },
  async (req, _ctx) => {
    const environment = Deno.env.get("APP_ENV") ?? "dev";
    const firebaseProjectId = Deno.env.get("FIREBASE_PROJECT_ID") ?? "";
    const bearerToken = extractBearerToken(req);
    const apiKey = req.headers.get("apikey") ?? "";

    // Supabase clients forward the publishable key as Bearer when no user JWT is attached.
    const hasUserJwt = bearerToken !== null &&
      bearerToken !== apiKey &&
      !bearerToken.startsWith("sb_publishable_") &&
      firebaseProjectId.length > 0;

    let auth: {
      authenticated: boolean;
      uid: string | null;
      isAnonymous: boolean;
    } = {
      authenticated: false,
      uid: null,
      isAnonymous: false,
    };

    if (hasUserJwt) {
      const verified = await verifyFirebaseJwt(bearerToken, {
        projectId: firebaseProjectId,
      });
      if (!verified.ok) {
        return Response.json(
          {
            status: "unauthorized",
            error: verified.reason,
          },
          { status: 401, headers: corsHeaders },
        );
      }

      auth = {
        authenticated: true,
        uid: verified.user.uid,
        isAnonymous: verified.user.isAnonymous,
      };
    }

    return Response.json(
      {
        status: "ok",
        service: "street-bridge",
        message: "Street Bridge table is open!",
        environment,
        timestamp: new Date().toISOString(),
        auth,
      },
      { headers: corsHeaders },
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
