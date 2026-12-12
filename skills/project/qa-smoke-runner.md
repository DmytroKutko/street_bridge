# Skill: QA Smoke Runner (AI Agent on Android Emulators)

This skill defines how an AI agent runs the **Street Bridge** smoke suite in [`docs/qa/smoke-tests.md`](../../docs/qa/smoke-tests.md) on Android emulators by reading and driving the **UI tree** (`Semantics` identifiers exposed as Android `resource-id`), then reports `Passed / Failed` per case.

Read alongside `skills/personal/my-emulator.md` (targets, `--profile` launch, telemetry) and `skills/personal/debugging.md` (failure triage).

---

## 1. Rules

* **UI tree only.** Locate and tap controls by `resource-id` (the `Semantics` identifier), falling back to visible text only where a case marks a step *(text)*. No Appium, no Flutter Driver, no coordinate-based taps, no screenshot-guessed positions.
* **Screenshots are evidence, not input.** Capture one for every failed expectation (and for Flame-canvas states that have no tree nodes), but never derive tap coordinates from them.
* **Canvas gap.** Flame cards/deck have no `Semantics` nodes; steps marked *(Manual, optional)* are reported as `Skipped (manual)` unless the user performs them.
* **Ask before launching.** Booting emulators, starting local Supabase, and installing `--profile` builds need user confirmation (`skills/personal/dev-pipeline.md`, Stage 5).
* **Never edit code during a run.** Record failures first; fixes follow the triage flow in §6.

---

## 2. Tooling

Preferred: **Replicant MCP** (`adb-device`, `emulator-device`, `adb-app`, `adb-shell`, `adb-logcat`, `ui-query`, `ui-action`, `ui-capture`).

| Need | Tool call |
| --- | --- |
| Pick the device for the next steps | `adb-device` `select` with `deviceId` (e.g. `emulator-5554`) — UI tools act on the selected device only, so re-select on every A ↔ B switch |
| Find / assert a control | `ui-query` `find` with `selector.resourceId` (or `selector.text` for *(text)* steps) |
| Read the whole screen | `ui-query` `dump` (`compact: true`, `maxTier: 3` to avoid visual fallback payloads) |
| Tap | `ui-action` `tap` with `selector.resourceId` |
| Type digits | tap the input, then `ui-action` `input` with `text` |
| Background / foreground | `adb-shell` `input keyevent KEYCODE_HOME` / `adb-app` `launch` |
| Force-stop / cold relaunch | `adb-app` `stop` then `adb-app` `launch` (`packageName: io.github.dkutko.streetbridge`) |
| Evidence | `ui-capture` `screenshot`; `adb-logcat` (`package`, `level: error`) |

Fallback without Replicant: `android layout --device <serial> --pretty` for the tree and `adb -s <serial> shell input` / `am` commands, still targeting nodes by `resource-id` bounds from the tree (never from screenshots).

**Enabled state:** a disabled `PixelButton` reports `enabled=false` in the tree; assert it instead of tapping and waiting.

---

## 3. Environment Setup (two players)

**Default strategy: two AVDs** — **A** (host) = `Medium_Phone`, **B** (guest) = `Medium_Tablet`. Both are driven through the same UI-tree tooling. *(Fallback when only one AVD can run: B on Web Chrome via `flutter run -d chrome`, driven through the browser accessibility tree; note in the report which cases ran on Web.)*

1. **Local backend:** `./scripts/supabase-dev-up.sh`, then serve Edge Functions in the background with `./scripts/supabase-dev-functions.sh` (keep both running for the whole suite).
2. **Emulators:** boot `Medium_Phone` and `Medium_Tablet` (`emulator-device` `start`, or `flutter emulators --launch <id>`), wait for `sys.boot_completed = 1`, and note the serials (`adb devices`).
3. **Port mapping:** on each serial run `adb -s <serial> reverse tcp:54321 tcp:54321`.
4. **Telemetry reset:** `adb -s <serial> logcat -c` and `adb -s <serial> shell dumpsys gfxinfo io.github.dkutko.streetbridge reset` on each serial.
5. **Install & launch `--profile`** on each serial in the background, logging per device:
   ```bash
   flutter run --profile -d <serial> -t lib/main_dev.dart --dart-define-from-file=.env.dev 2>&1 | tee /tmp/street_bridge_smoke_<A|B>.log
   ```
6. **Clean start for SMK-01:** `adb-app` `clear-data` on both devices before the first launch (this creates new anonymous guests by design).
7. Tell the user they can watch both emulators live (Android Device Hub → Mirror, or the emulator windows).

---

## 4. Running the Suite

1. Run cases **in index order** (`SMK-01` → `SMK-12`); each leaves the state the next one needs. To run a single case, first satisfy its Preconditions.
2. For each case:
   * Record `start` (`date +%s`), then execute every step on the named device (re-`select` the device on each switch).
   * After each step, poll the tree for the Expected Result for up to **10 s** (or the window the case states: pause grace `15 s` → poll **25 s**).
   * Record `end`, the duration, and the verdict: `Passed`, `Failed` (first unmet expectation + evidence), `Blocked` (precondition not met because an earlier case failed), or `Skipped (manual)`.
3. **On failure:** capture a screenshot, a `ui-query dump`, and the last error lines of `adb-logcat` / `/tmp/street_bridge_smoke_<A|B>.log` for that device. Restore the precondition of the next case if possible (e.g. leave the table, relaunch); otherwise mark dependent cases `Blocked`.
4. **SMK-11 loop guard:** stop the Draw/Pass loop after **120** turns or **10 min** without a Match Finished overlay and mark it `Failed`.
5. Keep the emulators and apps running after the suite for triage and the post-QA telemetry audit (`skills/personal/my-emulator.md` §4).

---

## 5. Report Format

Reply with a compact table followed by failure details:

```text
Smoke run — <date> — build <git short sha> — A: Medium_Phone (<serial>), B: Medium_Tablet (<serial>)

| ID     | Title                          | Result  | Duration |
| ------ | ------------------------------ | ------- | -------- |
| SMK-01 | Cold launch creates a guest    | Passed  | 0:42     |
| SMK-07 | Background → pause → resume    | Failed  | 1:10     |
| ...    |                                |         |          |

Total: 10 Passed / 1 Failed / 1 Blocked / 0 Skipped — 24:35

Failures:
- SMK-07 step 5 — expected Paused overlay gone on A; overlay still shown after 10 s.
  Evidence: /tmp/smk07_A.png, logcat: "<one-line error>"
```

Then list noteworthy telemetry (crashes, ANRs, Talker errors, janky-frame %) per device, and end with:
**"Want me to investigate the failed cases (`skills/personal/debugging.md`)?"**

---

## 6. After the Run

* **Failures:** on the user's yes, triage each with `skills/personal/debugging.md` (reproduce → evidence → isolate layer → regression test → minimal fix). Small fixes land in the current branch; larger ones are proposed as a separate `bug/*` branch.
* **Test-case sync:** any fix or feature change that alters a screen, button, `Semantics` identifier, or lobby/game flow must update the affected cases in `docs/qa/smoke-tests.md` (and this skill if the procedure changes) in the same branch/PR — the Orchestrator assigns this to a parallel `worker-docs` (`skills/personal/subagents.md`).
* **Re-run:** after fixes, re-run the failed cases plus any case whose Preconditions depend on them.
* **Teardown (only when the user is done):** stop the `flutter run` tasks, optionally stop the emulators, and leave local Supabase running unless asked (`./scripts/supabase-dev-down.sh`).
