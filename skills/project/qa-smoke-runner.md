# Skill: QA Smoke Runner (AI Agent on Web + Android)

This skill defines how an AI agent runs the **Street Bridge** smoke suite in [`docs/qa/smoke-tests.md`](../../docs/qa/smoke-tests.md) with **A = host on Web (Chrome)** and **B = guest on the Android Phone AVD**, by reading and driving the **UI tree** (`Semantics` identifiers: Android `resource-id`, Web `flt-semantics-identifier`), then reports `Passed / Failed` per case.

Read alongside `skills/personal/my-emulator.md` (targets, `--profile` launch, telemetry) and `skills/personal/debugging.md` (failure triage).

---

## 1. Rules

* **UI tree only.** Locate and tap controls by `Semantics` identifier, falling back to visible text only where a case marks a step *(text)*. No Appium, no Flutter Driver, no screenshot-guessed positions; Android taps use the center of the node's bounds from the UI tree.
* **Screenshots are evidence, not input.** Capture one for every failed expectation (and for Flame-canvas states that have no tree nodes), but never derive tap coordinates from them.
* **Canvas gap.** Flame cards/deck have no `Semantics` nodes; steps marked *(Manual, optional)* are reported as `Skipped (manual)` unless the user performs them.
* **Ask before launching.** Booting the emulator, starting local Supabase, and installing `--profile` builds need user confirmation (`skills/personal/dev-pipeline.md`, Stage 5).
* **Never edit code during a run.** Record failures first; fixes follow the triage flow in §6.

---

## 2. Tooling

### Android (B)

* **Tree:** `adb -s <serial> exec-out uiautomator dump /dev/tty`; parse nodes by `resource-id` (= `Semantics` identifier) and read `text` / `content-desc`, `enabled`, `checked`.
* **Tap:** `adb -s <serial> shell input tap <x> <y>` at the center of the node's tree `bounds` (bounds from the UI tree are allowed; screenshot-derived coordinates are not).
* **Type:** tap the input node, then `adb -s <serial> shell input text <digits>`.
* **Background:** `adb shell input keyevent KEYCODE_HOME`. **Foreground / launch:** `adb shell monkey -p io.github.dkutko.streetbridge -c android.intent.category.LAUNCHER 1`. **Cold relaunch:** `adb shell am force-stop io.github.dkutko.streetbridge`, then launch.
* **Logs:** `flutter run` exits when the app is force-stopped; use `adb logcat` afterwards. Screenshot evidence: `adb exec-out screencap -p`.
* **System biometric prompt (SMK-18):** enroll a fingerprint once in the emulator (Settings → Security → Fingerprint, or PIN first), then approve the prompt with `adb -e emu finger touch 1` (use `-s <serial>` when several emulators run). Cancel with `KEYCODE_BACK`. The prompt is a system window with no app `Semantics` nodes.
* **Gotcha:** if `uiautomator dump` is immediately `Killed`, a stale uiautomator2 agent (`app_process ... com.wetest.uia2.Main`) holds UiAutomation; kill that process.
* Replicant MCP (`ui-query`) returned 0 nodes in this setup; it is optional, not primary.

### Web (A, Flutter Web semantics in the agent's browser)

* **Enable semantics:** semantics are off until the hidden `flt-semantics-placeholder` element is clicked. Dispatch a DOM `click()` on it (it is off-screen, so a pointer click fails). Re-enable after every reload / navigation.
* **Read:** identifiers are the `flt-semantics-identifier` attribute (not in accessibility-tree names), labels are `aria-label`, disabled is `aria-disabled="true"`, toggles are `aria-checked`.
* **Tap:** DOM `click()` on `[flt-semantics-identifier="<id>"]` (Flutter routes it to the semantics tap action).
* **Type:** the identifier node is a container; click the inner `<input>` with a real pointer click (browser tool element ref) so it gets focus, then type with real key events. Setting `.value` from JS does not work.

**Enabled state:** assert disabled controls (`enabled=false` on Android, `aria-disabled="true"` on Web) instead of tapping and waiting.

---

## 3. Environment Setup (Web host + Android guest)

**A** (host) = Flutter Web `dev` profile build in the agent's browser. **B** (guest) = Android `Medium_Phone` AVD. Web keeps Realtime channels while hidden (no background pause), so all background / force-stop steps target B. `Medium_Tablet` (player C) is optional, for future 3-player cases. SFX may stay off; SMK-03 restores the original value.

1. **Local backend:** make sure Docker is running (after a reboot the Supabase CLI fails with a missing `docker.sock`), run `./scripts/supabase-dev-up.sh`, then serve Edge Functions in the background with `./scripts/supabase-dev-functions.sh` (keep both running for the whole suite).
2. **Emulator:** boot `Medium_Phone` (`flutter emulators --launch <id>`), wait for `sys.boot_completed = 1`, note the serial (`adb devices`).
3. **Port mapping:** `adb -s <serial> reverse tcp:54321 tcp:54321`.
4. **Telemetry reset (B):** `adb -s <serial> logcat -c` and `adb -s <serial> shell dumpsys gfxinfo io.github.dkutko.streetbridge reset`.
5. **Launch `--profile`** in the background, logging per device:
   ```bash
   # A (Web)
   flutter run --profile -d web-server --web-port 8080 --web-hostname 127.0.0.1 -t lib/main_dev.dart --dart-define-from-file=.env.dev 2>&1 | tee /tmp/street_bridge_smoke_A.log
   # B (Android)
   flutter run --profile -d <serial> -t lib/main_dev.dart --dart-define-from-file=.env.dev 2>&1 | tee /tmp/street_bridge_smoke_B.log
   ```
   Open `http://127.0.0.1:8080` in the agent's browser for A.
6. **Clean start for SMK-01 (creates new anonymous guests by design):** on A clear site data (delete all IndexedDB databases including `firebaseLocalStorageDb`, clear `localStorage`) and reload; on B run `adb -s <serial> shell pm clear io.github.dkutko.streetbridge` before launching.
7. **Account cases (SMK-13+):** the dev Firebase project must have the Email/Password provider enabled; use throwaway addresses (`smk-<n>+<ts>@example.com`) and record them in the report. Google / Apple cases (SMK-21) are `Skipped (not configured)` until the owner has set up the providers, SHA fingerprints and Apple Service ID; autofill (SMK-20) is `Skipped (manual)` without a password manager. Biometric steps run on Android only (hidden on Web/Linux).
8. Tell the user they can watch both (browser pane and the emulator window).

---

## 4. Running the Suite

1. Run cases **in index order** (`SMK-01` → `SMK-33`); each leaves the state the next one needs. To run a single case, first satisfy its Preconditions.
2. For each case:
   * Record `start` (`date +%s`), then execute every step on the named device (switch the tool target between the browser and the Android serial).
   * After each step, poll the tree for the Expected Result for up to **10 s** (or the window the case states: pause grace `15 s` → poll **25 s**; the overlay typically appears ~16–17 s after B is backgrounded or force-stopped).
   * Record `end`, the duration, and the verdict: `Passed`, `Failed` (first unmet expectation + evidence), `Blocked` (precondition not met because an earlier case failed), or `Skipped (manual)`.
3. **On failure:** capture a screenshot, a tree dump, and the last error lines of `adb logcat` / the browser console / `/tmp/street_bridge_smoke_<A|B>.log` for that device. Restore the precondition of the next case if possible (e.g. leave the table, relaunch); otherwise mark dependent cases `Blocked`.
4. **SMK-29 token outage:** stop only the Edge Functions server you started in §3 step 1 (stop its background task / send `SIGINT` to that `supabase functions serve` process), leaving the Supabase stack and both apps running; check with `docker ps` that the `supabase_edge_runtime_*` container is gone. Restart it in the background with `./scripts/supabase-dev-functions.sh` and wait for its "Serving functions" output before polling the UI. Read the log lines the case asks for from `/tmp/street_bridge_smoke_<A|B>.log` (or `adb logcat` on B). If the functions server cannot be restarted, mark SMK-29 `Failed` and restore it before any further run.
5. **SMK-11 loop guard:** stop the concurrent Draw/Pass loops after **120** turns or **10 min** without a Match Finished overlay and mark it `Failed`.
6. Keep the emulator and apps running after the suite for triage and the post-QA telemetry audit (`skills/personal/my-emulator.md` §4).

---

## 5. Report Format

Reply with a compact table followed by failure details:

```text
Smoke run — <date> — build <git short sha> — A: Web Chrome (127.0.0.1:8080), B: Medium_Phone (<serial>)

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
* **Teardown (only when the user is done):** stop the `flutter run` tasks, optionally stop the emulator, and leave local Supabase running unless asked (`./scripts/supabase-dev-down.sh`).
