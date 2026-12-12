import { assert, assertEquals } from "@std/assert";
import { HmacRealtimeTokenSigner } from "./realtime_token.ts";

const SECRET = "local-test-secret-with-at-least-32-characters";

function decodeSegment(segment: string): Uint8Array<ArrayBuffer> {
  const base64 = segment.replace(/-/g, "+").replace(/_/g, "/");
  const padded = base64 + "=".repeat((4 - (base64.length % 4)) % 4);
  return Uint8Array.from(atob(padded), (char) => char.charCodeAt(0));
}

Deno.test("HmacRealtimeTokenSigner issues a verifiable HS256 token with authenticated role", async () => {
  const signer = new HmacRealtimeTokenSigner({
    secret: SECRET,
    ttlSeconds: 3600,
    now: () => new Date("2026-12-12T10:00:00.000Z"),
  });

  const issued = await signer.sign("firebase_uid_123");
  assertEquals(issued.expiresAt, "2026-12-12T11:00:00.000Z");

  const [header, payload, signature] = issued.token.split(".");
  assert(header && payload && signature);
  assertEquals(
    JSON.parse(new TextDecoder().decode(decodeSegment(header))),
    { alg: "HS256", typ: "JWT" },
  );
  assertEquals(JSON.parse(new TextDecoder().decode(decodeSegment(payload))), {
    sub: "firebase_uid_123",
    role: "authenticated",
    aud: "authenticated",
    iss: "street-bridge-realtime",
    iat: 1_797_069_600,
    exp: 1_797_073_200,
  });

  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(SECRET),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["verify"],
  );
  const valid = await crypto.subtle.verify(
    "HMAC",
    key,
    decodeSegment(signature),
    new TextEncoder().encode(`${header}.${payload}`),
  );
  assert(valid);
});
