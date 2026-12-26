# Street Bridge

![A match in Street Bridge: three opponents around the table and the player's cards at the bottom](docs/images/gameplay.jpg)

**Street Bridge** is an online card game for 2 to 4 players, played with a 36-card deck. You can play with friends or against bots.

<table>
<tr><td><a href="https://dmytrokutko.github.io/street_bridge/"><img src="docs/images/play.png" alt="Play in browser" width="172"></a></td><td>Start a match right away, nothing to install.</td></tr>
<tr><td><a href="https://github.com/DmytroKutko/street_bridge/releases/latest/download/street-bridge.apk"><img src="docs/images/android.png" alt="Android APK" width="172"></a></td><td>Install the latest stable version on your phone.</td></tr>
<tr><td><a href="docs/game-rules.md"><img src="docs/images/rules.png" alt="Game rules" width="172"></a></td><td>Learn how turns, special cards and scoring work.</td></tr>
</table>

## How it is built

* **Client:** Flutter and Flame with Clean Architecture. One codebase for Android, iOS, web and Linux.
* **Backend:** Supabase with Postgres, Realtime and TypeScript Edge Functions, in this same repository.
* **AI agents:** the project is developed with AI agents. Their instructions are open: start with [`AGENTS.md`](AGENTS.md) and [`skills/`](skills/).

## Download (Android)

* **[Download the latest stable APK](https://github.com/DmytroKutko/street_bridge/releases/latest/download/street-bridge.apk)**. Every version is listed on the [Releases page](https://github.com/DmytroKutko/street_bridge/releases).
* **[Download the test build](https://github.com/DmytroKutko/street_bridge/releases/download/test-build/street-bridge-test.apk)**, rebuilt on every merge into `develop`. It uses the production server, so unreleased features may not work until the next release.

Open the file on the phone and allow installing apps from this source. Both builds are signed with the same key, so a newer one installs over the older one and keeps your data. To go from the test build back to an older stable version, uninstall the test build first.

Prefer the browser? Play at [dmytrokutko.github.io/street_bridge](https://dmytrokutko.github.io/street_bridge/).

## Repository Structure

```text
street_bridge/
├── lib/                 # Flutter + Flame client (Clean Architecture)
├── supabase/            # Supabase backend (config, SQL migrations, seed, TypeScript Edge Functions)
├── scripts/             # Local helper & verification scripts (Flutter, Deno 2, Supabase dev stack, Penpot MCP)
├── skills/              # Shared project & personal AI agent instructions
├── docs/                # Game rules specification, setup guides, and QA documentation
├── .env.dev.example     # Client environment template for local `dev` flavor
└── .env.prod.example    # Client environment template for hosted `prod` flavor
```

## Environments & Flavors (`dev` / `prod`)

Both the Flutter client and the Supabase backend are split into two flavors:

| Flavor | Supabase Backend | Flutter Client Entrypoint | Env File (gitignored) |
| --- | --- | --- | --- |
| **`dev`** | Local Docker stack (`npx supabase start`, `seed.sql` enabled) | `lib/main_dev.dart` (also default for `lib/main.dart`) | `.env.dev` + `supabase/.env.local` |
| **`prod`** | Hosted Supabase Cloud project (`npx supabase link` / `db push` / `functions deploy`) | `lib/main_prod.dart` | `.env.prod` |

### 1. Local Supabase Backend (`dev` flavor)

Prerequisites: **Docker**, **Node.js (`npx`)**, and **Deno 2** (for local Edge Function formatting, linting, type checking, and unit tests).

```bash
# Copy local Edge Functions environment template
cp supabase/.env.local.example supabase/.env.local

# Start local Supabase stack (Postgres, Realtime, Auth, Studio, Edge Functions)
./scripts/supabase-dev-up.sh

# Serve local TypeScript Edge Functions (e.g., /functions/v1/health)
./scripts/supabase-dev-functions.sh

# Reset local database (re-applies migrations + seed.sql)
./scripts/supabase-dev-reset.sh

# Stop local Supabase stack
./scripts/supabase-dev-down.sh
```

Local defaults:
* **API / Realtime:** `http://127.0.0.1:54321` (on an Android emulator, run `adb reverse tcp:54321 tcp:54321` to reuse `127.0.0.1:54321`, or use `http://10.0.2.2:54321`)
* **Supabase Studio:** `http://127.0.0.1:54323`

### 2. Hosted Supabase Backend (`prod` flavor)

Releases deploy the backend automatically: every push to `main` runs the `backend` job of `.github/workflows/deploy-web.yml` (migrations, Edge Functions, `realtime-token` smoke check) before the web build, so the client never ships ahead of the API. The manual commands below are only a fallback; Edge Function secrets such as `REALTIME_JWT_SECRET` are still set manually with `npx --yes supabase secrets set`.

Link the repository to the hosted Supabase project (credentials stay local in gitignored `supabase/.temp/`):

```bash
npx --yes supabase link --project-ref <PROD_PROJECT_REF>
npx --yes supabase db push
npx --yes supabase functions deploy health
```

### 3. Flutter Client (`dev` & `prod`)

Create local environment files from the tracked templates (never commit `.env.dev` or `.env.prod`, and never put a `service_role` or secret key in client env files):

```bash
cp .env.dev.example .env.dev
cp .env.prod.example .env.prod
```

Run the client against local `dev` or hosted `prod`:

```bash
# Dev flavor (connects to local Supabase)
flutter run -t lib/main_dev.dart --dart-define-from-file=.env.dev

# Prod flavor (connects to hosted Supabase)
flutter run -t lib/main_prod.dart --dart-define-from-file=.env.prod

# Prod Web build
flutter build web -t lib/main_prod.dart --dart-define-from-file=.env.prod

# Signed prod APK (needs the release key, see android/key.properties.example)
./scripts/build-release-apk.sh
```

## Verification & CI

Run the same verification suites locally that run in GitHub Actions (`.github/workflows/ci.yml`):

```bash
# Flutter client: dart format, flutter analyze, file-size guard, flutter test
./scripts/verify.sh

# Supabase TypeScript backend (Deno 2): deno fmt, deno lint, TS file-size guard, deno check, deno test
./scripts/verify-backend.sh
```

## Game Rules & Design

* **Official Street Bridge rules specification (36-card deck `6–A`):** [`docs/game-rules.md`](docs/game-rules.md)
* **Live design in Penpot (view-only):** [Street Bridge - Main Design](https://design.penpot.app/?screen=viewer&file-id=eefcddd4-c46e-813b-8009-0c8d046717db&page-id=eefcddd4-c46e-813b-8009-0c8d046717dc&section=interactions&index=0&share-id=cf2f0c14-6a86-4a2c-9d65-0d5eab6f121a)
* **Design tokens & references:** [`design/DESIGN.md`](design/DESIGN.md)
* **Penpot & local MCP setup guide:** [`docs/penpot-setup.md`](docs/penpot-setup.md)

## AI Agent Instructions & `skills/`

All AI agent rules and workflows are routed from [`AGENTS.md`](AGENTS.md) (with [`CLAUDE.md`](CLAUDE.md) referencing `@AGENTS.md` for Claude Code compatibility) and organized inside the open `skills/` directory:

```text
skills/
├── project/    # Shared project-wide guidelines (design system, architecture, testing, Flame, game rules engine, Supabase, dependencies, QA smoke runner)
└── personal/   # Developer workflow skills (dev pipeline, subagents, emulators/profiling, debugging, Git, code review, Penpot MCP)
```

> **Why is `skills/` open and tracked in Git?**
> In commercial teams, AI instructions are often placed inside harness-specific hidden directories (`.claude/`, `.gemini/`, `.codex/`, etc.), and personal workflow skills (`skills/personal/`) are usually kept local in `.gitignore`. In this repository, everything is intentionally stored in a single open `skills/` folder for transparency, cross-model portability, and educational purposes.

## QA & Testing Documentation (`docs/qa/`)

Step-by-step smoke tests live in [`docs/qa/smoke-tests.md`](docs/qa/smoke-tests.md) (`SMK-01`..`SMK-12`, each `Preconditions → Steps → Expected Result`) following a **Docs-as-Code** approach. An AI agent can run the whole suite on two Android emulators through the UI tree (`Semantics` identifiers) and report `Passed / Failed` by following [`skills/project/qa-smoke-runner.md`](skills/project/qa-smoke-runner.md). Any change to a user-facing flow or identifier updates the affected cases in the same Pull Request.

> In larger product teams, test cases and QA plans may alternatively live in external tools such as Notion, Google Docs, or Jira and be accessed by agents via MCP.

## License

This project is licensed under the [MIT License](LICENSE).
