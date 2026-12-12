import { z } from "zod";
import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../errors/result.ts";

const envSchema = z.object({
  APP_ENV: z.enum(["dev", "prod"]).default("dev"),
  SUPABASE_URL: z.string().url("SUPABASE_URL must be a valid URL."),
  SUPABASE_SERVICE_ROLE_KEY: z
    .string()
    .min(1, "SUPABASE_SERVICE_ROLE_KEY is required."),
  FIREBASE_PROJECT_ID: z.string().min(1, "FIREBASE_PROJECT_ID is required."),
  // Optional so functions that never mint Realtime tokens keep booting without it.
  REALTIME_JWT_SECRET: z
    .string()
    .min(32, "REALTIME_JWT_SECRET must be at least 32 characters.")
    .optional(),
});

/** Validated runtime environment for Street Bridge Edge Functions. */
export interface BackendEnv {
  readonly appEnv: "dev" | "prod";
  readonly supabaseUrl: string;
  readonly supabaseServiceRoleKey: string;
  readonly firebaseProjectId: string;
  /**
   * Project JWT secret (HS256) used to sign private Realtime socket tokens,
   * or `null` when not configured (`/profiles/realtime-token` then fails closed).
   */
  readonly realtimeJwtSecret: string | null;
}

export type EnvReader = (key: string) => string | undefined;

/** Parses and validates required Edge Function environment variables with Zod. */
export function loadBackendEnv(
  readEnv: EnvReader = (key) => Deno.env.get(key),
): Result<BackendEnv, BackendError> {
  const serviceKey = readEnv("SUPABASE_SERVICE_ROLE_KEY") ??
    readEnv("SUPABASE_SECRET_KEY");

  const parsed = envSchema.safeParse({
    APP_ENV: readEnv("APP_ENV") ?? "dev",
    SUPABASE_URL: readEnv("SUPABASE_URL"),
    SUPABASE_SERVICE_ROLE_KEY: serviceKey,
    FIREBASE_PROJECT_ID: readEnv("FIREBASE_PROJECT_ID"),
    REALTIME_JWT_SECRET: readEnv("REALTIME_JWT_SECRET") || undefined,
  });

  if (!parsed.success) {
    return err(
      backendError(
        "INTERNAL_ERROR",
        "Server environment configuration is invalid.",
        {
          details: {
            issues: parsed.error.issues.map((issue) => ({
              path: issue.path.join("."),
              message: issue.message,
            })),
          },
        },
      ),
    );
  }

  return ok({
    appEnv: parsed.data.APP_ENV,
    supabaseUrl: parsed.data.SUPABASE_URL,
    supabaseServiceRoleKey: parsed.data.SUPABASE_SERVICE_ROLE_KEY,
    firebaseProjectId: parsed.data.FIREBASE_PROJECT_ID,
    realtimeJwtSecret: parsed.data.REALTIME_JWT_SECRET ?? null,
  });
}
