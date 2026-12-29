# Skill: Code Review & PR Self-Check

Run this self-review checklist on `git diff` during Stage 4 of `skills/personal/dev-pipeline.md` (before manual emulator QA and before opening a Pull Request).

---

## 1. Automated Checks & Codegen

* [ ] `dart run build_runner build --delete-conflicting-outputs` was run if `@freezed`, `@JsonSerializable`, `@injectable`, Drift tables, `envied`, or `assets/` changed, and generated files are up to date.
* [ ] `./scripts/verify.sh` passes cleanly (`dart format`, `flutter analyze` = **0 issues**, `./scripts/check-file-sizes.sh` = **0 hard violations**, `flutter test` = **100% pass**).
* [ ] New logic, BLoCs (`bloc_concurrency` edge cases), UseCases, rules, and components follow `skills/project/testing.md`.
* [ ] If `supabase/` changed: `./scripts/verify-backend.sh` passes (`deno fmt --check`, `deno lint` with zero `any`, TS file-size guard, workspace-enforced `deno check`, `deno test`), SQL migrations are valid, and `npx --yes supabase db advisors` (or MCP `get_advisors`) reports no unresolved issues.

---

## 2. Clean Architecture & State Management

* [ ] Dependency direction is strictly preserved (`presentation` → `domain` ← `data`).
* [ ] `domain/` stays pure Dart (zero Flutter, Flame, Drift, Supabase, Firebase, or `json_annotation` imports).
* [ ] UI widgets and Flame components contain no business logic and never call Data Sources or Repositories directly.
* [ ] Feature BLoCs use **Single-State `@freezed`** architecture, are annotated with **`@injectable`** (never `@singleton`/`@lazySingleton`), and are scoped via `BlocProvider` (widgets never call `getIt<SomeBloc>()`).
* [ ] Async BLoC event handlers specify appropriate `bloc_concurrency` transformers (`droppable()`, `restartable()`, `sequential()`) and consume streams via `emit.forEach` / `emit.onEach` instead of unmanaged `StreamSubscription`s.
* [ ] Concrete UseCases follow the single-file contract (`abstract interface class` + `@LazySingleton(as: ...)` `Impl` + optional co-located `Params` / `NoParams` from `core/usecases/use_case.dart`).
* [ ] Domain entities use `@freezed` (or `sealed class`); DTOs use `@JsonSerializable(fieldRename: FieldRename.snake)` with explicit `toEntity()` / `fromEntity()` mappers; DataSources are thin I/O adapters throwing typed `AppException`s.
* [ ] CPU-heavy background work (`> 8–10 ms`) uses DI-injected `ComputeRunner` (`compute()`) rather than direct `dart:isolate` `Isolate.run()` (keeping Flutter Web safe).
* [ ] Repository methods return `Either<Failure, T>` (`fpdart`); exceptions are caught, logged via `Talker`, and mapped to `Failure` subclasses inside repositories (no `try/catch` around repo calls in BLoCs/UI).
* [ ] Non-obvious `core/`/`domain/` contracts and `features/game/domain/rules/` use concise Effective Dart `///` docs; inline `//` comments explain **why** (not what).

---

## 3. Design System, Responsiveness & Accessibility

* [ ] Colors, typography (`Science Gothic`, `Roboto`, `JetBrains Mono`), spacing, and pixel-notched borders come from `lib/core/theme/` tokens synced with `skills/project/design-system.md` (no hardcoded hex colors in feature widgets).
* [ ] UI sub-trees are decomposed into `const` `StatelessWidget` classes — **zero** helper methods returning `Widget` (`Widget _build*()`), and `build()` stays concise (`<= 60–80` lines).
* [ ] Runtime assets live under `assets/` and are accessed through `flutter_gen` (`Assets.*`), never directly from `design/`.
* [ ] User-facing UI copy uses `easy_localization` keys in `assets/translations/en.json` once localization is wired.
* [ ] Interactive Flutter controls define stable `ValueKey` and `Semantics(identifier: ...)` values for UI-tree inspection and smoke testing.
* [ ] If user-facing screens, flows, or `Semantics` identifiers changed: the affected cases in `docs/qa/smoke-tests.md` (and `skills/project/qa-smoke-runner.md` if the procedure changed) were updated in the same PR, and `docs/mvp-client-spec.md` §8 lists every identifier.
* [ ] Shared UI code avoids `dart:io` `Platform` calls (uses `kIsWeb` / `defaultTargetPlatform` and responsive breakpoints), and Phone viewports (`< 600 px`) stay portrait-locked.

---

## 4. Flame Engine & Runtime Performance

* [ ] Flame components handle presentation/input only and bridge state exclusively through `flame_bloc` with selective `listenWhen` filters.
* [ ] Zero object allocations inside `update(double dt)` and `render(Canvas canvas)`; temporary effects/particles use `removeOnFinish: true`.
* [ ] Audio SFX and shared sprites/SVGs are preloaded in `onLoad()`; playing cards render procedurally (4 shared suit SVGs + `Roboto` Bold ranks).
* [ ] For runtime/UI PRs: `--profile` session logs, and (when an Android emulator was used) `adb logcat` and `adb shell dumpsys gfxinfo` were audited with no crashes, ANRs, unhandled exceptions, or unexplained jank spikes.

---

## 5. Backend Security & Rule Parity (When `supabase/` Changes)

* [ ] Edge Functions validate all inputs with **Zod**, group domain routes in **Hono** Fat Functions (`tables/`, `game/`), return typed `Result<T, E>` from pure `domain/` UseCases, and enforce optimistic concurrency (`state_version` + `move_id` idempotency) for gameplay mutations.
* [ ] Hidden match state (`draw_deck`, opponents' hands) stays in RLS-locked private tables (`match_private_states`) with zero client `SELECT` access; clients receive sanitized per-player views only.
* [ ] RLS is enabled on every `public` table, policies target explicit roles (`TO authenticated` / `TO anon`), `UPDATE` policies include both `USING` and `WITH CHECK`, and authorization never relies on `user_metadata`.
* [ ] No `service_role` or secret backend keys appear in client `.env*` files, Dart code, or logs.
* [ ] Any Street Bridge game rule change keeps `supabase/functions/_shared/game_rules/` and `lib/features/game/domain/rules/` in parity with matching tests.

---

## 6. Diff & Repository Hygiene

* [ ] Changes stay strictly within the requested task scope with no unrelated refactors or leftover debug prints.
* [ ] `git status --short` confirms no secrets (`.env.dev`, `.env.prod`, `supabase/.env.local`, keys/tokens), temporary logs, or hidden harness directories are staged.
* [ ] Branch follows `feature/*` or `bug/*` from `develop`, and commit messages follow Conventional Commits.
* [ ] `pubspec.yaml` version is bumped per `skills/personal/git-workflow.md` §4 (into `develop`: `N` = base `N` + 1 and `X.Y.Z` above `main`; `release/vX.Y.Z` into `main`: equal to `develop`, no own commits), and `./scripts/check-version-bump.sh <base-branch>` passes against a freshly fetched base.

---

## 7. Optional: Automated Independent Review (CodeRabbit CLI)

For larger feature PRs (when CodeRabbit CLI is authenticated), the Orchestrator may optionally run the `code-reviewer` subagent on uncommitted or branch diffs to catch subtle logic, concurrency, or security edge cases before opening the PR.
