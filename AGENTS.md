# Street Bridge — Agent Instructions

This file is the single source of truth for all AI coding agents working on the **Street Bridge** repository.

## 1. Project Overview

* **Name:** Street Bridge
* **Type:** Cross-platform card game built with **Flutter** and **Flame** (`Android`, `iOS`, `Web`, `Linux`) with an integrated **Supabase (TypeScript / Postgres / Realtime)** backend in the same monorepo
* **Application / Bundle ID:** `io.github.dkutko.streetbridge`
* **Environments / Flavors:** `dev` (local Docker Supabase + `lib/main_dev.dart`) and `prod` (hosted Supabase Cloud + `lib/main_prod.dart`)
* **Client Architecture:** Feature-First Clean Architecture (`lib/core/`, `lib/features/<feature>/{analytics,data,domain,presentation}`) with Single-State `@freezed` BLoCs (`@injectable` factories scoped via `BlocProvider`), UseCases, `fpdart` `Either<Failure, T>`, `@JsonSerializable` DTOs, `GetIt` + `Injectable`, `GoRouter`, and `easy_localization`
* **Backend Architecture:** Clean Architecture inside `supabase/` (Postgres migrations + RLS, `seed.sql` for local `dev`, TypeScript Edge Functions with `index.ts → domain/ → data/`, and a dedicated modular authoritative multiplayer rules module in `supabase/functions/_shared/game_rules/` paired with `lib/features/game/domain/rules/`)

## 2. Core Rules

1. **Development Pipeline & Orchestration:**
   * Follow [`skills/personal/dev-pipeline.md`](skills/personal/dev-pipeline.md) for every change task: present an execution plan and wait for user confirmation before editing files, branch from `develop`, execute solo or with up to 3 parallel workers (`worker-coder` / `worker-lite` / `worker-docs` per [`skills/personal/subagents.md`](skills/personal/subagents.md)), pass all automated quality gates, run `--profile` manual QA + post-QA log & performance audits for runtime/UI changes, and confirm before opening a PR.
2. **Git Workflow (`main` + `develop` + `feature/*` / `bug/*` / `release/*`):**
   * Never commit directly to `main` or `develop`.
   * Create working branches from `develop` using `feature/*` or `bug/*` prefixes and merge via GitHub Pull Request into `develop`.
   * Every PR into `develop` bumps the `pubspec.yaml` build number `+N` by 1; `develop` always carries the next release `X.Y.Z` (greater than `main`). A release is a `release/vX.Y.Z` branch cut from `develop` without own commits and merged into `main`, which deploys the Supabase backend, then the web build to GitHub Pages and the signed APK to the GitHub Release `vX.Y.Z` (CI creates the tag). Every merge into `develop` replaces the `test-build` APK pre-release. No `main → develop` back-merge. CI enforces the versions.
   * Read [`skills/personal/git-workflow.md`](skills/personal/git-workflow.md) before performing Git operations.
3. **Stay Strictly in Scope:**
   * Implement only the requested stage or task. Do not jump ahead into unrequested features, architecture layers, or UI code.
4. **Zero Harness Zoo:**
   * Do not commit tool-specific hidden directories (`.claude/`, `.gemini/`, `.codex/`, `.qwen/`, `.cursor/`, `.windsurf/`) into the repository. Keep shared instructions in `AGENTS.md` and `skills/`.
5. **Clean Architecture Boundaries:**
   * Keep business logic out of Flutter UI widgets and Flame components, and keep data sources (Drift, Supabase, Firebase, SharedPreferences, Secure Storage, Realtime) behind Repositories and UseCases.
   * Keep Street Bridge game rules modular inside `lib/features/game/domain/rules/` (client/bot) and `supabase/functions/_shared/game_rules/` (authoritative multiplayer backend).
6. **Protect Secrets:**
   * Never commit `.env*` (other than tracked `*.example` templates), `supabase/.env.local`, `supabase/.temp/`, Firebase config keys, `service_role` keys, API keys, or auth tokens.

## 3. Skill Routing Table

Read the relevant skill file **before** starting work in that area:

| Task / Area | Skill File |
| --- | --- |
| Design system tokens, typography, procedural cards, breakpoints, Penpot handoff | [`skills/project/design-system.md`](skills/project/design-system.md) |
| Flutter Clean Architecture, UI decomposition, DI, Single-State BLoC, `bloc_concurrency`, `UseCase`, `ComputeRunner`, reactive preferences, comments | [`skills/project/architecture.md`](skills/project/architecture.md) |
| Testing structure, `mocktail`, `bloc_test` concurrency checks, Drift in-memory, `flame_test`, `alchemist` goldens | [`skills/project/testing.md`](skills/project/testing.md) |
| Flame game loop, `flame_bloc`, animations, audio, overlays, FPS, `flame_test` | [`skills/project/flame-engine.md`](skills/project/flame-engine.md) |
| Street Bridge 36-card rules engine, atomic turn arrays, Dart ↔ TS parity, invariants (`docs/game-rules.md`) | [`skills/project/game-rules-engine.md`](skills/project/game-rules-engine.md) |
| Supabase TypeScript/Deno 2 backend, Hono Fat Functions, Zod, `Result<T, E>`, concurrency/anti-cheat, Postgres migrations, RLS | [`skills/project/supabase-backend.md`](skills/project/supabase-backend.md) |
| QA smoke suite (`docs/qa/smoke-tests.md`), AI agent smoke runs on Android emulators via UI tree, Passed/Failed report | [`skills/project/qa-smoke-runner.md`](skills/project/qa-smoke-runner.md) |
| MVP Backend API contracts, domain entities, error codes, pause/reconnect & Supabase Realtime WebSocket protocol | [`docs/mvp-backend-spec.md`](docs/mvp-backend-spec.md) |
| MVP Client UI flows, screens/modals, Flame boundary, Dart entities, BLoCs, UseCases & `Semantics` identifiers | [`docs/mvp-client-spec.md`](docs/mvp-client-spec.md) |
| Analytics events, privacy rules, dev/prod separation, delivery check | [`docs/analytics.md`](docs/analytics.md) |
| Dependency audits, safe upgrades, codegen/analyzer compatibility | [`skills/project/deps-maintenance.md`](skills/project/deps-maintenance.md) |
| End-to-end Orchestrator development pipeline (plan, execute, verify, `--profile` QA, PR) | [`skills/personal/dev-pipeline.md`](skills/personal/dev-pipeline.md) |
| Subagent worker roles (`worker-coder`, `worker-lite`, `worker-docs`), solo vs. delegation, cost/parallel limits | [`skills/personal/subagents.md`](skills/personal/subagents.md) |
| Target selection (Phone/Tablet AVD, Chrome, Linux), `--profile` launch, `logcat` & `dumpsys gfxinfo` | [`skills/personal/my-emulator.md`](skills/personal/my-emulator.md) |
| Root-cause debugging & runtime triage protocol | [`skills/personal/debugging.md`](skills/personal/debugging.md) |
| Git branching, Conventional Commits, PRs, version bumps (`X.Y.Z+N`), release flow & tags | [`skills/personal/git-workflow.md`](skills/personal/git-workflow.md) |
| Pre-commit and Pull Request self-review checklist | [`skills/personal/code-review.md`](skills/personal/code-review.md) |
| Penpot MCP server connection & canvas automation | [`skills/personal/penpot-mcp.md`](skills/personal/penpot-mcp.md) |
