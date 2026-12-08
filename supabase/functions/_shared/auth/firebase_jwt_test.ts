import {
  extractBearerToken,
  type JwkKey,
  resetFirebaseJwksCache,
  verifyFirebaseJwt,
} from "./firebase_jwt.ts";

function encodeBase64Url(bytes: Uint8Array): string {
  let binary = "";
  for (const byte of bytes) {
    binary += String.fromCharCode(byte);
  }
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(
    /=+$/g,
    "",
  );
}

function encodeJson(value: unknown): string {
  return encodeBase64Url(new TextEncoder().encode(JSON.stringify(value)));
}

async function createTestKeyPair(): Promise<{
  privateKey: CryptoKey;
  publicJwk: JwkKey;
}> {
  const pair = await crypto.subtle.generateKey(
    {
      name: "RSASSA-PKCS1-v1_5",
      modulusLength: 2048,
      publicExponent: new Uint8Array([1, 0, 1]),
      hash: "SHA-256",
    },
    true,
    ["sign", "verify"],
  );
  const exported = await crypto.subtle.exportKey("jwk", pair.publicKey);
  return {
    privateKey: pair.privateKey,
    publicJwk: { ...exported, kid: "test-key-1" },
  };
}

async function signTestJwt(
  privateKey: CryptoKey,
  header: Record<string, unknown>,
  payload: Record<string, unknown>,
): Promise<string> {
  const signingInput = `${encodeJson(header)}.${encodeJson(payload)}`;
  const signature = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    privateKey,
    new TextEncoder().encode(signingInput),
  );
  return `${signingInput}.${encodeBase64Url(new Uint8Array(signature))}`;
}

function assertEqual<T>(actual: T, expected: T, label: string): void {
  if (actual !== expected) {
    throw new Error(
      `${label}: expected ${String(expected)}, got ${String(actual)}`,
    );
  }
}

Deno.test("extractBearerToken parses Bearer header case-insensitively", () => {
  const req = new Request("http://localhost/health", {
    headers: { Authorization: "bearer token-123" },
  });
  assertEqual(extractBearerToken(req), "token-123", "token");
  assertEqual(
    extractBearerToken(new Request("http://localhost/health")),
    null,
    "missing header",
  );
});

Deno.test("verifyFirebaseJwt accepts valid anonymous Firebase token", async () => {
  resetFirebaseJwksCache();
  const { privateKey, publicJwk } = await createTestKeyPair();
  const now = 1_765_000_000;
  const jwt = await signTestJwt(
    privateKey,
    { alg: "RS256", kid: "test-key-1", typ: "JWT" },
    {
      iss: "https://securetoken.google.com/street-bridge-dk",
      aud: "street-bridge-dk",
      sub: "firebaseAnonUid1234567890",
      iat: now - 10,
      auth_time: now - 10,
      exp: now + 3600,
      firebase: { sign_in_provider: "anonymous" },
    },
  );

  const result = await verifyFirebaseJwt(jwt, {
    projectId: "street-bridge-dk",
    nowSeconds: now,
    fetchJwks: () => Promise.resolve({ keys: [publicJwk] }),
  });

  assertEqual(result.ok, true, "result.ok");
  if (result.ok) {
    assertEqual(result.user.uid, "firebaseAnonUid1234567890", "uid");
    assertEqual(result.user.isAnonymous, true, "isAnonymous");
    assertEqual(result.user.signInProvider, "anonymous", "signInProvider");
  }
});

Deno.test("verifyFirebaseJwt rejects expired and wrong-audience tokens", async () => {
  const { privateKey, publicJwk } = await createTestKeyPair();
  const now = 1_765_000_000;

  const expiredJwt = await signTestJwt(
    privateKey,
    { alg: "RS256", kid: "test-key-1" },
    {
      iss: "https://securetoken.google.com/street-bridge-dk",
      aud: "street-bridge-dk",
      sub: "uid-1",
      iat: now - 7200,
      exp: now - 1,
    },
  );
  const expiredResult = await verifyFirebaseJwt(expiredJwt, {
    projectId: "street-bridge-dk",
    nowSeconds: now,
    fetchJwks: () => Promise.resolve({ keys: [publicJwk] }),
  });
  assertEqual(expiredResult.ok, false, "expired rejected");

  const wrongAudJwt = await signTestJwt(
    privateKey,
    { alg: "RS256", kid: "test-key-1" },
    {
      iss: "https://securetoken.google.com/street-bridge-dk",
      aud: "other-project",
      sub: "uid-1",
      iat: now - 10,
      exp: now + 3600,
    },
  );
  const wrongAudResult = await verifyFirebaseJwt(wrongAudJwt, {
    projectId: "street-bridge-dk",
    nowSeconds: now,
    fetchJwks: () => Promise.resolve({ keys: [publicJwk] }),
  });
  assertEqual(wrongAudResult.ok, false, "wrong audience rejected");
});

Deno.test("verifyFirebaseJwt rejects tampered payload signature", async () => {
  const { privateKey, publicJwk } = await createTestKeyPair();
  const now = 1_765_000_000;
  const validJwt = await signTestJwt(
    privateKey,
    { alg: "RS256", kid: "test-key-1" },
    {
      iss: "https://securetoken.google.com/street-bridge-dk",
      aud: "street-bridge-dk",
      sub: "uid-1",
      iat: now - 10,
      exp: now + 3600,
    },
  );
  const [header, , signature] = validJwt.split(".");
  const tamperedPayload = encodeJson({
    iss: "https://securetoken.google.com/street-bridge-dk",
    aud: "street-bridge-dk",
    sub: "uid-hijacked",
    iat: now - 10,
    exp: now + 3600,
  });

  const result = await verifyFirebaseJwt(
    `${header}.${tamperedPayload}.${signature}`,
    {
      projectId: "street-bridge-dk",
      nowSeconds: now,
      fetchJwks: () => Promise.resolve({ keys: [publicJwk] }),
    },
  );
  assertEqual(result.ok, false, "tampered signature rejected");
});
