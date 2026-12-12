import { assert, assertEquals, assertExists } from "@std/assert";
import type { FirebaseTokenVerifier } from "../_shared/auth/guard.ts";
import {
  type BackendError,
  ok,
  type Result,
} from "../_shared/errors/result.ts";
import { normalizeFunctionRequest } from "../_shared/http/hono_app.ts";
import type {
  GuestProfile,
  MatchHistoryEntry,
  PlayerSearchItem,
} from "./domain/entities/profile.ts";
import type {
  InsertGuestProfileInput,
  InsertGuestProfileOutcome,
  ProfileRepository,
} from "./domain/repositories/profile_repository.ts";
import {
  EnsureGuestProfileUseCase,
  MAX_GUEST_CODE_ATTEMPTS,
} from "./domain/usecases/ensure_guest_profile_use_case.ts";
import { SearchPlayersUseCase } from "./domain/usecases/search_players_use_case.ts";
import { HmacRealtimeTokenSigner } from "../_shared/auth/realtime_token.ts";
import { createProfilesApp } from "./app.ts";

interface StoredProfile extends GuestProfile {
  readonly inTable: boolean;
  readonly updatedAtMs: number;
}

interface StoredHistoryRow extends MatchHistoryEntry {
  readonly participantUserIds: readonly string[];
}

class InMemoryProfileRepository implements ProfileRepository {
  private readonly byUserId = new Map<string, StoredProfile>();
  private readonly usedCodes = new Set<string>();
  private readonly historyRows: StoredHistoryRow[] = [];
  public insertAttempts = 0;

  seed(profile: StoredProfile): void {
    this.byUserId.set(profile.userId, profile);
    this.usedCodes.add(profile.guestCode);
  }

  seedHistory(row: StoredHistoryRow): void {
    this.historyRows.push(row);
  }

  findByUserId(
    userId: string,
  ): Promise<Result<GuestProfile | null, BackendError>> {
    const found = this.byUserId.get(userId) ?? null;
    if (!found) {
      return Promise.resolve(ok(null));
    }
    return Promise.resolve(
      ok({
        userId: found.userId,
        guestCode: found.guestCode,
        displayName: found.displayName,
        createdAt: found.createdAt,
      }),
    );
  }

  insertGuestProfile(
    input: InsertGuestProfileInput,
  ): Promise<Result<InsertGuestProfileOutcome, BackendError>> {
    this.insertAttempts += 1;

    if (this.usedCodes.has(input.guestCode)) {
      return Promise.resolve(ok({ duplicateCode: true }));
    }

    const created: StoredProfile = {
      userId: input.userId,
      guestCode: input.guestCode,
      displayName: input.displayName,
      createdAt: "2026-12-08T18:00:00.000Z",
      inTable: false,
      updatedAtMs: Date.now(),
    };
    this.byUserId.set(input.userId, created);
    this.usedCodes.add(input.guestCode);

    return Promise.resolve(
      ok({
        duplicateCode: false,
        profile: {
          userId: created.userId,
          guestCode: created.guestCode,
          displayName: created.displayName,
          createdAt: created.createdAt,
        },
      }),
    );
  }

  searchByDigits(
    callerUserId: string,
    digits: string,
    limit: number,
  ): Promise<Result<readonly PlayerSearchItem[], BackendError>> {
    const matches = [...this.byUserId.values()]
      .filter((profile) => profile.userId !== callerUserId)
      .filter((profile) =>
        digits.length === 0 ? true : profile.guestCode.includes(digits)
      )
      .sort((a, b) => b.updatedAtMs - a.updatedAtMs)
      .slice(0, limit)
      .map((profile): PlayerSearchItem => ({
        userId: profile.userId,
        guestCode: profile.guestCode,
        displayName: profile.displayName,
        inTable: profile.inTable,
      }));

    return Promise.resolve(ok(matches));
  }

  listMatchHistory(
    callerUserId: string,
    limit: number,
  ): Promise<Result<readonly MatchHistoryEntry[], BackendError>> {
    const entries = this.historyRows
      .filter((row) => row.participantUserIds.includes(callerUserId))
      .sort((a, b) => Date.parse(b.finishedAt) - Date.parse(a.finishedAt))
      .slice(0, limit)
      .map((row): MatchHistoryEntry => ({
        id: row.id,
        tableId: row.tableId,
        matchId: row.matchId,
        summary: row.summary,
        finishedAt: row.finishedAt,
      }));
    return Promise.resolve(ok(entries));
  }
}

const testTokenVerifier: FirebaseTokenVerifier = (token) => {
  if (token === "valid-firebase-token") {
    return Promise.resolve({
      ok: true,
      user: {
        uid: "uid-caller",
        isAnonymous: true,
        signInProvider: "anonymous",
        role: "authenticated",
      },
    });
  }
  return Promise.resolve({
    ok: false,
    reason: "Invalid or expired Firebase token.",
  });
};

Deno.test(
  "EnsureGuestProfileUseCase returns existing profile with created: false",
  async () => {
    const repo = new InMemoryProfileRepository();
    repo.seed({
      userId: "uid-1",
      guestCode: "4821",
      displayName: "Guest_4821",
      createdAt: "2026-12-08T17:00:00.000Z",
      inTable: false,
      updatedAtMs: 1_000,
    });

    const useCase = new EnsureGuestProfileUseCase(repo, () => "9999");
    const result = await useCase.execute("uid-1");

    assert(result.ok);
    assertEquals(result.value.created, false);
    assertEquals(result.value.profile, {
      userId: "uid-1",
      guestCode: "4821",
      displayName: "Guest_4821",
      createdAt: "2026-12-08T17:00:00.000Z",
    });
    assertEquals(repo.insertAttempts, 0);
  },
);

Deno.test(
  "EnsureGuestProfileUseCase creates a new Guest_XXXX profile with created: true",
  async () => {
    const repo = new InMemoryProfileRepository();
    const useCase = new EnsureGuestProfileUseCase(repo, () => "0427");

    const result = await useCase.execute("uid-new");

    assert(result.ok);
    assertEquals(result.value.created, true);
    assertEquals(result.value.profile.guestCode, "0427");
    assertEquals(result.value.profile.displayName, "Guest_0427");
    assertEquals(repo.insertAttempts, 1);
  },
);

Deno.test(
  "EnsureGuestProfileUseCase retries on duplicate guest_code until succeeding",
  async () => {
    const repo = new InMemoryProfileRepository();
    repo.seed({
      userId: "uid-a",
      guestCode: "1111",
      displayName: "Guest_1111",
      createdAt: "2026-12-08T17:00:00.000Z",
      inTable: false,
      updatedAtMs: 1_000,
    });
    repo.seed({
      userId: "uid-b",
      guestCode: "2222",
      displayName: "Guest_2222",
      createdAt: "2026-12-08T17:00:00.000Z",
      inTable: false,
      updatedAtMs: 2_000,
    });

    const sequence = ["1111", "2222", "3333"];
    let index = 0;
    const useCase = new EnsureGuestProfileUseCase(
      repo,
      () => sequence[index++] ?? "9999",
    );

    const result = await useCase.execute("uid-c");

    assert(result.ok);
    assertEquals(result.value.created, true);
    assertEquals(result.value.profile.guestCode, "3333");
    assertEquals(result.value.profile.displayName, "Guest_3333");
    assertEquals(repo.insertAttempts, 3);
  },
);

Deno.test(
  "EnsureGuestProfileUseCase returns PROFILE_CODE_EXHAUSTED after 15 collisions",
  async () => {
    const repo = new InMemoryProfileRepository();
    repo.seed({
      userId: "uid-existing",
      guestCode: "7777",
      displayName: "Guest_7777",
      createdAt: "2026-12-08T17:00:00.000Z",
      inTable: false,
      updatedAtMs: 1_000,
    });

    const useCase = new EnsureGuestProfileUseCase(repo, () => "7777");
    const result = await useCase.execute("uid-unlucky");

    assert(!result.ok);
    assertEquals(result.error.code, "PROFILE_CODE_EXHAUSTED");
    assertEquals(repo.insertAttempts, MAX_GUEST_CODE_ATTEMPTS);
  },
);

Deno.test(
  "SearchPlayersUseCase excludes caller, matches from 1st digit, and preserves inTable",
  async () => {
    const repo = new InMemoryProfileRepository();
    repo.seed({
      userId: "uid-caller",
      guestCode: "4821",
      displayName: "Guest_4821",
      createdAt: "2026-12-08T17:00:00.000Z",
      inTable: false,
      updatedAtMs: 5_000,
    });
    repo.seed({
      userId: "uid-online",
      guestCode: "9402",
      displayName: "Guest_9402",
      createdAt: "2026-12-08T17:00:00.000Z",
      inTable: false,
      updatedAtMs: 4_000,
    });
    repo.seed({
      userId: "uid-busy",
      guestCode: "1234",
      displayName: "Guest_1234",
      createdAt: "2026-12-08T17:00:00.000Z",
      inTable: true,
      updatedAtMs: 3_000,
    });
    repo.seed({
      userId: "uid-other",
      guestCode: "9999",
      displayName: "Guest_9999",
      createdAt: "2026-12-08T17:00:00.000Z",
      inTable: false,
      updatedAtMs: 2_000,
    });

    const useCase = new SearchPlayersUseCase(repo);
    const result = await useCase.execute({
      callerUserId: "uid-caller",
      digits: "4",
      limit: 10,
    });

    assert(result.ok);
    assertEquals(result.value, [
      {
        userId: "uid-online",
        guestCode: "9402",
        displayName: "Guest_9402",
        inTable: false,
      },
      {
        userId: "uid-busy",
        guestCode: "1234",
        displayName: "Guest_1234",
        inTable: true,
      },
    ]);
  },
);

Deno.test(
  "Profiles transport: OPTIONS preflight allows DELETE method",
  async () => {
    const repo = new InMemoryProfileRepository();
    const app = createProfilesApp({
      repository: repo,
      authOptions: { verifyToken: testTokenVerifier },
    });

    const res = await app.fetch(
      normalizeFunctionRequest(
        new Request("http://localhost/profiles/ensure", { method: "OPTIONS" }),
        "profiles",
      ),
    );

    assertEquals(res.status, 200);
    const allowMethods = res.headers.get("Access-Control-Allow-Methods") ?? "";
    assert(allowMethods.includes("DELETE"));
    assert(allowMethods.includes("POST"));
    assert(allowMethods.includes("GET"));
  },
);

Deno.test(
  "Profiles transport: missing or invalid JWT returns 401 UNAUTHORIZED",
  async () => {
    const repo = new InMemoryProfileRepository();
    const app = createProfilesApp({
      repository: repo,
      authOptions: { verifyToken: testTokenVerifier },
    });

    const missingRes = await app.fetch(
      normalizeFunctionRequest(
        new Request("http://localhost/profiles/ensure", { method: "POST" }),
        "profiles",
      ),
    );
    assertEquals(missingRes.status, 401);
    const missingBody = await missingRes.json();
    assertEquals(missingBody.ok, false);
    assertEquals(missingBody.error.code, "UNAUTHORIZED");
    assertExists(missingBody.server_time);

    const invalidRes = await app.fetch(
      normalizeFunctionRequest(
        new Request("http://localhost/profiles/search?digits=4", {
          method: "GET",
          headers: { Authorization: "Bearer expired-token" },
        }),
        "profiles",
      ),
    );
    assertEquals(invalidRes.status, 401);
    const invalidBody = await invalidRes.json();
    assertEquals(invalidBody.ok, false);
    assertEquals(invalidBody.error.code, "UNAUTHORIZED");
  },
);

Deno.test(
  "Profiles transport: GET /profiles/search rejects invalid digits or limit with 400",
  async () => {
    const repo = new InMemoryProfileRepository();
    const app = createProfilesApp({
      repository: repo,
      authOptions: { verifyToken: testTokenVerifier },
    });
    const headers = { Authorization: "Bearer valid-firebase-token" };

    const invalidUrls = [
      "http://localhost/profiles/search?digits=12a",
      "http://localhost/profiles/search?digits=12345",
      "http://localhost/profiles/search?limit=0",
      "http://localhost/profiles/search?limit=51",
      "http://localhost/profiles/search?limit=abc",
    ];

    for (const url of invalidUrls) {
      const res = await app.fetch(
        normalizeFunctionRequest(
          new Request(url, { method: "GET", headers }),
          "profiles",
        ),
      );
      assertEquals(res.status, 400, `Expected 400 for ${url}`);
      const body = await res.json();
      assertEquals(body.ok, false);
      assertEquals(body.error.code, "VALIDATION_ERROR");
      assertExists(body.server_time);
    }
  },
);

Deno.test(
  "Profiles transport: POST /profiles/ensure returns 201 on create and 200 on replay",
  async () => {
    const repo = new InMemoryProfileRepository();
    const app = createProfilesApp({
      repository: repo,
      authOptions: { verifyToken: testTokenVerifier },
      generateGuestCode: () => "4821",
    });
    const headers = {
      Authorization: "Bearer valid-firebase-token",
      "Content-Type": "application/json",
    };

    const createRes = await app.fetch(
      normalizeFunctionRequest(
        new Request("http://localhost/profiles/ensure", {
          method: "POST",
          headers,
          body: "{}",
        }),
        "profiles",
      ),
    );
    assertEquals(createRes.status, 201);
    const createBody = await createRes.json();
    assertEquals(createBody.ok, true);
    assertExists(createBody.server_time);
    assertEquals(createBody.data, {
      user_id: "uid-caller",
      guest_code: "4821",
      display_name: "Guest_4821",
      created_at: "2026-12-08T18:00:00.000Z",
    });

    const replayRes = await app.fetch(
      normalizeFunctionRequest(
        new Request("http://localhost/profiles/ensure", {
          method: "POST",
          headers,
          body: "{}",
        }),
        "profiles",
      ),
    );
    assertEquals(replayRes.status, 200);
    const replayBody = await replayRes.json();
    assertEquals(replayBody.ok, true);
    assertExists(replayBody.server_time);
    assertEquals(replayBody.data, createBody.data);
  },
);

Deno.test(
  "Profiles transport: GET /profiles/search?digits=4&limit=10 returns snake_case items envelope",
  async () => {
    const repo = new InMemoryProfileRepository();
    repo.seed({
      userId: "uid-caller",
      guestCode: "4821",
      displayName: "Guest_4821",
      createdAt: "2026-12-08T17:00:00.000Z",
      inTable: false,
      updatedAtMs: 5_000,
    });
    repo.seed({
      userId: "uid-peer-1",
      guestCode: "0049",
      displayName: "Guest_0049",
      createdAt: "2026-12-08T17:00:00.000Z",
      inTable: true,
      updatedAtMs: 4_000,
    });
    repo.seed({
      userId: "uid-peer-2",
      guestCode: "7777",
      displayName: "Guest_7777",
      createdAt: "2026-12-08T17:00:00.000Z",
      inTable: false,
      updatedAtMs: 3_000,
    });

    const app = createProfilesApp({
      repository: repo,
      authOptions: { verifyToken: testTokenVerifier },
    });

    const res = await app.fetch(
      normalizeFunctionRequest(
        new Request("http://localhost/profiles/search?digits=4&limit=10", {
          method: "GET",
          headers: { Authorization: "Bearer valid-firebase-token" },
        }),
        "profiles",
      ),
    );

    assertEquals(res.status, 200);
    const body = await res.json();
    assertEquals(body.ok, true);
    assertExists(body.server_time);
    assertEquals(body.data, {
      items: [
        {
          user_id: "uid-peer-1",
          guest_code: "0049",
          display_name: "Guest_0049",
          in_table: true,
        },
      ],
    });
  },
);

Deno.test(
  "Profiles transport: GET /profiles/history returns empty list when user has no matches",
  async () => {
    const repo = new InMemoryProfileRepository();
    const app = createProfilesApp({
      repository: repo,
      authOptions: { verifyToken: testTokenVerifier },
    });

    const res = await app.fetch(
      normalizeFunctionRequest(
        new Request("http://localhost/profiles/history", {
          method: "GET",
          headers: { Authorization: "Bearer valid-firebase-token" },
        }),
        "profiles",
      ),
    );

    assertEquals(res.status, 200);
    const body = await res.json();
    assertEquals(body.ok, true);
    assertExists(body.server_time);
    assertEquals(body.data, { items: [] });
  },
);

Deno.test(
  "Profiles transport: GET /profiles/history returns only caller matches ordered newest first",
  async () => {
    const repo = new InMemoryProfileRepository();
    repo.seedHistory({
      id: "hist-old",
      tableId: "table-1",
      matchId: "match-1",
      participantUserIds: ["uid-caller", "uid-peer"],
      summary: {
        match_number: 1,
        end_reason: "score_over_limit",
        players: [
          {
            seat_index: 0,
            user_id: "uid-caller",
            display_name: "Guest_4821",
            final_match_score: 45,
            table_losses_after: 0,
            is_winner: true,
            is_loser: false,
          },
        ],
      },
      finishedAt: "2026-12-08T18:00:00.000Z",
    });
    repo.seedHistory({
      id: "hist-other",
      tableId: "table-2",
      matchId: "match-2",
      participantUserIds: ["uid-peer", "uid-stranger"],
      summary: { match_number: 1, end_reason: "score_over_limit", players: [] },
      finishedAt: "2026-12-08T20:00:00.000Z",
    });
    repo.seedHistory({
      id: "hist-new",
      tableId: "table-1",
      matchId: "match-3",
      participantUserIds: ["uid-caller", "uid-peer"],
      summary: {
        match_number: 2,
        end_reason: "instant_negative_win",
        players: [
          {
            seat_index: 0,
            user_id: "uid-caller",
            display_name: "Guest_4821",
            final_match_score: -130,
            table_losses_after: 0,
            is_winner: true,
            is_loser: false,
          },
        ],
      },
      finishedAt: "2026-12-08T19:30:00.000Z",
    });

    const app = createProfilesApp({
      repository: repo,
      authOptions: { verifyToken: testTokenVerifier },
    });

    const res = await app.fetch(
      normalizeFunctionRequest(
        new Request("http://localhost/profiles/history?limit=10", {
          method: "GET",
          headers: { Authorization: "Bearer valid-firebase-token" },
        }),
        "profiles",
      ),
    );

    assertEquals(res.status, 200);
    const body = await res.json();
    assertEquals(body.ok, true);
    assertEquals(body.data.items.length, 2);
    assertEquals(body.data.items[0].id, "hist-new");
    assertEquals(body.data.items[1].id, "hist-old");
  },
);

Deno.test(
  "Profiles transport: GET /profiles/history validates limit and enforces auth",
  async () => {
    const repo = new InMemoryProfileRepository();
    const app = createProfilesApp({
      repository: repo,
      authOptions: { verifyToken: testTokenVerifier },
    });

    const unauthRes = await app.fetch(
      normalizeFunctionRequest(
        new Request("http://localhost/profiles/history", { method: "GET" }),
        "profiles",
      ),
    );
    assertEquals(unauthRes.status, 401);

    for (const badLimit of ["0", "101", "abc"]) {
      const res = await app.fetch(
        normalizeFunctionRequest(
          new Request(`http://localhost/profiles/history?limit=${badLimit}`, {
            method: "GET",
            headers: { Authorization: "Bearer valid-firebase-token" },
          }),
          "profiles",
        ),
      );
      assertEquals(res.status, 400);
      const body = await res.json();
      assertEquals(body.error.code, "VALIDATION_ERROR");
    }
  },
);

Deno.test(
  "Profiles transport: POST /profiles/realtime-token signs a token for the verified caller and fails closed without a secret",
  async () => {
    const repo = new InMemoryProfileRepository();
    const signer = new HmacRealtimeTokenSigner({
      secret: "local-test-secret-with-at-least-32-characters",
      now: () => new Date("2026-12-12T10:00:00.000Z"),
    });
    const app = createProfilesApp({
      repository: repo,
      authOptions: { verifyToken: testTokenVerifier },
      realtimeTokenSigner: signer,
    });
    const request = (target: typeof app, auth?: string) =>
      target.fetch(
        normalizeFunctionRequest(
          new Request("http://localhost/profiles/realtime-token", {
            method: "POST",
            headers: auth ? { Authorization: auth } : {},
          }),
          "profiles",
        ),
      );

    const unauthRes = await request(app);
    assertEquals(unauthRes.status, 401);

    const res = await request(app, "Bearer valid-firebase-token");
    assertEquals(res.status, 200);
    const body = await res.json();
    assertEquals(body.ok, true);
    assertEquals(body.data.expires_at, "2026-12-12T11:00:00.000Z");
    const payload = JSON.parse(
      atob(
        body.data.token.split(".")[1].replace(/-/g, "+").replace(/_/g, "/"),
      ),
    );
    assertEquals(payload.sub, "uid-caller");
    assertEquals(payload.role, "authenticated");

    const unconfigured = createProfilesApp({
      repository: repo,
      authOptions: { verifyToken: testTokenVerifier },
    });
    const failRes = await request(unconfigured, "Bearer valid-firebase-token");
    assertEquals(failRes.status, 500);
    const failBody = await failRes.json();
    assertEquals(failBody.error.code, "INTERNAL_ERROR");
  },
);
