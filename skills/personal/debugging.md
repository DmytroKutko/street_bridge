# Skill: Root-Cause Debugging & Triage Protocol

Use this protocol whenever investigating a bug, test failure, runtime crash, ANR, or performance jank discovered during development, CI, or `--profile` manual QA.

---

## 1. Strict Debugging Loop

1. **Reproduce Reliably:** Identify the exact sequence of actions, flavor (`dev` / `prod`), target platform (Phone AVD / Tablet AVD / Web / Linux), and state required to trigger the issue.
2. **Gather Hard Evidence First (via `worker-lite` if verbose):**
   * Flutter runtime / `--profile` session log (`/tmp/street_bridge_profile.log`) and `Talker` traces.
   * Android `adb logcat -d` (`flutter`, `Choreographer`, `AndroidRuntime`, `FATAL`, `ANR`) and `adb shell dumpsys gfxinfo io.github.dkutko.streetbridge`.
   * UI tree snapshot (`android layout --device <serial> --pretty`) when debugging hit targets, visibility, or layout overflow.
   * Supabase Edge Function logs or SQL/RLS advisor output when debugging backend/realtime issues.
3. **Isolate the Faulty Layer:** Narrow the failure to a single boundary before editing code:
   * Pure domain logic (`features/game/domain/rules/`, `UseCase`)
   * State & concurrency (`BLoC`, `bloc_concurrency` transformer, stream lifecycle)
   * Data & mapping (`DTO`, `DataSource`, `Repository`, Drift, ReactivePreferences, Supabase Realtime)
   * Rendering & layout (Flutter widget tree, responsive breakpoint, Flame `update`/`render` allocations)
4. **Write a Failing Regression Test First:** Whenever feasible, reproduce the bug in a deterministic `flutter_test`, `bloc_test`, `flame_test`, or Deno test before applying the fix.
5. **Apply the Minimal Root-Cause Fix:** Fix the underlying cause (delegate deep fixes to `worker-coder` when appropriate) without introducing unrelated refactors.
6. **Verify End-to-End:**
   * Run `./scripts/verify.sh` (and `./scripts/verify-backend.sh` if `supabase/` changed).
   * For runtime/jank bugs, relaunch in `--profile` mode and confirm both the symptom and `logcat` / `dumpsys gfxinfo` telemetry are clean.

---

## 2. Anti-Patterns (Never Do These)

* **No blind guess-and-retry edits** without reading the full stack trace, logs, or failing assertion first.
* **Never swallow errors** with empty `catch` blocks or broad `catch (e)` that hide root causes instead of mapping typed `AppException` → `Failure`.
* **Never silence lints or delete/skip tests** just to make a failing check turn green.
* **Never use `dart:isolate` `Isolate.run()` directly** to fix jank in cross-platform code — always route through `ComputeRunner` (`compute()`) so Flutter Web remains safe.
