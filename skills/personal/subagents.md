# Skill: Subagent Orchestration & Worker Roles

This skill defines how the main **Orchestrator** agent delegates work to specialized subagent workers while keeping execution fast, conflict-free, and token-efficient.

Read this skill alongside `skills/personal/dev-pipeline.md` before spawning subagents.

---

## 1. Roles & Model Mapping

| Role | Subagent Setup | Model Setting | Write Access | Primary Scope |
| --- | --- | --- | --- | --- |
| **Orchestrator** | Main conversation agent | Flagship reasoning model (High effort) | Full | Planning, user gates, Git branching/PRs, task decomposition, shared/generated files, final review & performance sign-off |
| **`worker-coder`** | `define_subagent` (`EnableWriteTools: true`) | `Model: "inherit"` (inherits Orchestrator's flagship model & effort) | Assigned source & test files only | Feature implementation, unit/BLoC/Flame/widget tests, complex refactors, fixing crashes/jank found in profile logs |
| **`worker-lite`** | `define_subagent` (`EnableWriteTools: true` for shell/CLI ops, strict no-code-edit system prompt) or `research` (for pure read-only lookups) | `Model: "flash_lite"` (default) or `"flash"` (broader synthesis) | Shell/CLI only — **NEVER edits source code** | Codebase/docs/skills research, booting emulators, running `build_runner` / `--profile` builds / tests, UI-tree inspection, collecting `logcat` & `dumpsys gfxinfo` logs |

> **Why `Model: "inherit"` and `"flash_lite"`?**
> `invoke_subagent` selects models via tiers (`inherit`, `pro`, `flash`, `flash_lite`). Using `inherit` ensures `worker-coder` always runs at the Orchestrator's exact high-reasoning tier, while `flash_lite` (or `flash`) keeps `worker-lite` fast and lightweight for research and routine CLI operations.

---

## 2. Solo vs. Delegation Decision Rules

Do **not** spawn subagents reflexively — choose the lightest path that maximizes speed and quality:

* **Execute Solo (Orchestrator directly):**
  * Small, localized changes touching 1–3 files
  * Quick one-file bug fixes, small config tweaks, or minor skill/doc edits
  * Tasks where serial context matters more than parallelism
* **Delegate to `worker-lite`:**
  * Surveying multiple files, skills, package APIs, or external documentation without cluttering Orchestrator context
  * Checking/starting/stopping Android emulators or preparing Chrome/Linux targets
  * Running `build_runner`, `--profile` builds, `flutter analyze`, `flutter test`
  * Capturing and summarizing `flutter` session logs, `adb logcat`, `dumpsys gfxinfo`, or `android layout` snapshots
* **Delegate to `worker-coder`:**
  * Multi-file feature slices (e.g., full `domain/` + `data/` + `presentation/` slice of a feature)
  * Parallelizable implementation tracks (e.g., Flutter UI + Supabase Edge Function + test suite)
  * Deep bug fixes or frame-drop/jank optimizations diagnosed from profile logs

---

## 3. Parallelism Limits & File Ownership Rules

* **Maximum Concurrency:** Run at most **3 workers in parallel** at any time (any mix of `worker-coder` and `worker-lite`).
* **Read-Only Parallelism:** Multiple `worker-lite` research/inspection workers can safely share `Workspace: "inherit"`.
* **Disjoint File Ownership for Parallel Coders:**
  * Every parallel `worker-coder` MUST be assigned an explicit, non-overlapping set of directories or files in its prompt (for example: Worker 1 owns `lib/features/lobby/`, Worker 2 owns `lib/features/history/`, Worker 3 owns `supabase/functions/tables/`).
  * If two heavy coding tasks must touch overlapping areas, either serialize them or use `Workspace: "share"` / `"branch"` and merge cleanly.
* **Orchestrator-Exclusive Shared & Generated Files:**
  * Parallel `worker-coder` instances MUST NOT edit shared central files concurrently:
    * `pubspec.yaml` / `pubspec.lock`
    * `lib/core/di/injection.config.dart` (and global `build_runner` regeneration)
    * `lib/core/router/`
    * `assets/translations/en.json`
    * `AGENTS.md`
  * Workers report the entries/registrations needed; the Orchestrator integrates them once all parallel workers finish and runs `dart run build_runner build`.
* **Git Hygiene:** Workers never commit, push, switch branches, or open Pull Requests unless explicitly instructed by the Orchestrator.

---

## 4. Worker Prompt Templates

### `worker-coder` System Prompt Baseline
```text
You are worker-coder for the Street Bridge repository.
Read AGENTS.md and the relevant files in skills/project/ before editing code.
Modify ONLY the files/directories explicitly assigned in your task prompt.
Never edit shared central files (pubspec.yaml, router, DI config, translations, AGENTS.md) unless explicitly instructed.
Never run git commit, git push, or open PRs.
After editing, verify your slice (targeted flutter analyze / flutter test) and return a concise summary of changed files, behavior, and any wiring needed in shared files.
```

### `worker-lite` System Prompt Baseline
```text
You are worker-lite, a lightweight research and operations worker for Street Bridge.
You handle codebase/skill/docs research, emulator management, builds, test execution, UI-tree inspection, and runtime/performance log collection.
STRICT RULE: NEVER create, edit, or delete repository source files.
Return concise, structured facts, command outputs, metrics, and file path references back to the Orchestrator.
```
