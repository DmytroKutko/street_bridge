# Skill: Supabase Backend (TypeScript, Deno 2, Postgres & Realtime)

Authoritative serverless backend rules for **Street Bridge** under `supabase/`. Read before creating or modifying any SQL migration, seed file, Deno config, or TypeScript Edge Function.

---

## 1. Monorepo Layout & Fat-Function Clean Architecture

```text
supabase/
├── config.jsonc                      # Local dev stack config (DB, Realtime, Auth, Functions)
├── migrations/                       # Versioned SQL migrations (tables, indexes, RLS, RPCs)
├── seed.sql                          # Local dev seed data ONLY (never auto-run on prod)
├── .env.local.example                # Tracked template for local Edge Function env vars
└── functions/
    ├── deno.json                     # Shared strict TS, lint & fmt config for Edge Functions
    ├── _shared/                      # Shared backend core (analogous to Flutter `lib/core/`)
    │   ├── config/                   # Zod-validated env var readers (`APP_ENV`, etc.)
    │   ├── errors/                   # `Result<T, E>` union, DomainError classes & HTTP status map
    │   ├── http/                     # CORS headers (`cors.ts`), JSON response & error helpers
    │   ├── auth/                     # Auth guard & Firebase JWT verification helpers
    │   ├── supabase/                 # Generated `database.types.ts` + typed user/admin clients
    │   └── game_rules/               # Authoritative Street Bridge rules engine (pure TypeScript)
    │       ├── index.ts              # Public barrel entrypoint
    │       ├── types.ts              # Card, Suit, Rank, PlayTurnCommand, Session/Match/Round states
    │       ├── deck.ts               # 36-card deck, seeded shuffle, 5-card deal, reshuffle
    │       ├── sequence_validator.ts # `getSelectableNextCards`, `canCommitTurn`
    │       ├── turn_resolver.ts      # `applyTurn`, 7/8/A/J/6 effects, in-turn skip loops, Bridge!
    │       ├── scoring.ts            # Card values, Jack finish bonus, exact +125 reset, ±125 limits
    │       └── test_vectors.json     # Shared cross-runtime Dart ↔ TypeScript parity test vectors
    ├── health/                       # Trivial liveness probe (plain `withSupabase`, no Hono)
    │   ├── deno.json
    │   └── index.ts
    └── <domain-function>/            # Fat Functions by domain: `profiles/`, `tables/`, `game/` (see docs/mvp-backend-spec.md)
        ├── deno.json                 # Pinned JSR/NPM imports for this function
        ├── index.ts                  # Thin Transport (`withSupabase` + CORS + Hono + Zod → UseCase)
        ├── domain/                   # Pure TypeScript (ZERO Deno/HTTP/Supabase SDK imports)
        │   ├── entities/             # Domain models & value types
        │   ├── repositories/         # Abstract repository interfaces
        │   └── usecases/             # Single-file UseCases (interface + impl) returning `Result<T, E>`
        └── data/                     # Infrastructure layer (Postgres / Realtime implementations)
            ├── dtos/                 # DB row DTOs & mappers to domain entities
            └── repositories/         # Concrete Supabase repository implementations
```

### Fat-Function & Layer Rules
* **Group related endpoints into domain Fat Functions** (`profiles/`, `tables/`, `game/`) using **Hono** rather than deploying dozens of tiny micro-functions (reduces cold starts and duplication). Trivial probes like `health/` stay plain `withSupabase` without Hono. See [`docs/mvp-backend-spec.md`](../../docs/mvp-backend-spec.md) for full HTTP, entity, and Realtime WebSocket contracts.
* **`domain/` MUST stay 100% pure TypeScript** with zero Deno runtime, HTTP `Request`/`Response`, or Supabase SDK imports so UseCases run fast in `Deno.test`.
* **`index.ts` (Transport)** MUST use `withSupabase`, handle `OPTIONS` CORS preflight, validate every incoming JSON body with **Zod** (`safeParse` → `400` on invalid input), delegate to a UseCase, and map `Result` errors into structured JSON HTTP responses.

---

## 2. TypeScript / Deno 2 Library Stack (Pinned, Lean)

Keep dependencies minimal for fast Edge Function cold starts and always pin versions in `deno.json` (+ commit lockfiles):

| Concern | Standard Choice | Rule |
| --- | --- | --- |
| **Runtime & Auth** | `jsr:@supabase/functions-js`, `npm:@supabase/server`, `npm:@supabase/supabase-js` | Official Supabase Edge Runtime & typed clients |
| **Multi-Route HTTP** | `jsr:@hono/hono` | Use in domain Fat Functions (`tables/`, `game/`); skip for trivial probes |
| **Runtime Validation** | `npm:zod` | Validate ALL request payloads, path/query params, and env vars — never trust raw `req.json()` |
| **Typed Errors** | `_shared/errors/result.ts` (`Result<T, E>`) | Zero-dependency discriminated union `{ ok: true; value: T } \| { ok: false; error: E }` mirroring Flutter's `Either<Failure, T>` |
| **Testing** | Built-in `Deno.test` + `jsr:@std/assert` | No Jest or Vitest; test pure rules, UseCases, and Hono routes (`app.fetch`) |
| **Database Types** | `npx --yes supabase gen types typescript --local` | Output to `_shared/supabase/database.types.ts` after every schema migration |

---

## 3. Serverless Multiplayer Patterns (Concurrency & Anti-Cheat)

Because Edge Functions are **stateless**, multiplayer game mutations MUST enforce these safeguards:

1. **Optimistic Concurrency Control (`state_version` / Row Lock):**
   * Every match row carries a monotonically increasing `state_version: integer` (or mutates inside a transactional SQL RPC using `SELECT ... FOR UPDATE`).
   * Every gameplay command includes `expected_version`; stale concurrent writes fail safely with **`409 Conflict`** + current sanitized state so double-taps or simultaneous moves can never corrupt the deck or play a card twice.
2. **Idempotency Keys (`move_id`):**
   * Every mutating gameplay command carries a client-generated UUID (`move_id`). Retries after mobile reconnects return the already-committed result instead of re-applying the turn.
3. **Hidden Information & Anti-Cheat Split:**
   * Store full private state (`draw_deck` order, all players' hands) in an RLS-locked private table (`match_private_states`) with **zero client `SELECT` policies** — accessible only by Edge Functions via the server admin client.
   * Deliver only **sanitized per-player views** (caller's own `hand` + opponents' `cardCount`) via HTTP response and private **Supabase Realtime Broadcast** channels.
4. **Server Bots Without Long-Running Functions:**
   * Bot seats (`table_players.is_bot`, domain id `bot:XXXX`) are played by the server, but never in a loop or sleep inside an Edge Function. Human clients send a paced tick (`POST /game/:matchId/bot-move { expected_version }`); each tick commits at most one bot command through the same `commit_match_move` row lock and `state_version` OCC, so duplicate ticks collapse into one commit and a paused match simply stops ticking. See `docs/mvp-backend-spec.md` §5.4.
5. **Cold-Start & Timeout Hygiene:**
   * Avoid heavy Node polyfills or large transitive NPM trees.
   * Keep Edge Function execution fast (`< 300 ms`); never hold open long-polling loops — push state updates via **Supabase Realtime Broadcast** and **Presence**.

---

## 4. Authoritative Game Rules Engine (`_shared/game_rules/`)

* **Single source of truth for multiplayer:** All table/game Edge Functions import rule logic exclusively through `supabase/functions/_shared/game_rules/index.ts`, implementing [`docs/game-rules.md`](../../docs/game-rules.md) and the invariants in [`skills/project/game-rules-engine.md`](game-rules-engine.md). Never scatter game-rule conditionals in transport handlers or SQL triggers.
* **Pure & deterministic:** Zero I/O, zero database imports, injected seeded PRNG (never raw `Math.random()`).
* **Dart ↔ TypeScript parity:** Whenever a game rule changes, update both `supabase/functions/_shared/game_rules/` and `lib/features/game/domain/rules/` together and verify parity against the shared JSON test vectors.

---

## 5. Strict TypeScript, File Sizes, Comments & Verification

* **Deno 2 Workspace (`supabase/functions/deno.json`):** enforces `strict: true`, `noUncheckedIndexedAccess: true`, `deno lint` (forbids explicit `any` and unused symbols), and `deno fmt`. Every Edge Function folder (`<name>/deno.json`) MUST be registered in the root `"workspace"` array (verified automatically by `./scripts/verify-backend.sh`) so all functions inherit strict `compilerOptions` and share `supabase/functions/deno.lock`.
* **Decomposition & File Sizes:** Keep `index.ts` thin (`<= 150` lines, hard limit) and split domain/data/rules modules before exceeding `300` lines (soft warning) / `400` lines (hard limit; `database.types.ts` and `*_test.ts` exempt) — enforced automatically by `./scripts/verify-backend.sh`.
* **Comments ("Why, Not What"):** Write concise JSDoc on `_shared/` contracts, `domain/` interfaces, and non-obvious game rules; inline `//` comments explain **why** (concurrency locks, RLS invariants, edge cases), never obvious syntax.
* **Verification Gate:** Run **`./scripts/verify-backend.sh`** (`deno fmt --check`, `deno lint`, TS file-size guard, workspace-enforced `deno check`, `deno test`) locally and automatically via the GitHub Actions `verify-backend` job on every PR.

---

## 6. Environments (`dev` vs. `prod`) & Migrations

| Flavor | Runtime | Commands / Scripts | Seed Data |
| --- | --- | --- | --- |
| **`dev`** | Local Docker Supabase (`http://127.0.0.1:54321`, Studio `http://127.0.0.1:54323`) | `./scripts/supabase-dev-up.sh`, `./scripts/supabase-dev-functions.sh`, `./scripts/supabase-dev-reset.sh`, `./scripts/supabase-dev-down.sh` | `supabase/seed.sql` runs on `db reset` |
| **`prod`** | Hosted Supabase Cloud | Deployed by CI on every push to `main` (`.github/workflows/deploy-web.yml` job `backend`: `db push`, `functions deploy`, `realtime-token` smoke) before the web build. Manual `npx --yes supabase link --project-ref <REF>`, `npx --yes supabase db push`, `npx --yes supabase functions deploy <name>` only as an owner-approved fallback | Never auto-seeded |

* Always verify Supabase CLI flags with `npx --yes supabase <command> --help` instead of guessing.
* Every schema change (tables, columns, indexes, RLS policies, SQL functions) MUST live in a versioned migration under `supabase/migrations/` (`npx --yes supabase migration new <name>` or `supabase db pull --local`).
* Keep real secrets strictly in gitignored `supabase/.env.local` (`dev`) and `npx --yes supabase secrets set` (`prod`). Never commit `supabase/.temp/` or `supabase/.branches/`.
* **Prod release order:** migrations and Edge Functions reach prod only through the CI `backend` job on a `release/vX.Y.Z → main` merge (`skills/personal/git-workflow.md` §2/§5); it fails closed (no web deploy) when a deploy secret or `REALTIME_JWT_SECRET` is missing. CI never sets Edge Function secrets: a new one must be added by the owner (`npx --yes supabase secrets set`) before the release.
* **Realtime usage:** Broadcast for low-latency gameplay events, Presence for table online/ready status, Postgres queries/changes for durable lobby tables and match history.
* **Private channels only:** Every Realtime channel is private (`private: true` on both the server broadcast and the client channel config) and authorized by RLS on `realtime.messages` through `security definer` helpers in the `private` schema. Clients may only `INSERT` Presence; Broadcast is server-only (service role). Any new topic shape MUST be added to `private.can_read_realtime_topic` / `private.can_write_realtime_topic` in a new migration. The Realtime socket authenticates with a Supabase-signed token from `POST /profiles/realtime-token` (`sub` = Firebase UID, `role = authenticated`), never the raw Firebase ID token (no `role` claim → `anon`); `REALTIME_JWT_SECRET` must be set locally (`supabase/.env.local`) and in prod (`supabase secrets set`).
* **Row-locked lifecycle writes:** Multi-row match lifecycle changes (move commit, disconnect pause/resume, paused-match abort) go through one `service_role`-only `security invoker` RPC that takes `FOR UPDATE` on `matches` — never a sequence of separate PostgREST writes or read-modify-write of arrays in TypeScript.

---

## 7. Mandatory Security & RLS Checklist

1. **RLS everywhere in `public`:** Enable Row Level Security (`ALTER TABLE ... ENABLE ROW LEVEL SECURITY;`) on every table in `public` or any exposed schema.
2. **Modern role targeting:** Use explicit `TO authenticated` / `TO anon` clauses — NEVER the deprecated `auth.role()`.
3. **Authorization, not just authentication:** Combine `TO authenticated` with ownership/membership predicates. Because Firebase Auth UIDs are non-UUID strings (`text`), store user IDs as **`text`** and match against **`((select auth.jwt()) ->> 'sub') = user_id`** (never `auth.uid()`, which casts `sub` to `uuid` and fails on Firebase tokens; wrap `auth.jwt()` itself in `(select ...)` to satisfy Postgres `auth_rls_initplan`).
4. **Complete `UPDATE` policies:** Define both `USING` and `WITH CHECK` (plus a matching `SELECT` policy).
5. **No `user_metadata` in authorization:** Never base RLS or server authz on user-editable `user_metadata`; use verified DB tables, `app_metadata`, or verified JWT claims.
6. **Least-privilege views & functions:** Use `WITH (security_invoker = true)` on views. Avoid `SECURITY DEFINER` in `public`; if strictly required, place it in a private schema with explicit caller authorization checks.
7. **Key hygiene:** Flutter clients ONLY ever use `SUPABASE_PUBLISHABLE_KEY`. NEVER expose `service_role` or secret keys in client `.env*`, Dart code, or logs.
8. **Firebase Auth ↔ Supabase JWT (Stage 10.0):** Clients keep one persistent **Firebase Anonymous Auth** user per device/browser by default (`signInAnonymously()` only on first launch or when the stored user is invalid) with a server-unique `Guest_XXXX` display nickname. Optional registered accounts (email+password / Google / Apple) keep the same UID via `linkWithCredential`, or switch UID on sign-in to an existing account; `profiles` then exposes `POST /register` (non-anonymous only), `GET /nickname-available`, `GET /history-count` and idempotent `POST /merge-guest` (service-role RPC `merge_guest_into_account`, one transaction, merged guests excluded from search). Configure Supabase Third-Party Auth (Firebase JWT) so Postgres RLS (`((select auth.jwt()) ->> 'sub')` against `text` user IDs) and Edge Functions always authorize against the verified Firebase UID. Editable nicknames and custom avatars remain post-MVP.
9. **Pinned imports:** Pin JSR/NPM versions in every `deno.json` and commit lockfiles.
10. **Run advisors before shipping:** Run `npx --yes supabase db advisors` (or Supabase MCP `get_advisors`) after every schema/RLS change.
