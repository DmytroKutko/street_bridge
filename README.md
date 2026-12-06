# Street Bridge

**Street Bridge** is a cross-platform card game built with **Flutter** and **Flame** (Android, iOS, Web, and Linux) with an integrated **Supabase (TypeScript / Postgres / Realtime)** backend in the same repository.

> This repository is in early active development. Architecture, UI design, backend services, and gameplay features are being added iteratively.

## Repository Structure

```text
street_bridge/
├── lib/                 # Flutter + Flame client (Clean Architecture)
├── supabase/            # Supabase backend (config, SQL migrations, seed, TypeScript Edge Functions)
├── scripts/             # Local helper scripts (Supabase dev stack, Penpot MCP)
├── skills/              # Shared project & personal AI agent instructions
├── docs/                # Setup guides and QA documentation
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

Prerequisites: **Docker** and **Node.js (`npx`)**.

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
* **API / Realtime:** `http://127.0.0.1:54321` (use `http://10.0.2.2:54321` on an Android emulator)
* **Supabase Studio:** `http://127.0.0.1:54323`

### 2. Hosted Supabase Backend (`prod` flavor)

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
```

## Design

UI layouts and visual specifications are maintained in **Penpot** (public read-only access):

* **Live design (view-only):** [Street Bridge - Main Design](https://design.penpot.app/?screen=viewer&file-id=eefcddd4-c46e-813b-8009-0c8d046717db&page-id=eefcddd4-c46e-813b-8009-0c8d046717dc&section=interactions&index=0&share-id=cf2f0c14-6a86-4a2c-9d65-0d5eab6f121a)
* **Penpot & local MCP setup guide:** [`docs/penpot-setup.md`](docs/penpot-setup.md)

## AI Agent Instructions & `skills/`

All AI agent rules and workflows are routed from [`AGENTS.md`](AGENTS.md) (with [`CLAUDE.md`](CLAUDE.md) referencing `@AGENTS.md` for Claude Code compatibility) and organized inside the open `skills/` directory:

```text
skills/
├── project/    # Shared project-wide guidelines (design system, architecture, Flame, Supabase, dependencies)
└── personal/   # Developer workflow skills (dev pipeline, subagents, emulators/profiling, Git, code review, Penpot MCP)
```

> **Why is `skills/` open and tracked in Git?**
> In commercial teams, AI instructions are often placed inside harness-specific hidden directories (`.claude/`, `.gemini/`, `.codex/`, etc.), and personal workflow skills (`skills/personal/`) are usually kept local in `.gitignore`. In this repository, everything is intentionally stored in a single open `skills/` folder for transparency, cross-model portability, and educational purposes.

## QA & Testing Documentation (`docs/qa/`)

Step-by-step smoke tests and QA verification procedures will live in `docs/qa/` following a **Docs-as-Code** approach.

> In larger product teams, test cases and QA plans may alternatively live in external tools such as Notion, Google Docs, or Jira and be accessed by agents via MCP.
