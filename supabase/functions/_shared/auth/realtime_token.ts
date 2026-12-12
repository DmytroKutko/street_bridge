/** Lifetime of a Realtime socket token; clients refresh well before expiry. */
export const REALTIME_TOKEN_TTL_SECONDS = 3600;

/** Short-lived Supabase-signed JWT that authorizes private Realtime channels. */
export interface IssuedRealtimeToken {
  readonly token: string;
  readonly expiresAt: string;
}

/** Signs Realtime socket tokens for an already-verified Firebase UID. */
export interface RealtimeTokenSigner {
  sign(uid: string): Promise<IssuedRealtimeToken>;
}

export interface HmacRealtimeTokenSignerOptions {
  /** The project's JWT secret (HS256), trusted by Supabase Realtime. */
  readonly secret: string;
  readonly ttlSeconds?: number;
  readonly now?: () => Date;
}

const textEncoder = new TextEncoder();

function encodeBase64Url(bytes: Uint8Array): string {
  let binary = "";
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(
    /=+$/,
    "",
  );
}

function encodeSegment(value: unknown): string {
  return encodeBase64Url(textEncoder.encode(JSON.stringify(value)));
}

/**
 * HS256 signer for Realtime tokens.
 *
 * Firebase ID tokens carry no `role` claim (Supabase maps them to `anon`) and
 * are not verifiable by a local Realtime container, so private channels are
 * authorized with this token instead: `sub` is the verified Firebase UID and
 * `role` is `authenticated`, matching the `realtime.messages` RLS policies.
 */
export class HmacRealtimeTokenSigner implements RealtimeTokenSigner {
  readonly #secret: string;
  readonly #ttlSeconds: number;
  readonly #now: () => Date;
  #keyPromise: Promise<CryptoKey> | null = null;

  constructor(options: HmacRealtimeTokenSignerOptions) {
    this.#secret = options.secret;
    this.#ttlSeconds = options.ttlSeconds ?? REALTIME_TOKEN_TTL_SECONDS;
    this.#now = options.now ?? (() => new Date());
  }

  async sign(uid: string): Promise<IssuedRealtimeToken> {
    const issuedAtSeconds = Math.floor(this.#now().getTime() / 1000);
    const expiresAtSeconds = issuedAtSeconds + this.#ttlSeconds;

    const header = encodeSegment({ alg: "HS256", typ: "JWT" });
    const payload = encodeSegment({
      sub: uid,
      role: "authenticated",
      aud: "authenticated",
      iss: "street-bridge-realtime",
      iat: issuedAtSeconds,
      exp: expiresAtSeconds,
    });
    const signingInput = `${header}.${payload}`;

    const signature = await crypto.subtle.sign(
      "HMAC",
      await this.#key(),
      textEncoder.encode(signingInput),
    );

    return {
      token: `${signingInput}.${encodeBase64Url(new Uint8Array(signature))}`,
      expiresAt: new Date(expiresAtSeconds * 1000).toISOString(),
    };
  }

  #key(): Promise<CryptoKey> {
    // Import once per warm isolate; the secret never changes at runtime.
    this.#keyPromise ??= crypto.subtle.importKey(
      "raw",
      textEncoder.encode(this.#secret),
      { name: "HMAC", hash: "SHA-256" },
      false,
      ["sign"],
    );
    return this.#keyPromise;
  }
}
