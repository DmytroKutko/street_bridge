/** Single Broadcast event envelope dispatched via Supabase Realtime REST API. */
export interface RealtimeBroadcastMessage {
  readonly topic: string;
  readonly event: string;
  readonly payload: Readonly<Record<string, unknown>>;
}

/**
 * Pure abstraction for pushing server-authoritative Realtime Broadcast events.
 * Allows unit tests to assert emitted messages without network I/O.
 */
export interface RealtimeBroadcaster {
  publishBatch(messages: readonly RealtimeBroadcastMessage[]): Promise<void>;
}

/** No-op broadcaster for tests or environments without Realtime configured. */
export class NoopRealtimeBroadcaster implements RealtimeBroadcaster {
  publishBatch(_messages: readonly RealtimeBroadcastMessage[]): Promise<void> {
    return Promise.resolve();
  }
}

export interface HttpRealtimeBroadcasterOptions {
  readonly supabaseUrl: string;
  readonly serviceKey: string;
  readonly fetchFn?: typeof fetch;
  readonly now?: () => string;
}

/**
 * Thin HTTP client for `POST ${SUPABASE_URL}/realtime/v1/api/broadcast`.
 * Avoids WebSocket handshake latency inside short-lived serverless Edge Functions.
 *
 * Every message is sent as `private: true`, so it is delivered only to clients
 * that joined the private channel after passing the `realtime.messages` RLS
 * policies (table seat, own `user:<uid>`, own hand secret). The service role
 * bypasses those policies on send; clients can never publish Broadcast events.
 */
export class HttpRealtimeBroadcaster implements RealtimeBroadcaster {
  readonly #endpoint: string;
  readonly #serviceKey: string;
  readonly #fetchFn: typeof fetch;
  readonly #now: () => string;

  constructor(options: HttpRealtimeBroadcasterOptions) {
    const base = options.supabaseUrl.replace(/\/+$/, "");
    this.#endpoint = `${base}/realtime/v1/api/broadcast`;
    this.#serviceKey = options.serviceKey;
    this.#fetchFn = options.fetchFn ?? fetch;
    this.#now = options.now ?? (() => new Date().toISOString());
  }

  async publishBatch(
    messages: readonly RealtimeBroadcastMessage[],
  ): Promise<void> {
    if (messages.length === 0) {
      return;
    }

    const sentAt = this.#now();
    const wireMessages = messages.map((msg) => ({
      topic: msg.topic,
      event: msg.event,
      private: true,
      payload: {
        ...msg.payload,
        sent_at: typeof msg.payload.sent_at === "string"
          ? msg.payload.sent_at
          : sentAt,
      },
    }));

    try {
      const response = await this.#fetchFn(this.#endpoint, {
        method: "POST",
        headers: {
          apikey: this.#serviceKey,
          Authorization: `Bearer ${this.#serviceKey}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({ messages: wireMessages }),
      });

      if (!response.ok) {
        const text = await response.text().catch(() => "");
        // Log without failing an already-committed DB mutation; clients can resync via GET state.
        console.error(
          `[RealtimeBroadcaster] HTTP ${response.status} publishing ${wireMessages.length} message(s): ${text}`,
        );
      }
    } catch (error) {
      console.error(
        `[RealtimeBroadcaster] Failed to publish ${wireMessages.length} message(s):`,
        error,
      );
    }
  }
}
