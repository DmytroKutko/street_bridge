# Skill: Supabase Backend (TypeScript, Postgres & Realtime)

This skill defines the Clean Architecture, modular game rules placement, database migration workflow, security/RLS standards, and `dev`/`prod` environment rules for the **Street Bridge** backend inside `supabase/`.

Read this skill before creating or modifying any SQL migration, seed file, config, or TypeScript Edge Function under `supabase/`.

---

## 1. Monorepo Layout & Clean Architecture (`supabase/`)

The backend lives in the root `supabase/` directory alongside the Flutter client and runs on **Supabase Postgres + Realtime + TypeScript Edge Functions (Deno)**.

```text
supabase/
├── config.jsonc                      # Local dev stack configuration (ports, DB, Realtime, Auth, Functions)
├── migrations/                       # Versioned SQL migrations (tables, indexes, RLS policies, functions)
├── seed.sql                          # Local development seed data ONLY (never auto-run on prod)
├── .env.local.example                # Tracked template for local Edge Function environment variables
└── functions/
    ├── _shared/                      # Shared backend core (analogous to Flutter `lib/core/`)
    │   ├── config/                   # Typed environment variable readers (`APP_ENV`, etc.)
    │   ├── errors/                   # Domain error classes & HTTP status mapping
    │   ├── http/                     # CORS headers (`cors.ts`), JSON response helpers, input validation
    │   ├── auth/                     # Auth guard & Firebase JWT verification helpers
    │   ├── supabase/                 # Typed Supabase client wrappers (user-scoped vs admin)
    │   └── game_rules/               # Authoritative multiplayer Street Bridge rules engine (pure TypeScript)
    │       ├── index.ts              # Public barrel entrypoint for Edge Functions
    │       ├── types.ts              # Card, Suit, Rank, Move, TurnState, RoundState, MatchState
    │       ├── deck.ts               # Deck creation, shuffling, dealing
    │       ├── validator.ts          # Legal move validation, suit/rank checks, special card rules
    │       ├── scoring.ts            # Round & match scoring, penalties, win conditions
    │       └── bot.ts                # Server-side bot move selection (when needed)
    ├── health/                       # Trivial service probe (single `index.ts` allowed)
    │   ├── deno.json
    │   └── index.ts
    └── <feature-function>/           # Business Edge Functions (e.g., `tables`, `play-move`, `finish-match`)
        ├── deno.json                 # Pinned package imports for this function
        ├── index.ts                  # Thin Transport layer (`withSupabase`): parse request → call UseCase → return Response
        ├── domain/                   # Pure TypeScript (ZERO Deno/HTTP/Supabase SDK imports)
        │   ├── entities/             # Domain models & value types
        │   ├── repositories/         # Abstract repository interfaces
        │   └── usecases/             # Single-responsibility business UseCases
        └── data/                     # Infrastructure layer (Supabase Postgres / Realtime implementations)
            ├── dtos/                 # Database row DTOs & mappers to domain entities
            └── repositories/         # Concrete repository implementations using Supabase client
```

### Layer Rules
* **Pragmatic exception:** Trivial operational probes such as `health/` may remain a single clean `index.ts`. Every business-logic Edge Function MUST follow `index.ts (transport) → domain/ → data/`.
* **`domain/`** MUST stay pure TypeScript with zero Deno runtime, HTTP `Request`/`Response`, or Supabase SDK imports so UseCases can be unit-tested cleanly.
* **`index.ts`** MUST use the modern Supabase `withSupabase({ auth: [...] }, handler)` entrypoint pattern (as scaffolded in `supabase/functions/health/index.ts`), handle `OPTIONS` CORS preflight requests, validate inputs, delegate all logic to a UseCase, and map domain errors into structured JSON HTTP responses.

---

## 2. Authoritative Game Rules Engine (`supabase/functions/_shared/game_rules/`)

Because **Street Bridge** rules can grow across card effects, scoring variants, and turn mechanics, the server rules live in a **dedicated, clearly visible, modular package**: `supabase/functions/_shared/game_rules/`.

* **Single source of truth for multiplayer:** All online table/match Edge Functions import rule logic exclusively through `supabase/functions/_shared/game_rules/index.ts`, implementing `docs/game-rules.md` and the invariants in `skills/project/game-rules-engine.md`. Never scatter game-rule conditionals inside transport handlers or SQL triggers.
* **Pure & modular:** Keep `game_rules/` 100% pure TypeScript with zero I/O or database dependencies. Split new rule areas into focused modules (`deck.ts`, `validator.ts`, `scoring.ts`, `turns.ts`, `special_cards.ts`, `bot.ts`) as complexity grows.
* **Parity with Flutter client (`lib/features/game/domain/rules/`):**
  * Offline / bot-only play runs locally via Flutter's `lib/features/game/domain/rules/`.
  * Online multiplayer uses Flutter's `domain/rules/` only for instant UX hints (playable card highlights), while `supabase/functions/_shared/game_rules/` performs **authoritative move validation and state transitions** on the backend.
  * Whenever a game rule changes, update **both** `supabase/functions/_shared/game_rules/` and `lib/features/game/domain/rules/` in sync and verify parity with unit tests on both sides.

---

## 3. Environments & Flavors (`dev` vs. `prod`)

| Flavor | Runtime | Commands / Scripts | Seed Data |
| --- | --- | --- | --- |
| **`dev`** | Local Docker Supabase stack (`http://127.0.0.1:54321`, Studio `http://127.0.0.1:54323`) | `./scripts/supabase-dev-up.sh`, `./scripts/supabase-dev-functions.sh`, `./scripts/supabase-dev-reset.sh`, `./scripts/supabase-dev-down.sh` | `supabase/seed.sql` runs on `db reset` |
| **`prod`** | Hosted Supabase Cloud project | `npx --yes supabase link --project-ref <REF>`, `npx --yes supabase db push`, `npx --yes supabase functions deploy <name>` | Never auto-seeded |

* Always verify CLI commands with `npx --yes supabase <command> --help` instead of guessing flags.
* Keep real secrets strictly in gitignored `supabase/.env.local` (for local `dev`) and `npx --yes supabase secrets set` (for hosted `prod`). Keep `supabase/.env.local.example` updated with safe placeholder keys.
* Never commit `supabase/.temp/` or `supabase/.branches/`.

---

## 4. Database Schema, Migrations & Realtime

* **Migrations only:** Every schema change (tables, columns, constraints, indexes, RLS policies, SQL functions) MUST be committed as a migration file in `supabase/migrations/`. Create new migrations with `npx --yes supabase migration new <descriptive_name>` (or generate via `supabase db diff` / `supabase db pull --local`). Never edit production tables manually in the dashboard without a matching migration.
* **Realtime architecture for Street Bridge:**
  * Use **Supabase Realtime Broadcast** for low-latency gameplay events (card plays, turn updates, animations).
  * Use **Supabase Realtime Presence** for player online/ready status at an open table.
  * Use **Postgres Changes** (or explicit queries) for durable lobby table lists and match history persistence.

---

## 5. Mandatory Security & RLS Checklist

Every migration and Edge Function MUST satisfy these non-negotiable security rules:

1. **RLS everywhere in `public`:** Enable Row Level Security (`ALTER TABLE ... ENABLE ROW LEVEL SECURITY;`) on every table in `public` or any Data-API-exposed schema.
2. **Modern role targeting:** Use explicit `TO authenticated` / `TO anon` clauses on policies — NEVER the deprecated `auth.role()` helper.
3. **Authorization, not just authentication:** Combine `TO authenticated` with explicit ownership/membership predicates (e.g., `(select auth.uid()) = user_id` or table participant membership).
4. **Complete `UPDATE` policies:** Every `UPDATE` policy MUST define both `USING` and `WITH CHECK` (and have a matching `SELECT` policy).
5. **No `user_metadata` in authorization:** Never base RLS or server authorization on `user_metadata` (user-editable). Use verified database tables, `app_metadata`, or verified JWT claims.
6. **Least-privilege views & functions:** Prefer `SECURITY INVOKER` (`WITH (security_invoker = true)` on views). Avoid `SECURITY DEFINER` in `public`; if strictly required, place it in a private schema with explicit caller authorization checks.
7. **Key hygiene:** Flutter clients ONLY ever use `SUPABASE_PUBLISHABLE_KEY`. NEVER expose `service_role` or secret keys in client `.env` files, Dart code, or public logs.
8. **Firebase Auth ↔ Supabase integration:** Authentication is owned by **Firebase Auth**; configure Supabase Third-Party Auth (Firebase JWT) so RLS policies and Edge Functions authorize requests cleanly against the verified Firebase user ID.
9. **Pin package versions:** Keep explicit version constraints in every `supabase/functions/<name>/deno.json` and commit lockfiles when present.
10. **Run advisors before shipping:** Run `npx --yes supabase db advisors` (or Supabase MCP `get_advisors`) after schema/RLS changes to catch missing indexes or permissive policies.
