/**
 * Zero-dependency WebCrypto RS256 verifier for Firebase Auth ID tokens.
 *
 * Validates signature against Google's public Secure Token JWK set and enforces
 * issuer (`iss`), audience (`aud`), subject (`sub`), and timestamp claims.
 */

const FIREBASE_JWKS_URL =
  "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com";
const CLOCK_SKEW_SECONDS = 60;
const DEFAULT_CACHE_TTL_SECONDS = 3600;

export interface VerifiedFirebaseUser {
  readonly uid: string;
  readonly isAnonymous: boolean;
  readonly signInProvider: string | null;
  readonly role: string | null;
}

export type FirebaseJwtVerifyResult =
  | { readonly ok: true; readonly user: VerifiedFirebaseUser }
  | { readonly ok: false; readonly reason: string };

export interface JwkKey extends JsonWebKey {
  readonly kid?: string;
}

export interface JwksResponse {
  readonly keys: readonly JwkKey[];
  readonly maxAgeSeconds?: number;
}

export interface VerifyFirebaseJwtOptions {
  readonly projectId: string;
  readonly nowSeconds?: number;
  readonly fetchJwks?: () => Promise<JwksResponse>;
}

interface JwtHeader {
  readonly alg?: unknown;
  readonly kid?: unknown;
}

interface JwtPayload {
  readonly iss?: unknown;
  readonly aud?: unknown;
  readonly sub?: unknown;
  readonly exp?: unknown;
  readonly iat?: unknown;
  readonly auth_time?: unknown;
  readonly role?: unknown;
  readonly firebase?: {
    readonly sign_in_provider?: unknown;
  };
}

let cachedKeys: Map<string, JwkKey> | null = null;
let cacheExpiresAtMs = 0;

/** Clears the in-memory JWK cache (intended for deterministic unit tests). */
export function resetFirebaseJwksCache(): void {
  cachedKeys = null;
  cacheExpiresAtMs = 0;
}

/** Extracts a bearer token from an `Authorization` header, or `null` if absent. */
export function extractBearerToken(req: Request): string | null {
  const header = req.headers.get("authorization");
  if (!header) {
    return null;
  }
  const match = /^Bearer\s+(.+)$/i.exec(header.trim());
  if (!match) {
    return null;
  }
  const token = match[1]?.trim();
  return token && token.length > 0 ? token : null;
}

/**
 * Verifies a Firebase ID token (JWT) using RS256 and Google's public JWK set.
 */
export async function verifyFirebaseJwt(
  token: string,
  options: VerifyFirebaseJwtOptions,
): Promise<FirebaseJwtVerifyResult> {
  const parts = token.split(".");
  if (parts.length !== 3) {
    return { ok: false, reason: "Malformed JWT structure." };
  }

  const headerSegment = parts[0];
  const payloadSegment = parts[1];
  const signatureSegment = parts[2];
  if (!headerSegment || !payloadSegment || !signatureSegment) {
    return { ok: false, reason: "Empty JWT segment." };
  }

  const header = decodeJsonSegment<JwtHeader>(headerSegment);
  const payload = decodeJsonSegment<JwtPayload>(payloadSegment);
  if (!header || !payload) {
    return { ok: false, reason: "Invalid base64url JSON in JWT." };
  }

  if (header.alg !== "RS256" || typeof header.kid !== "string" || !header.kid) {
    return { ok: false, reason: "Unsupported JWT algorithm or missing kid." };
  }

  const claimError = validateFirebaseClaims(
    payload,
    options.projectId,
    options.nowSeconds ?? Math.floor(Date.now() / 1000),
  );
  if (claimError) {
    return { ok: false, reason: claimError };
  }

  const jwk = await resolveSigningKey(header.kid, options.fetchJwks);
  if (!jwk) {
    return { ok: false, reason: "Signing key not found for token kid." };
  }

  const signatureBytes = decodeBase64Url(signatureSegment);
  if (!signatureBytes) {
    return { ok: false, reason: "Invalid base64url signature." };
  }

  const isSignatureValid = await verifyRs256Signature(
    jwk,
    `${headerSegment}.${payloadSegment}`,
    signatureBytes,
  );
  if (!isSignatureValid) {
    return { ok: false, reason: "JWT signature verification failed." };
  }

  const signInProvider = typeof payload.firebase?.sign_in_provider === "string"
    ? payload.firebase.sign_in_provider
    : null;

  return {
    ok: true,
    user: {
      uid: payload.sub as string,
      isAnonymous: signInProvider === "anonymous",
      signInProvider,
      role: typeof payload.role === "string" ? payload.role : null,
    },
  };
}

function validateFirebaseClaims(
  payload: JwtPayload,
  projectId: string,
  nowSeconds: number,
): string | null {
  const expectedIssuer = `https://securetoken.google.com/${projectId}`;
  if (payload.iss !== expectedIssuer) {
    return "Invalid token issuer.";
  }
  if (payload.aud !== projectId) {
    return "Invalid token audience.";
  }
  if (
    typeof payload.sub !== "string" ||
    payload.sub.length === 0 ||
    payload.sub.length > 128
  ) {
    return "Invalid token subject.";
  }
  if (typeof payload.exp !== "number" || payload.exp <= nowSeconds) {
    return "Token has expired.";
  }
  if (
    typeof payload.iat !== "number" ||
    payload.iat > nowSeconds + CLOCK_SKEW_SECONDS
  ) {
    return "Token issued-at time is in the future.";
  }
  if (
    typeof payload.auth_time === "number" &&
    payload.auth_time > nowSeconds + CLOCK_SKEW_SECONDS
  ) {
    return "Token auth_time is in the future.";
  }
  return null;
}

async function resolveSigningKey(
  kid: string,
  customFetcher?: () => Promise<JwksResponse>,
): Promise<JwkKey | null> {
  if (customFetcher) {
    const response = await customFetcher();
    return response.keys.find((key) => key.kid === kid) ?? null;
  }

  const nowMs = Date.now();
  if (cachedKeys && nowMs < cacheExpiresAtMs) {
    const hit = cachedKeys.get(kid);
    if (hit) {
      return hit;
    }
  }

  // Refresh once on cold cache or key rotation miss.
  const fetched = await fetchGoogleFirebaseJwks();
  const nextCache = new Map<string, JwkKey>();
  for (const key of fetched.keys) {
    if (key.kid) {
      nextCache.set(key.kid, key);
    }
  }
  cachedKeys = nextCache;
  const ttlSeconds = fetched.maxAgeSeconds ?? DEFAULT_CACHE_TTL_SECONDS;
  cacheExpiresAtMs = nowMs + ttlSeconds * 1000;
  return nextCache.get(kid) ?? null;
}

async function fetchGoogleFirebaseJwks(): Promise<JwksResponse> {
  const response = await fetch(FIREBASE_JWKS_URL);
  if (!response.ok) {
    throw new Error(`Failed to fetch Firebase JWKS: HTTP ${response.status}`);
  }
  const body = (await response.json()) as { keys?: JwkKey[] };
  const cacheControl = response.headers.get("cache-control") ?? "";
  const maxAgeMatch = /max-age=(\d+)/i.exec(cacheControl);
  const maxAgeSeconds = maxAgeMatch?.[1]
    ? Number.parseInt(maxAgeMatch[1], 10)
    : DEFAULT_CACHE_TTL_SECONDS;

  return {
    keys: Array.isArray(body.keys) ? body.keys : [],
    maxAgeSeconds: Number.isFinite(maxAgeSeconds)
      ? maxAgeSeconds
      : DEFAULT_CACHE_TTL_SECONDS,
  };
}

async function verifyRs256Signature(
  jwk: JwkKey,
  signingInput: string,
  signatureBytes: Uint8Array<ArrayBuffer>,
): Promise<boolean> {
  try {
    const cryptoKey = await crypto.subtle.importKey(
      "jwk",
      jwk,
      { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
      false,
      ["verify"],
    );
    const data = new TextEncoder().encode(signingInput);
    return await crypto.subtle.verify(
      "RSASSA-PKCS1-v1_5",
      cryptoKey,
      signatureBytes,
      data,
    );
  } catch {
    return false;
  }
}

function decodeJsonSegment<T>(segment: string): T | null {
  const bytes = decodeBase64Url(segment);
  if (!bytes) {
    return null;
  }
  try {
    return JSON.parse(new TextDecoder().decode(bytes)) as T;
  } catch {
    return null;
  }
}

function decodeBase64Url(input: string): Uint8Array<ArrayBuffer> | null {
  try {
    const normalized = input.replace(/-/g, "+").replace(/_/g, "/");
    const padded = normalized.padEnd(
      normalized.length + ((4 - (normalized.length % 4)) % 4),
      "=",
    );
    const binary = atob(padded);
    const buffer = new ArrayBuffer(binary.length);
    const bytes = new Uint8Array(buffer);
    for (let i = 0; i < binary.length; i += 1) {
      bytes[i] = binary.charCodeAt(i);
    }
    return bytes;
  } catch {
    return null;
  }
}
