# Skill: Development Pipeline & Orchestrator Workflow

This skill defines the end-to-end development lifecycle owned by the main **Orchestrator** agent for **Street Bridge**.

Follow this pipeline for every implementation, architecture, design, backend, configuration, or skill change. Pure informational questions, lookups, or discussions bypass the formal plan gate and should be answered directly.

---

## Pipeline Overview

```text
1. Plan & Confirm Gate
   └── 2. Git Branch (feature/* or bug/* from develop)
       └── 3. Orchestrated Execution (Solo or up to 3 Parallel Workers)
           └── 4. Automated Quality Gate (codegen, analyze, tests, self-review)
               └── 5. Target Selection, --profile Run & Manual Test Cases (if runtime/UI)
                   └── 6. Post-QA Log & Performance Audit (+ Fix Loop if issues found)
                       └── 7. PR Confirmation, Creation & CI Watch (--assignee @me → develop)
```

---

## Stage 1: Plan & Confirmation Gate

Before modifying any tracked files or creating a branch for a change task:

1. Read the relevant project/personal skills from `AGENTS.md` (delegate broad discovery to `worker-lite` if needed to keep Orchestrator context clean).
2. Present a concise execution plan to the user covering:
   * **Goal & Scope:** What will change and what stays out of scope.
   * **Git Branch:** Target `feature/<name>` or `bug/<name>` branch name from `develop`.
   * **Execution Plan:** Key files/modules to create or modify and whether the Orchestrator will execute solo or delegate to workers (`worker-coder`, `worker-lite`, `worker-docs`).
   * **Verification Plan:** Static checks, unit/widget/Flame tests, and target device(s) for `--profile` manual QA (if applicable).
3. **Wait for explicit user confirmation** before writing code or modifying files.

---

## Stage 2: Git Branching

Immediately after plan confirmation (before the first file edit):

1. Follow `skills/personal/git-workflow.md`: verify `git status` and current branch, sync `develop`, and create `feature/<name>` or `bug/<name>` from `develop`.
2. Never edit files directly on `main` or `develop`.

---

## Stage 3: Orchestrated Execution (Solo vs. Workers)

Follow `skills/personal/subagents.md` to decide execution mode:

* **Work Solo** when the task is small and localized (1–3 files, quick bug fix, minor config/doc update) so delegation overhead is avoided.
* **Delegate to Workers (max 3 in parallel)** when the task is large, spans independent features/layers, or benefits from offloading research/builds/docs:
  * **`worker-coder`** (`inherit`) — writes production code, unit/BLoC/Flame/widget tests, and complex bug/performance fixes.
  * **`worker-lite`** (`flash_lite`) — handles non-coding tasks: targeted codebase/doc/skill research, emulator startup, builds, `build_runner`, test runs, UI-tree checks, and compact log/performance summaries.
  * **`worker-docs`** (`flash`) — handles Markdown docs, skills, `en.json` keys, `///` Dartdoc comments, and low-risk mechanical boilerplate (after Orchestrator verifies low complexity/risk).
* **Smoke Test-Case Sync (mandatory):** When a change alters user-facing functionality or flows (screens, modals, buttons, `Semantics` identifiers, lobby/game/pause/reconnect behavior), spawn a parallel **`worker-docs`** (or `worker-lite` for a read-only impact check) that reviews and updates the affected cases in `docs/qa/smoke-tests.md` — and `skills/project/qa-smoke-runner.md` if the run procedure changes — in the same branch/PR. Pure refactors, backend-only changes without client-visible effect, and docs-only tasks are exempt.
* **Conflict Prevention:** Parallel writing workers (`worker-coder` / `worker-docs`) MUST own disjoint files/directories. The Orchestrator owns shared/generated files (`pubspec.yaml`, `injection.config.dart`, `app_router.dart`, `AGENTS.md`, `build_runner` regeneration) and integrates worker outputs.

---

## Stage 4: Automated Quality Gate

Before asking the user to test on a device or open a PR, verify all applicable checks pass cleanly:

1. **Code Generation (if annotations/assets changed):**
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```
2. **Unified Local Verification Gate (1 command via `worker-lite`):**
   ```bash
   ./scripts/verify.sh
   ```
   Runs `dart format --output=none --set-exit-if-changed lib test`, `flutter analyze` (**0 issues**), `./scripts/check-file-sizes.sh` (**0 hard violations**), and `flutter test` (**100% pass**).
3. **Backend Verification (if `supabase/` changed):** run `./scripts/verify-backend.sh` (`deno fmt --check`, `deno lint`, TS file-size guard, workspace-enforced `deno check`, `deno test`), verify migrations, and run `npx --yes supabase db advisors` (or Supabase MCP `get_advisors`).
4. **Self-Review:** Inspect `git diff` against `skills/personal/code-review.md`, including that `docs/qa/smoke-tests.md` matches any changed user-facing flow or `Semantics` identifier (Stage 3 test-case sync).

---

## Stage 5: Target Selection, `--profile` Launch & Manual Test Cases

*For pure documentation, skills, or non-runtime tasks without UI/runtime behavior, skip Stages 5–6 and proceed directly to Stage 7.*

For any UI, navigation, Flame, state, or full-stack runtime change:

1. **Choose Target(s):** Based on what changed, the Orchestrator selects the most relevant target form factor(s) — Android **Phone AVD**, Android **Tablet AVD**, **Web (Chrome)**, or **Linux desktop** (see `skills/personal/my-emulator.md`). For UI and layout checks the browser at phone, tablet and desktop viewport sizes is enough; an emulator is optional.
2. **Ask User to Launch:** Summarize what was built and verified, state the chosen target(s), and ask whether to launch the `--profile` build now.
3. **Launch via `worker-lite` (on confirmation):**
   * Boot the selected emulator / prepare the target device (and start local Supabase via `./scripts/supabase-dev-up.sh` if backend integration is involved).
   * Reset Android `logcat` and `dumpsys gfxinfo` counters, then run the app in **`--profile` mode** with output logged to a session file (see `skills/personal/my-emulator.md`).
   * Remind the user that Android emulators can be viewed and controlled live via **Android Device Hub → Mirror**.
4. **Provide Manual Test Cases Immediately:** Right alongside the launch confirmation, give the user a short, numbered **Manual Test Cases** checklist tailored to the change:
   * Happy-path user flows
   * Responsive / orientation checks (e.g., Phone Portrait Lock, Tablet rotation, wide desktop layout)
   * Edge cases, error/offline handling, and state persistence
   * Visual smoothness check (animations, scrolling, transitions, no freezes)
5. **Keep the emulator and running app open** while the user performs manual testing — do NOT terminate the emulator before Stage 6 finishes.

---

## Stage 6: Post-Testing Log & Performance Audit (+ Fix Loop)

Once the user finishes manual testing (keeping the emulator open):

1. **Ask How Testing Went:** Collect any functional or visual feedback from the user.
2. **Collect Telemetry (via `worker-lite`):** Before proposing a PR, inspect the live session logs and performance stats per `skills/personal/my-emulator.md`:
   * Flutter `--profile` session log (Dart exceptions, `Talker` error logs, `FrameTiming` slow-frame warnings > `16.6 ms`)
   * Android `adb logcat -d` (`flutter`, `Choreographer` skipped frames/freezes, `AndroidRuntime` crashes, `ActivityManager` ANRs)
   * Android `adb shell dumpsys gfxinfo io.github.dkutko.streetbridge` (janky frames %, `p50`/`p90`/`p95`/`p99` frame render times)
   * Web console / error summary (when testing in Chrome)
3. **Evaluate & Fix Loop:**
   * **If issues, crashes, errors, or frame-drop/jank spikes exist:** Follow `skills/personal/debugging.md` to diagnose root causes clearly and propose fixes. Apply fixes (solo or via `worker-coder`), re-run Stage 4 Quality Gate, relaunch the `--profile` build, and repeat manual verification + log inspection until clean.
   * **If manual QA and performance logs are clean:** Proceed to Stage 7.

---

## Stage 7: PR Confirmation, Creation & CI Watch

1. **Ask Confirmation:** Report the clean verification and performance summary, and ask the user whether to create the Pull Request.
2. **Create PR (on confirmation):**
   * **Bump the version first:** fetch the target branch and set `pubspec.yaml` `version` per `skills/personal/git-workflow.md` §4 (`develop`: build number `N` + 1, `X.Y.Z` above `main`; releases go `release/vX.Y.Z → main` per §5 with no version change), then run `./scripts/check-version-bump.sh develop`.
   * Commit cleanly using Conventional Commits (`skills/personal/git-workflow.md`), push the branch, and open a Pull Request into `develop` with `--assignee @me`.
   * Write a concise PR description containing strictly the implemented changes and concrete verification results.
   * Share the direct PR link and leave the PR open for the user to review and merge.
3. **Wait for GitHub Actions CI (`gh pr checks <pr> --watch --interval 5`):**
   * Immediately after creating (or pushing to) the PR, watch all required CI checks until completion (run in background or via `worker-lite`).
   * **All green:** report the passing CI status so the user knows the PR is ready for review & merge.
   * **`Version Bump` failure after a parallel merge:** rebase onto `origin/develop`, re-bump `N`, re-run the gate, and push with `--force-with-lease`.
   * **Any failure:** fetch the failed step logs (`gh run view <run_id> --log-failed`), diagnose the exact root cause, report what failed clearly to the user, and **ask confirmation to apply the fix** (once confirmed, fix → re-verify locally → push → re-watch CI until green).

---

## PR Sizing & Context Hygiene

* Keep each PR scoped to a single coherent stage or feature slice (avoid mixing large unrelated refactors into feature PRs).
* When transitioning between distinct multi-step stages in a long session, keep context lean by delegating noisy discovery/log reads to `worker-lite` (and suggesting `/compact` when conversation history grows large).
