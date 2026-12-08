import { createClient, type SupabaseClient } from "@supabase/supabase-js";
import type { BackendEnv } from "../config/env.ts";
import type { Database } from "./database.types.ts";

/** Strongly typed Supabase admin client (server-only, never exposed to clients). */
export type SupabaseAdminClient = SupabaseClient<Database>;

/**
 * Creates a stateless server-side Supabase admin client scoped to a single request.
 * Uses `persistSession: false` so Edge Function isolates never leak auth state.
 */
export function createAdminClient(
  env: Pick<BackendEnv, "supabaseUrl" | "supabaseServiceRoleKey">,
): SupabaseAdminClient {
  return createClient<Database>(env.supabaseUrl, env.supabaseServiceRoleKey, {
    auth: {
      persistSession: false,
      autoRefreshToken: false,
      detectSessionInUrl: false,
    },
  });
}
