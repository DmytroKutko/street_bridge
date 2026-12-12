# Skill: Dependency Maintenance & Safe Upgrades

This skill defines the routine procedure for auditing, evaluating, and safely upgrading Dart/Flutter packages (`pubspec.yaml`) and Supabase Edge Function dependencies (`supabase/functions/deno.json`, `supabase/functions/*/deno.json`) in **Street Bridge**.

Read this skill before upgrading dependencies, resolving package conflicts, or performing scheduled maintenance.

---

## 1. Guiding Principles

* **Never blindly run mass major upgrades** without inspecting changelogs and breaking changes first.
* **Keep `pubspec.yaml` dependencies sorted alphabetically** (enforced by `very_good_analysis`'s `sort_pub_dependencies` rule).
* **Always commit updated lockfiles** (`pubspec.lock` and any Deno lockfiles) so builds remain reproducible across Android, iOS, Web, and Linux.
* **Isolate dependency upgrades** in a dedicated `feature/*` or `bug/*` branch from `develop` — never mix large dependency upgrades into unrelated gameplay or UI feature PRs.

---

## 2. Audit Procedure

1. Check outdated Dart/Flutter dependencies:
   ```bash
   flutter --version
   flutter pub outdated
   ```
2. Group candidate upgrades by risk level:
   * **Low risk (patch / minor):** bug fixes and backward-compatible additions — can be upgraded together in one batch.
   * **Medium risk (codegen & analyzer ecosystem):** `build_runner`, `freezed`, `json_serializable`, `injectable_generator`, `drift_dev`, `envied_generator`, `flutter_gen_runner`, `very_good_analysis`, `bloc_lint` — upgrade together carefully because they share `analyzer` / `source_gen` / `build` constraints.
   * **High risk (major versions & native plugins):** `flame*`, `flutter_bloc`, `go_router`, `firebase_*`, `supabase_flutter`, `drift`, `rive`, `lottie` — review official changelogs and migration guides before bumping.
3. Check Supabase CLI & Edge Function imports:
   * Check `supabase/functions/deno.json` (workspace root & `supabase/functions/deno.lock`) and each `supabase/functions/*/deno.json` for pinned JSR/npm versions (`@supabase/functions-js`, `@supabase/server`, `@supabase/supabase-js`, `@hono/hono`, `zod`, `@std/assert`).
   * Check local Supabase CLI version (`npx --yes supabase --version`) and scan `https://supabase.com/changelog.md` for breaking changes before updating `supabase/config.jsonc` or Edge Function dependencies.

---

## 3. Safe Upgrade Execution Steps

1. Start from an up-to-date `develop` branch and create a dedicated working branch (e.g., `feature/deps-upgrade-YYYY-MM`).
2. Update targeted package versions in `pubspec.yaml` (prefer `flutter pub upgrade` for compatible updates, or explicit `flutter pub add <pkg>` / `flutter pub upgrade --major-versions <pkg>` for intentional major bumps).
3. Run the **full mandatory verification pipeline**:
   ```bash
   flutter pub get
   dart run build_runner build --delete-conflicting-outputs
   ./scripts/verify.sh
   # If supabase/ or Deno dependencies changed:
   ./scripts/verify-backend.sh
   ```
4. If new lint rules from `very_good_analysis` or `bloc_lint` trigger warnings:
   * Evaluate whether the rule improves code quality (apply `dart fix --apply` or fix code).
   * If a newly introduced experimental rule conflicts with repository conventions (e.g., `unnecessary_type_name_in_constructor`), document and explicitly configure it in `analysis_options.yaml`.
5. For native-heavy upgrades (`firebase_*`, `supabase_flutter`, `flutter_secure_storage`, `rive`, `drift_flutter`), also verify target builds as applicable:
   ```bash
   flutter build web -t lib/main_prod.dart
   flutter build linux -t lib/main_dev.dart
   ```
6. Review `git diff pubspec.yaml pubspec.lock` for unexpected downgrades or newly introduced incompatible transitive dependencies before committing.

---

## 4. Compatibility Watchlist for Street Bridge

Pay special attention to these cross-cutting constraints on every upgrade:

* **Web & Linux compatibility:** Verify `firebase_crashlytics` remains guarded by `!kIsWeb`, `drift_flutter` still resolves cleanly, and `cached_network_image` / `flutter_secure_storage` do not break Web or Linux compilation.
* **Flame bridge lockstep:** Keep `flame`, `flame_bloc`, `flame_audio`, `flame_svg`, `flame_lottie`, `flame_rive`, and `flame_test` compatible with each other (and with `rive` / `lottie` / `flutter_svg`).
* **Firebase BoM alignment:** Upgrade `firebase_core`, `firebase_auth`, `firebase_analytics`, and `firebase_crashlytics` together in the same commit so native platform SDK versions stay aligned.
