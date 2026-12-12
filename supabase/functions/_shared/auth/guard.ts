import type { MiddlewareHandler } from "@hono/hono";
import { backendError } from "../errors/result.ts";
import { errorJson } from "../http/response.ts";
import {
  extractBearerToken,
  type FirebaseJwtVerifyResult,
  type VerifiedFirebaseUser,
  verifyFirebaseJwt,
} from "./firebase_jwt.ts";

/** Hono context variables populated by `createFirebaseAuthGuard`. */
export interface AuthVariables {
  authUser: VerifiedFirebaseUser;
}

export type FirebaseTokenVerifier = (
  token: string,
) => Promise<FirebaseJwtVerifyResult>;

export interface FirebaseAuthGuardOptions {
  readonly firebaseProjectId?: string;
  readonly verifyToken?: FirebaseTokenVerifier;
}

/**
 * Hono middleware that enforces cryptographic RS256 Firebase ID token verification.
 * Rejects missing tokens, raw publishable keys forwarded as Bearer, or invalid JWTs with `401`.
 */
export function createFirebaseAuthGuard(
  options: FirebaseAuthGuardOptions,
): MiddlewareHandler<{ Variables: AuthVariables }> {
  return async (c, next) => {
    const bearerToken = extractBearerToken(c.req.raw);
    const apiKey = c.req.header("apikey") ?? "";

    if (
      !bearerToken ||
      bearerToken === apiKey ||
      bearerToken.startsWith("sb_publishable_")
    ) {
      return errorJson(
        backendError(
          "UNAUTHORIZED",
          "Missing or invalid Firebase Bearer token.",
        ),
      );
    }

    const verifier: FirebaseTokenVerifier = options.verifyToken ??
      ((token) => {
        const projectId = options.firebaseProjectId ?? "";
        if (!projectId) {
          return Promise.resolve({
            ok: false,
            reason: "FIREBASE_PROJECT_ID is not configured on the server.",
          });
        }
        return verifyFirebaseJwt(token, { projectId });
      });

    const verified = await verifier(bearerToken);
    if (!verified.ok) {
      return errorJson(backendError("UNAUTHORIZED", verified.reason));
    }

    c.set("authUser", verified.user);
    await next();
  };
}
