import { assertEquals } from "@std/assert";
import { HttpRealtimeBroadcaster } from "./broadcaster.ts";

interface CapturedRequest {
  readonly url: string;
  readonly init: RequestInit | undefined;
}

function createCapturingFetch(
  status = 202,
): { fetchFn: typeof fetch; requests: CapturedRequest[] } {
  const requests: CapturedRequest[] = [];
  const fetchFn: typeof fetch = (input, init) => {
    requests.push({ url: String(input), init });
    return Promise.resolve(new Response(null, { status }));
  };
  return { fetchFn, requests };
}

Deno.test("HttpRealtimeBroadcaster sends every message as a private channel broadcast", async () => {
  const { fetchFn, requests } = createCapturingFetch();
  const broadcaster = new HttpRealtimeBroadcaster({
    supabaseUrl: "http://127.0.0.1:54321/",
    serviceKey: "service-key",
    fetchFn,
    now: () => "2026-12-12T10:00:00.000Z",
  });

  await broadcaster.publishBatch([
    {
      topic: "table:11111111-1111-4111-8111-111111111111",
      event: "turn_resolved",
      payload: { state_version: 2 },
    },
    {
      topic: "hand:22222222-2222-4222-8222-222222222222:secret",
      event: "player_state_synced",
      payload: { sent_at: "2026-12-12T09:59:59.000Z" },
    },
  ]);

  assertEquals(requests.length, 1);
  assertEquals(
    requests[0]?.url,
    "http://127.0.0.1:54321/realtime/v1/api/broadcast",
  );
  const headers = new Headers(requests[0]?.init?.headers);
  assertEquals(headers.get("Authorization"), "Bearer service-key");

  const body = JSON.parse(String(requests[0]?.init?.body));
  assertEquals(body, {
    messages: [
      {
        topic: "table:11111111-1111-4111-8111-111111111111",
        event: "turn_resolved",
        private: true,
        payload: { state_version: 2, sent_at: "2026-12-12T10:00:00.000Z" },
      },
      {
        topic: "hand:22222222-2222-4222-8222-222222222222:secret",
        event: "player_state_synced",
        private: true,
        payload: { sent_at: "2026-12-12T09:59:59.000Z" },
      },
    ],
  });
});

Deno.test("HttpRealtimeBroadcaster skips empty batches and never throws on HTTP failure", async () => {
  const { fetchFn, requests } = createCapturingFetch(500);
  const broadcaster = new HttpRealtimeBroadcaster({
    supabaseUrl: "http://127.0.0.1:54321",
    serviceKey: "service-key",
    fetchFn,
  });

  await broadcaster.publishBatch([]);
  assertEquals(requests.length, 0);

  const originalError = console.error;
  console.error = () => {};
  try {
    await broadcaster.publishBatch([
      { topic: "user:uid", event: "invite_received", payload: {} },
    ]);
  } finally {
    console.error = originalError;
  }
  assertEquals(requests.length, 1);
});
