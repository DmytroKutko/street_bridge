/** Shared CORS headers for all Street Bridge Supabase Edge Functions. */
export const corsHeaders: Record<string, string> = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "GET, POST, DELETE, OPTIONS",
};

/** Standard 200 OK response for browser CORS preflight (`OPTIONS`) requests. */
export function preflightResponse(): Response {
  return new Response("ok", { status: 200, headers: corsHeaders });
}
