import { assert, assertEquals, assertFalse } from "@std/assert";
import type { FirebaseTokenVerifier } from "../_shared/auth/guard.ts";
import { normalizeFunctionRequest } from "../_shared/http/hono_app.ts";
import { createProfilesApp } from "./app.ts";
import { normalizeNickname } from "./domain/entities/nickname.ts";
import { CheckNicknameAvailabilityUseCase } from "./domain/usecases/check_nickname_availability_use_case.ts";
import {
  EnsureGuestProfileUseCase,
  MAX_GUEST_CODE_ATTEMPTS,
} from "./domain/usecases/ensure_guest_profile_use_case.ts";
import { GetHistoryCountUseCase } from "./domain/usecases/get_history_count_use_case.ts";
import { MergeGuestHistoryUseCase } from "./domain/usecases/merge_guest_history_use_case.ts";
import { RegisterProfileUseCase } from "./domain/usecases/register_profile_use_case.ts";
import { InMemoryProfileRepository } from "./testing/in_memory_profile_repository.ts";

const T0 = "2026-12-08T17:00:00.000Z";

/** Token → verified Firebase user. Anything else is rejected. */
const USERS: Record<string, { uid: string; isAnonymous: boolean }> = {
  "anon-token": { uid: "uid-anon", isAnonymous: true },
  "account-token": { uid: "uid-account", isAnonymous: false },
  "guest-token": { uid: "uid-guest", isAnonymous: true },
  "other-account-token": { uid: "uid-other", isAnonymous: false },
  "self-guest-token": { uid: "uid-account", isAnonymous: true },
};

const verifier: FirebaseTokenVerifier = (token) => {
  const user = USERS[token];
  return Promise.resolve(
    user
      ? {
        ok: true,
        user: {
          ...user,
          signInProvider: user.isAnonymous ? "anonymous" : "google.com",
          role: null,
        },
      }
      : { ok: false, reason: "Invalid or expired Firebase token." },
  );
};

function seedGuest(
  repo: InMemoryProfileRepository,
  userId: string,
  code: string,
  mergedIntoUserId: string | null = null,
): void {
  repo.seed({
    userId,
    guestCode: code,
    displayName: `Guest_${code}`,
    createdAt: T0,
    inTable: false,
    updatedAtMs: 1_000,
    mergedIntoUserId,
  });
}

function seedRegistered(
  repo: InMemoryProfileRepository,
  userId: string,
  code: string,
  displayName: string,
): void {
  repo.seed({
    userId,
    guestCode: code,
    displayName,
    createdAt: T0,
    inTable: false,
    updatedAtMs: 2_000,
    accountType: "registered",
  });
}

function seedGuestHistory(repo: InMemoryProfileRepository): void {
  const row = (id: string, participants: string[]) =>
    repo.seedHistory({
      id,
      tableId: "table-1",
      matchId: null,
      summary: { players: [] },
      finishedAt: T0,
      participantUserIds: participants,
    });
  row("h-1", ["uid-guest", "uid-peer"]);
  row("h-2", ["uid-peer", "uid-guest", "uid-x"]);
  row("h-shared", ["uid-guest", "uid-account"]);
}

// --- nickname helper --------------------------------------------------------

Deno.test("normalizeNickname trims and enforces format and reserved prefixes", () => {
  assertEquals(normalizeNickname("  Dmytro_01 "), {
    valid: true,
    displayName: "Dmytro_01",
  });
  for (const ok of ["abc", "A".repeat(16), "guestA", "Botany", "_guest_"]) {
    assert(normalizeNickname(ok).valid, ok);
  }
  for (
    const bad of [
      "ab",
      "A".repeat(17),
      "bad name",
      "naïve",
      "Guest_1",
      "gUeSt_x",
      "BOT_abc",
      "",
    ]
  ) {
    assertFalse(normalizeNickname(bad).valid, bad);
  }
});

// --- ensure -----------------------------------------------------------------

Deno.test("EnsureGuestProfileUseCase never auto-creates a guest for a registered UID", async () => {
  const repo = new InMemoryProfileRepository();
  const useCase = new EnsureGuestProfileUseCase(repo, () => "1234");

  const missing = await useCase.execute({
    userId: "uid-account",
    isAnonymous: false,
  });
  assert(!missing.ok);
  assertEquals(missing.error.code, "REGISTRATION_REQUIRED");
  assertEquals(repo.insertAttempts, 0);

  // A linked guest UID keeps its guest row until /register promotes it.
  seedGuest(repo, "uid-account", "0001");
  const linked = await useCase.execute({
    userId: "uid-account",
    isAnonymous: false,
  });
  assert(linked.ok);
  assertEquals(linked.value.created, false);
  assertEquals(linked.value.profile.accountType, "guest");
});

// --- register ---------------------------------------------------------------

Deno.test("RegisterProfileUseCase rejects anonymous callers and invalid nicknames", async () => {
  const repo = new InMemoryProfileRepository();
  const useCase = new RegisterProfileUseCase(repo, () => "1234");

  const anon = await useCase.execute({
    userId: "uid-anon",
    isAnonymous: true,
    displayName: "Dmytro",
  });
  assert(!anon.ok);
  assertEquals(anon.error.code, "ANONYMOUS_ACCOUNT");

  const invalid = await useCase.execute({
    userId: "uid-account",
    isAnonymous: false,
    displayName: "Guest_9",
  });
  assert(!invalid.ok);
  assertEquals(invalid.error.code, "NICKNAME_INVALID");
  assertEquals(repo.insertAttempts, 0);
});

Deno.test("RegisterProfileUseCase inserts a new registered profile, retrying guest_code collisions", async () => {
  const repo = new InMemoryProfileRepository();
  seedGuest(repo, "uid-peer", "1111");
  const codes = ["1111", "2222"];
  const useCase = new RegisterProfileUseCase(
    repo,
    () => codes.shift() ?? "9999",
  );

  const result = await useCase.execute({
    userId: "uid-account",
    isAnonymous: false,
    displayName: " Dmytro ",
  });
  assert(result.ok);
  assertEquals(result.value.created, true);
  assertEquals(result.value.profile.displayName, "Dmytro");
  assertEquals(result.value.profile.guestCode, "2222");
  assertEquals(result.value.profile.accountType, "registered");
  assertEquals(repo.insertAttempts, 2);
});

Deno.test("RegisterProfileUseCase returns PROFILE_CODE_EXHAUSTED when codes keep colliding", async () => {
  const repo = new InMemoryProfileRepository();
  seedGuest(repo, "uid-peer", "7777");
  const useCase = new RegisterProfileUseCase(repo, () => "7777");

  const result = await useCase.execute({
    userId: "uid-account",
    isAnonymous: false,
    displayName: "Dmytro",
  });
  assert(!result.ok);
  assertEquals(result.error.code, "PROFILE_CODE_EXHAUSTED");
  assertEquals(repo.insertAttempts, MAX_GUEST_CODE_ATTEMPTS);
});

Deno.test("RegisterProfileUseCase maps case-insensitive nickname clashes to NICKNAME_TAKEN", async () => {
  const repo = new InMemoryProfileRepository();
  seedRegistered(repo, "uid-other", "5555", "Dmytro");
  seedGuest(repo, "uid-guest", "0002");
  const useCase = new RegisterProfileUseCase(repo, () => "1234");

  const insert = await useCase.execute({
    userId: "uid-account",
    isAnonymous: false,
    displayName: "DMYTRO",
  });
  assert(!insert.ok);
  assertEquals(insert.error.code, "NICKNAME_TAKEN");

  const promote = await useCase.execute({
    userId: "uid-guest",
    isAnonymous: false,
    displayName: "dmytro",
  });
  assert(!promote.ok);
  assertEquals(promote.error.code, "NICKNAME_TAKEN");
});

Deno.test("RegisterProfileUseCase is idempotent for the same name and rejects a different one", async () => {
  const repo = new InMemoryProfileRepository();
  seedRegistered(repo, "uid-account", "5555", "Dmytro");
  const useCase = new RegisterProfileUseCase(repo, () => "1234");

  const same = await useCase.execute({
    userId: "uid-account",
    isAnonymous: false,
    displayName: "dmytro",
  });
  assert(same.ok);
  assertEquals(same.value.created, false);
  assertEquals(same.value.profile.displayName, "Dmytro");

  const other = await useCase.execute({
    userId: "uid-account",
    isAnonymous: false,
    displayName: "Someone",
  });
  assert(!other.ok);
  assertEquals(other.error.code, "ALREADY_REGISTERED");
});

Deno.test("RegisterProfileUseCase promotes a linked guest row in place and refuses merged guests", async () => {
  const repo = new InMemoryProfileRepository();
  seedGuest(repo, "uid-linked", "4821");
  seedGuest(repo, "uid-merged", "4822", "uid-account");
  const useCase = new RegisterProfileUseCase(repo, () => "1234");

  const promoted = await useCase.execute({
    userId: "uid-linked",
    isAnonymous: false,
    displayName: "Linked_1",
  });
  assert(promoted.ok);
  assertEquals(promoted.value.created, false);
  assertEquals(promoted.value.profile.guestCode, "4821");
  assertEquals(promoted.value.profile.accountType, "registered");
  assertEquals(promoted.value.profile.displayName, "Linked_1");
  assertEquals(repo.insertAttempts, 0);

  const merged = await useCase.execute({
    userId: "uid-merged",
    isAnonymous: false,
    displayName: "Merged_1",
  });
  assert(!merged.ok);
  assertEquals(merged.error.code, "GUEST_ALREADY_MERGED");
});

Deno.test("RegisterProfileUseCase re-reads after a concurrent registration of the same UID", async () => {
  const repo = new InMemoryProfileRepository();
  repo.beforeNextRegisteredWrite = () =>
    seedRegistered(repo, "uid-account", "3333", "Dmytro");
  const useCase = new RegisterProfileUseCase(repo, () => "1234");

  const result = await useCase.execute({
    userId: "uid-account",
    isAnonymous: false,
    displayName: "Dmytro",
  });
  assert(result.ok);
  assertEquals(result.value.created, false);
  assertEquals(result.value.profile.guestCode, "3333");
});

// --- nickname availability & history count ----------------------------------

Deno.test("CheckNicknameAvailabilityUseCase reports invalid, taken, own and free names", async () => {
  const repo = new InMemoryProfileRepository();
  seedRegistered(repo, "uid-account", "5555", "Dmytro");
  seedRegistered(repo, "uid-other", "6666", "Taken_1");
  const useCase = new CheckNicknameAvailabilityUseCase(repo);
  const check = (displayName: string) =>
    useCase.execute({ callerUserId: "uid-account", displayName });

  assertEquals(await check(" bot_x "), {
    ok: true,
    value: { displayName: "bot_x", available: false, reason: "invalid" },
  });
  assertEquals(await check("TAKEN_1"), {
    ok: true,
    value: { displayName: "TAKEN_1", available: false, reason: "taken" },
  });
  assertEquals(await check("dmytro"), {
    ok: true,
    value: { displayName: "dmytro", available: true, reason: null },
  });
  assertEquals(await check("Fresh"), {
    ok: true,
    value: { displayName: "Fresh", available: true, reason: null },
  });
});

Deno.test("GetHistoryCountUseCase counts only rows containing the caller", async () => {
  const repo = new InMemoryProfileRepository();
  seedGuestHistory(repo);
  const useCase = new GetHistoryCountUseCase(repo);
  assertEquals(await useCase.execute("uid-guest"), { ok: true, value: 3 });
  assertEquals(await useCase.execute("uid-nobody"), { ok: true, value: 0 });
});

// --- merge guest history ----------------------------------------------------

function mergeFixture(): {
  repo: InMemoryProfileRepository;
  useCase: MergeGuestHistoryUseCase;
} {
  const repo = new InMemoryProfileRepository();
  seedRegistered(repo, "uid-account", "5555", "Dmytro");
  seedGuest(repo, "uid-guest", "0002");
  seedGuestHistory(repo);
  return { repo, useCase: new MergeGuestHistoryUseCase(repo, verifier) };
}

Deno.test("MergeGuestHistoryUseCase validates caller and guest token before touching data", async () => {
  const { useCase } = mergeFixture();
  const run = (guestIdToken: string, accountIsAnonymous = false) =>
    useCase.execute({
      accountUserId: "uid-account",
      accountIsAnonymous,
      guestIdToken,
    });

  const cases: Array<[Awaited<ReturnType<typeof run>>, string]> = [
    [await run("guest-token", true), "ANONYMOUS_ACCOUNT"],
    [await run("expired"), "GUEST_TOKEN_INVALID"],
    [await run("other-account-token"), "GUEST_NOT_ANONYMOUS"],
    [await run("self-guest-token"), "VALIDATION_ERROR"],
  ];
  for (const [result, code] of cases) {
    assert(!result.ok);
    assertEquals(result.error.code, code);
  }
});

Deno.test("MergeGuestHistoryUseCase moves non-shared rows once and is idempotent", async () => {
  const { repo, useCase } = mergeFixture();
  const run = () =>
    useCase.execute({
      accountUserId: "uid-account",
      accountIsAnonymous: false,
      guestIdToken: "guest-token",
    });

  assertEquals(await run(), {
    ok: true,
    value: { merged: true, alreadyMerged: false, movedMatches: 2 },
  });
  const byId = new Map(
    repo.historyRows.map((r) => [r.id, r.participantUserIds]),
  );
  assertEquals(byId.get("h-1"), ["uid-account", "uid-peer"]);
  assertEquals(byId.get("h-2"), ["uid-peer", "uid-account", "uid-x"]);
  assertEquals(byId.get("h-shared"), ["uid-guest", "uid-account"]);

  assertEquals(await run(), {
    ok: true,
    value: { merged: true, alreadyMerged: true, movedMatches: 0 },
  });
});

Deno.test("MergeGuestHistoryUseCase maps the remaining RPC statuses", async () => {
  const run = async (prepare: (repo: InMemoryProfileRepository) => void) => {
    const { repo, useCase } = mergeFixture();
    prepare(repo);
    return await useCase.execute({
      accountUserId: "uid-account",
      accountIsAnonymous: false,
      guestIdToken: "guest-token",
    });
  };

  assertEquals(await run((repo) => repo.byUserId.delete("uid-guest")), {
    ok: true,
    value: { merged: false, alreadyMerged: false, movedMatches: 0 },
  });

  const expectError = async (
    prepare: (repo: InMemoryProfileRepository) => void,
    code: string,
  ) => {
    const result = await run(prepare);
    assert(!result.ok);
    assertEquals(result.error.code, code);
  };
  await expectError(
    (repo) => seedGuest(repo, "uid-account", "5555"),
    "REGISTRATION_REQUIRED",
  );
  await expectError(
    (repo) => seedRegistered(repo, "uid-guest", "0002", "Was_Guest"),
    "GUEST_NOT_ANONYMOUS",
  );
  await expectError(
    (repo) => seedGuest(repo, "uid-guest", "0002", "uid-other"),
    "GUEST_ALREADY_MERGED",
  );
});

// --- transport --------------------------------------------------------------

function appWith(repo: InMemoryProfileRepository) {
  return createProfilesApp({
    repository: repo,
    authOptions: { verifyToken: verifier },
    generateGuestCode: () => "4821",
  });
}

async function call(
  app: ReturnType<typeof appWith>,
  method: string,
  path: string,
  token: string,
  body?: unknown,
): Promise<
  {
    status: number;
    json: Record<string, unknown> & {
      data?: unknown;
      error?: { code: string };
    };
  }
> {
  const res = await app.fetch(
    normalizeFunctionRequest(
      new Request(`http://localhost/profiles${path}`, {
        method,
        headers: {
          Authorization: `Bearer ${token}`,
          "Content-Type": "application/json",
        },
        ...(body === undefined ? {} : { body: JSON.stringify(body) }),
      }),
      "profiles",
    ),
  );
  return { status: res.status, json: await res.json() };
}

Deno.test("Profiles transport: POST /ensure for a registered UID without a row returns 409 REGISTRATION_REQUIRED", async () => {
  const res = await call(
    appWith(new InMemoryProfileRepository()),
    "POST",
    "/ensure",
    "account-token",
    {},
  );
  assertEquals(res.status, 409);
  assertEquals(res.json.error?.code, "REGISTRATION_REQUIRED");
});

Deno.test("Profiles transport: GET /nickname-available validates and returns the availability shape", async () => {
  const repo = new InMemoryProfileRepository();
  seedRegistered(repo, "uid-other", "6666", "Taken_1");
  const app = appWith(repo);

  const missing = await call(app, "GET", "/nickname-available", "anon-token");
  assertEquals(missing.status, 400);
  assertEquals(missing.json.error?.code, "VALIDATION_ERROR");

  const taken = await call(
    app,
    "GET",
    "/nickname-available?display_name=taken_1",
    "anon-token",
  );
  assertEquals(taken.status, 200);
  assertEquals(taken.json.data, {
    display_name: "taken_1",
    available: false,
    reason: "taken",
  });

  const invalid = await call(
    app,
    "GET",
    "/nickname-available?display_name=Bot_1",
    "account-token",
  );
  assertEquals(invalid.json.data, {
    display_name: "Bot_1",
    available: false,
    reason: "invalid",
  });
});

Deno.test("Profiles transport: POST /register status codes and wire profile", async () => {
  const repo = new InMemoryProfileRepository();
  seedRegistered(repo, "uid-other", "6666", "Taken_1");
  const app = appWith(repo);

  const anon = await call(app, "POST", "/register", "anon-token", {
    display_name: "Dmytro",
  });
  assertEquals(anon.status, 403);
  assertEquals(anon.json.error?.code, "ANONYMOUS_ACCOUNT");

  const missing = await call(app, "POST", "/register", "account-token", {});
  assertEquals(missing.status, 400);
  assertEquals(missing.json.error?.code, "VALIDATION_ERROR");

  const invalid = await call(app, "POST", "/register", "account-token", {
    display_name: "x",
  });
  assertEquals(invalid.status, 400);
  assertEquals(invalid.json.error?.code, "NICKNAME_INVALID");

  const taken = await call(app, "POST", "/register", "account-token", {
    display_name: "TAKEN_1",
  });
  assertEquals(taken.status, 409);
  assertEquals(taken.json.error?.code, "NICKNAME_TAKEN");

  const created = await call(app, "POST", "/register", "account-token", {
    display_name: " Dmytro ",
  });
  assertEquals(created.status, 201);
  assertEquals(created.json.data, {
    user_id: "uid-account",
    guest_code: "4821",
    display_name: "Dmytro",
    account_type: "registered",
    created_at: "2026-12-08T18:00:00.000Z",
  });

  const replay = await call(app, "POST", "/register", "account-token", {
    display_name: "dmytro",
  });
  assertEquals(replay.status, 200);
  assertEquals(replay.json.data, created.json.data);

  const other = await call(app, "POST", "/register", "account-token", {
    display_name: "Other",
  });
  assertEquals(other.status, 409);
  assertEquals(other.json.error?.code, "ALREADY_REGISTERED");

  const ensured = await call(app, "POST", "/ensure", "account-token", {});
  assertEquals(ensured.status, 200);
  assertEquals(ensured.json.data, created.json.data);
});

Deno.test("Profiles transport: GET /history-count returns the exact count", async () => {
  const repo = new InMemoryProfileRepository();
  seedGuestHistory(repo);
  const res = await call(appWith(repo), "GET", "/history-count", "guest-token");
  assertEquals(res.status, 200);
  assertEquals(res.json.data, { count: 3 });
});

Deno.test("Profiles transport: POST /merge-guest validates, merges, replays and hides the merged guest from search", async () => {
  const repo = new InMemoryProfileRepository();
  seedRegistered(repo, "uid-account", "5555", "Dmytro");
  seedGuest(repo, "uid-guest", "0002");
  seedGuestHistory(repo);
  const app = appWith(repo);

  const missing = await call(app, "POST", "/merge-guest", "account-token", {});
  assertEquals(missing.status, 400);
  assertEquals(missing.json.error?.code, "VALIDATION_ERROR");

  const tooLong = await call(app, "POST", "/merge-guest", "account-token", {
    guest_id_token: "x".repeat(4097),
  });
  assertEquals(tooLong.status, 400);

  const anon = await call(app, "POST", "/merge-guest", "anon-token", {
    guest_id_token: "guest-token",
  });
  assertEquals(anon.status, 403);
  assertEquals(anon.json.error?.code, "ANONYMOUS_ACCOUNT");

  const badToken = await call(app, "POST", "/merge-guest", "account-token", {
    guest_id_token: "expired",
  });
  assertEquals(badToken.status, 403);
  assertEquals(badToken.json.error?.code, "GUEST_TOKEN_INVALID");

  const notGuest = await call(app, "POST", "/merge-guest", "account-token", {
    guest_id_token: "other-account-token",
  });
  assertEquals(notGuest.status, 409);
  assertEquals(notGuest.json.error?.code, "GUEST_NOT_ANONYMOUS");

  const before = await call(app, "GET", "/search?digits=0002", "account-token");
  assertEquals((before.json.data as { items: unknown[] }).items.length, 1);

  const merged = await call(app, "POST", "/merge-guest", "account-token", {
    guest_id_token: "guest-token",
  });
  assertEquals(merged.status, 200);
  assertEquals(merged.json.data, {
    merged: true,
    already_merged: false,
    moved_matches: 2,
  });

  const replay = await call(app, "POST", "/merge-guest", "account-token", {
    guest_id_token: "guest-token",
  });
  assertEquals(replay.status, 200);
  assertEquals(replay.json.data, {
    merged: true,
    already_merged: true,
    moved_matches: 0,
  });

  const after = await call(app, "GET", "/search?digits=0002", "account-token");
  assertEquals(after.json.data, { items: [] });

  const count = await call(app, "GET", "/history-count", "account-token");
  assertEquals(count.json.data, { count: 3 });
});

Deno.test("Profiles transport: POST /merge-guest before /register returns 409 REGISTRATION_REQUIRED", async () => {
  const repo = new InMemoryProfileRepository();
  seedGuest(repo, "uid-guest", "0002");
  const res = await call(
    appWith(repo),
    "POST",
    "/merge-guest",
    "account-token",
    { guest_id_token: "guest-token" },
  );
  assertEquals(res.status, 409);
  assertEquals(res.json.error?.code, "REGISTRATION_REQUIRED");
});
