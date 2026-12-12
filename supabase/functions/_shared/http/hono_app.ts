import { Hono } from "@hono/hono";
import type { z } from "zod";
import {
  type AuthVariables,
  createFirebaseAuthGuard,
  type FirebaseAuthGuardOptions,
} from "../auth/guard.ts";
import {
  type BackendError,
  backendError,
  err,
  ok,
  type Result,
} from "../errors/result.ts";
import { preflightResponse } from "./cors.ts";
import { errorJson } from "./response.ts";

/**
 * Strips `/functions/v1/<functionName>` or `/<functionName>` from an incoming
 * Request URL so Hono routes stay clean (`/ensure`, `/:tableId/start`, `/`)
 * identically across local `supabase functions serve`, hosted Edge Runtime, and tests.
 */
export function normalizeFunctionRequest(
  req: Request,
  functionName: string,
): Request {
  const url = new URL(req.url);
  const prefixes = [`/functions/v1/${functionName}`, `/${functionName}`];
  for (const prefix of prefixes) {
    if (url.pathname === prefix || url.pathname.startsWith(`${prefix}/`)) {
      const stripped = url.pathname.slice(prefix.length);
      url.pathname = stripped.length > 0 ? stripped : "/";
      return new Request(url.toString(), req);
    }
  }
  return req;
}

/** Creates a Hono sub-app with CORS preflight, Firebase JWT auth, and JSON error handling. */
export function createAuthenticatedFunctionApp(
  authOptions: FirebaseAuthGuardOptions,
): Hono<{ Variables: AuthVariables }> {
  const app = new Hono<{ Variables: AuthVariables }>();

  app.options("*", () => preflightResponse());
  app.use("*", createFirebaseAuthGuard(authOptions));

  app.notFound(() =>
    errorJson(backendError("NOT_FOUND", "Endpoint not found."))
  );

  app.onError((error) => {
    console.error("[EdgeFunction] Unhandled transport error:", error);
    return errorJson(
      backendError("INTERNAL_ERROR", "An unexpected server error occurred."),
    );
  });

  return app;
}

/** Safely parses a JSON request body and validates it with a Zod schema. */
export async function parseJsonBody<TSchema extends z.ZodTypeAny>(
  req: Request,
  schema: TSchema,
  options?: { readonly allowEmpty?: boolean },
): Promise<Result<z.infer<TSchema>, BackendError>> {
  let rawBody: unknown;
  try {
    const text = await req.text();
    if (text.trim().length === 0) {
      if (options?.allowEmpty) {
        rawBody = {};
      } else {
        return err(
          backendError("VALIDATION_ERROR", "Request body must be valid JSON."),
        );
      }
    } else {
      rawBody = JSON.parse(text);
    }
  } catch {
    return err(
      backendError("VALIDATION_ERROR", "Request body must be valid JSON."),
    );
  }

  const parsed = schema.safeParse(rawBody);
  if (!parsed.success) {
    return err(
      backendError("VALIDATION_ERROR", "Request payload validation failed.", {
        details: {
          issues: parsed.error.issues.map((issue) => ({
            path: issue.path.join("."),
            message: issue.message,
          })),
        },
      }),
    );
  }
  return ok(parsed.data);
}
