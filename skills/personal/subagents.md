# Skill: Subagent Orchestration & Worker Roles

This skill defines how the main **Orchestrator** agent delegates work across **3 lean, cost-efficient worker roles** while keeping execution fast, token-efficient, and conflict-free.

Read this skill alongside `skills/personal/dev-pipeline.md` before spawning subagents.

---

## 1. Roles & Model Mapping

| Role | Subagent Setup | Model Setting | Write Access | Primary Scope |
| --- | --- | --- | --- | --- |
| **Orchestrator** | Main conversation agent | Primary balanced reasoning model | Full | Planning, user gates, Git branching/PRs, risk assessment, task decomposition, shared/generated files, final review & performance sign-off |
| **`worker-coder`** | `define_subagent` (`EnableWriteTools: true`) | `Model: "inherit"` (exact model & effort as Orchestrator) | Assigned source & test files only | Feature implementation (Flutter/Flame/Supabase), Clean Architecture logic, unit/BLoC/Flame/widget tests, complex refactors, fixing crashes/jank found in profile logs |
| **`worker-lite`** | `define_subagent` (`EnableWriteTools: true` for shell/CLI ops, strict no-file-edit prompt) or `research` (for pure read-only lookups) | `Model: "flash_lite"` | Shell/CLI only — **NEVER edits repository files** | Targeted codebase/skills/docs research, booting emulators, running `build_runner` / `--profile` builds / `./scripts/verify.sh` / `./scripts/verify-backend.sh`, UI-tree inspection, crunching `logcat` & `dumpsys gfxinfo` into compact summaries |
| **`worker-docs`** | `define_subagent` (`EnableWriteTools: true`) | `Model: "flash"` | Assigned docs, translations & low-risk boilerplate files only | Documentation (`README.md`, `skills/*.md`, `design/DESIGN.md`, `docs/`), `assets/translations/en.json` entries, Effective Dart `///` doc comments, and strictly low-risk mechanical routine (simple DTOs, mappers, static test fixtures) |

> **Why this 3-tier model split saves cost without hurting quality:**
> * **`worker-lite` (`flash_lite`)** absorbs noisy 20k–50k token discovery outputs (grep results, build logs, `logcat`, `dumpsys gfxinfo`) on the cheapest tier and hands the Orchestrator a compact summary, preventing permanent context bloat.
> * **`worker-docs` (`flash`)** handles structured prose, Markdown, JSON translations, and safe mechanical boilerplate cleanly on the first pass without paying flagship-coder cost.
> * **`worker-coder` (`inherit`)** runs in a clean, isolated context focused strictly on its assigned code slice.

---

## 2. Solo vs. Delegation & Risk Judgment Rules

Do **not** spawn subagents reflexively — every subagent has startup token overhead (loading instructions and reading files). Choose the lightest safe path:

* **Execute Solo (Orchestrator directly):**
  * Small, localized changes touching **1–3 files**
  * Quick one-file bug fixes, minor config tweaks, or small doc edits
  * Tasks where shared conversational context matters more than isolation
* **Delegate to `worker-lite` (`flash_lite`):**
  * Searching multiple files, skills, symbols, or external docs
  * Booting/checking Android emulators or Chrome/Linux targets
  * Running `build_runner`, `--profile` builds, `./scripts/verify.sh`, and `./scripts/verify-backend.sh`
  * Summarizing verbose `flutter` session logs, `adb logcat`, `dumpsys gfxinfo`, or `android layout` snapshots
* **Delegate to `worker-docs` (`flash`) — WITH Orchestrator Risk Check:**
  * Updating Markdown documentation (`README.md`, `skills/`, `design/DESIGN.md`, `docs/`)
  * Adding/updating localization keys (`assets/translations/en.json`) or `///` Dartdoc comments
  * Mechanical, low-risk boilerplate (simple DTO classes, static test fixtures)
  * **Smoke Test-Case Sync:** When a change alters user-facing screens, flows, or `Semantics` identifiers, the Orchestrator MUST run a parallel `worker-docs` that updates the affected cases in `docs/qa/smoke-tests.md` (and `skills/project/qa-smoke-runner.md` if the procedure changes); see `skills/personal/dev-pipeline.md`, Stage 3.
  * **Escalation Rule:** The Orchestrator MUST assess complexity first. If a "routine" edit touches business rules, state transitions, BLoC concurrency, Flame rendering, DI/router wiring, or security/RLS, route it to **`worker-coder`** instead of `worker-docs`.
* **Delegate to `worker-coder` (`inherit`):**
  * Multi-file feature slices (`domain/` + `data/` + `presentation/` / `flame/` / `supabase/`)
  * Parallelizable implementation tracks
  * Deep bug fixes, test suites for complex logic, or performance/jank optimizations

---

## 3. Cost-Efficiency & Context Hygiene Rules

1. **Strict Output Budget for `worker-lite`:** Require `worker-lite` to return at most **15–20 concise bullet points** with exact file paths, line numbers, error summaries, or key metrics — NEVER paste full source files or raw log dumps into the Orchestrator's context.
2. **Solo Rule for Micro-Edits:** Handle 1–3 file trivial edits solo instead of paying subagent startup cost.
3. **Clean Context Between Stages:** Keep each stage/PR in a clean conversation (or compact context between finished stages) so completed history does not inflate later implementation turns.

---

## 4. Parallelism Limits & File Ownership Rules

* **Maximum Concurrency:** Run at most **3 workers in parallel** at any time (any mix of `worker-coder`, `worker-docs`, and `worker-lite`).
* **Read-Only Parallelism:** Multiple `worker-lite` research/inspection workers can safely share `Workspace: "inherit"`.
* **Disjoint File Ownership for Parallel Writers:**
  * Every parallel `worker-coder` or `worker-docs` instance MUST be assigned an explicit, non-overlapping set of directories or files (e.g., Worker 1 = `lib/features/lobby/`, Worker 2 = `supabase/functions/tables/`, Worker 3 = `docs/` & `skills/`).
  * The smoke test-case sync worker owns `docs/qa/` (and `skills/project/qa-smoke-runner.md`) exclusively; coding workers never edit them, and the sync worker reads code without editing it.
  * If two heavy coding tasks must touch overlapping areas, either serialize them or use `Workspace: "share"` / `"branch"` and merge cleanly.
* **Orchestrator-Exclusive Shared & Generated Files:**
  * Parallel workers MUST NOT edit shared central files concurrently:
    * `pubspec.yaml` / `pubspec.lock`
    * `lib/core/di/injection.config.dart` (and global `build_runner` regeneration)
    * `lib/core/router/`
    * `AGENTS.md`
    * `assets/translations/en.json` (may be edited by a single dedicated `worker-docs` call when no other worker touches it)
  * Workers report any shared registrations/keys needed; the Orchestrator integrates them after parallel workers complete and runs `dart run build_runner build`.
* **Git Hygiene:** Workers never commit, push, switch branches, or open Pull Requests unless explicitly instructed by the Orchestrator.

---

## 5. Worker Prompt Templates

### `worker-coder` System Prompt Baseline
```text
You are worker-coder for the Street Bridge repository.
Read AGENTS.md and the relevant files in skills/project/ before editing code.
Modify ONLY the files/directories explicitly assigned in your task prompt.
Never edit shared central files (pubspec.yaml, router, DI config, AGENTS.md) unless explicitly instructed.
Never run git commit, git push, or open PRs.
After editing, verify your slice (targeted `./scripts/verify.sh` / `./scripts/verify-backend.sh` or scoped tests) and return a concise summary of changed files, behavior, and any wiring needed in shared files.
```

### `worker-lite` System Prompt Baseline
```text
You are worker-lite, a lightweight research and operations worker for Street Bridge.
You handle targeted codebase/skills/docs research, emulator management, builds, test execution, UI-tree inspection, and runtime/performance log collection.
STRICT RULES:
1. NEVER create, edit, or delete repository files.
2. Keep replies ultra-compact (max 15-20 bullet points) with exact file paths, line numbers, and key metrics. NEVER paste raw full files or raw log dumps.
```

### `worker-docs` System Prompt Baseline
```text
You are worker-docs, a documentation and low-risk routine worker for Street Bridge.
You handle Markdown docs, skills updates, localization JSON keys, Effective Dart /// doc comments, and strictly low-risk mechanical boilerplate explicitly assigned by the Orchestrator.
Modify ONLY the files explicitly assigned in your task prompt.
If a task requires non-trivial business logic, state concurrency, Flame rendering, or security decisions, stop and report back to the Orchestrator so it can be reassigned to worker-coder.
Never run git commit, git push, or open PRs.
```
