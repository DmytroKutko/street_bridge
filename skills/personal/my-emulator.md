# Skill: Target Devices, Android Emulators & Profile Performance Checks

This skill defines how the Orchestrator (via `worker-lite`) chooses target devices, launches **Street Bridge** in **`--profile` mode**, supports manual testing through **Android Device Hub**, and collects runtime & performance telemetry before opening a Pull Request.

Read this skill before launching emulators, running `--profile` builds, or auditing runtime logs.

---

## 1. Dynamic Target Selection

The Orchestrator selects the appropriate target device(s) based on the feature under test rather than locking to a single emulator:

| Target | Form Factor / Breakpoint | When to Choose |
| --- | --- | --- |
| **Android Phone AVD** | `< 600 px` (`390 × 844`, Portrait-Locked) | Default mobile QA, portrait lock verification, touch ergonomics, Splash/Main Menu/Lobby, mobile Game Table |
| **Android Tablet AVD** | `600–1280 px` (Portrait & Landscape) | Responsive tablet layouts, orientation changes, multi-player Game Table layout |
| **Web (Chrome)** | `> 1024 px` (`1440 × 900` wide desktop) | Desktop responsive layout, mouse hover/click input, Web CORS & `!kIsWeb` safety checks |
| **Linux Desktop** | Wide desktop native window | Fast local native desktop sanity checks when applicable |

---

## 2. Discovering & Starting Emulators (`android` CLI + `adb` + Device Hub)

Always check running devices first to avoid starting an AVD that is already online:

```bash
adb devices
android emulator list
flutter devices
```

### Starting an Offline AVD
1. Pick the matching Phone or Tablet AVD name from `android emulator list`.
2. Start the emulator and wait for full Android boot:
   ```bash
   android emulator start <avd_name>
   adb -s <serial> wait-for-device shell 'while [ -z "$(getprop sys.boot_completed)" ]; do sleep 1; done'
   ```
3. Inform the user that they can open the **Android Device Hub** pane in Antigravity and click **Mirror** on the online emulator to view and interact with the screen live.

### Local Supabase Host Mapping
When testing `dev` flavor features connected to local Docker Supabase (`./scripts/supabase-dev-up.sh`):
* **Web (Chrome) / Linux:** `http://127.0.0.1:54321`
* **Android Emulator:** `http://10.0.2.2:54321` (or configure reverse port forwarding with `adb -s <serial> reverse tcp:54321 tcp:54321` so `127.0.0.1:54321` works seamlessly inside the emulator without changing `.env.dev`).

---

## 3. Running in `--profile` Mode with Session Logging

Street Bridge manual verification runs in **`--profile` mode** so performance, frame smoothness, and runtime behavior reflect near-release execution rather than debug JIT overhead.

> **Important Flutter Behavior:** `--profile` mode disables Hot Reload (`r`) and Hot Restart (`R`) by design. Keep the emulator open while the user tests; if a fix is needed, apply the fix and relaunch a fresh `--profile` build.

### Android Emulator `--profile` Launch
1. Clear prior log buffers and reset Android frame statistics so telemetry covers only the current test session:
   ```bash
   adb -s <serial> logcat -c
   adb -s <serial> shell dumpsys gfxinfo io.github.dkutko.streetbridge reset
   ```
2. Launch Flutter in `--profile` mode (backgrounded as a running task) and tee stdout/stderr to a session log file:
   ```bash
   flutter run --profile -d <serial> -t lib/main_dev.dart --dart-define-from-file=.env.dev 2>&1 | tee /tmp/street_bridge_profile.log
   ```
   *(If a specific emulator image rejects `--profile`, fall back to `--debug` only for visual/functional QA while explicitly warning the user that frame-timing numbers are from debug mode, and verify `--profile` on a supported emulator, physical device, or Chrome.)*

### Web (Chrome) `--profile` Launch
```bash
flutter run --profile -d chrome -t lib/main_dev.dart --dart-define-from-file=.env.dev 2>&1 | tee /tmp/street_bridge_profile_web.log
```

### Linux Desktop `--profile` Launch
```bash
flutter run --profile -d linux -t lib/main_dev.dart --dart-define-from-file=.env.dev 2>&1 | tee /tmp/street_bridge_profile_linux.log
```

---

## 4. Post-QA Log & Performance Inspection (Before PR)

Do **not** kill the emulator when the user finishes manual testing. While the session is still open, `worker-lite` collects all three telemetry sources and reports a concise summary to the Orchestrator:

### 4.1 Flutter Session Log
Inspect `/tmp/street_bridge_profile.log` (or the Web/Linux log) for:
* Unhandled Dart exceptions, stack traces, assertion/state errors
* `Talker` error/critical logs
* `FrameTiming` slow-frame warnings (`> 16.6 ms` UI or raster time)

### 4.2 Android `logcat` (Crashes, Freezes, ANRs)
```bash
adb -s <serial> logcat -d -v time | grep -E "flutter|Choreographer|AndroidRuntime|FATAL|ANR|ActivityManager" | tail -n 200
```

### 4.3 Android Graphics & Frame Timing (`dumpsys gfxinfo`)
```bash
adb -s <serial> shell dumpsys gfxinfo io.github.dkutko.streetbridge
```
Extract and summarize:
* `Total frames rendered`
* `Janky frames` (count and percentage)
* `50th`, `90th`, `95th`, and `99th percentile` frame render times (ms)

### 4.4 Performance & Stability Thresholds
Flag for immediate investigation/fix (delegate to `worker-coder` if non-trivial) before creating a PR if any of the following occur:
* **Any** unhandled Dart exception, native crash (`FATAL EXCEPTION`), or ANR
* Repeated `Choreographer: Skipped N frames` warnings during normal interaction
* `Janky frames` consistently above **5%** during steady UI/gameplay interaction, or `95th`/`99th percentile` render times persistently exceeding **16.6 ms** (60 Hz frame budget) without an obvious one-off cold-start cause

---

## 5. UI-Tree & Visual Inspection (Without Coordinate Guessing)

When the agent needs to inspect or verify live UI structure on an Android emulator:

1. **Prefer UI-Tree Inspection first (`android layout`):**
   ```bash
   android layout --device <serial> --pretty
   ```
   Verify expected `Semantics` identifiers, visible text, bounds, and interactive states.
2. **Use Screenshots when inspecting Flame canvas or custom rendering (`android screen`):**
   ```bash
   android screen capture --device <serial> --output /tmp/street_bridge_screen.png
   ```
   Use `--annotate` only when visually resolving custom canvas regions via `android screen resolve`.
