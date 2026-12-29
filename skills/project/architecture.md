# Skill: Flutter Clean Architecture & Client Conventions

Authoritative client-side rules for **Street Bridge** (`lib/`). Read before creating or modifying Dart/Flutter code. For test patterns and mocking, read `skills/project/testing.md`.

---

## 1. Layer Boundaries (`presentation ──▶ domain ◀── data`)

* **`domain`** is pure Dart — NEVER imports Flutter, Flame, Drift, Supabase, Firebase, or `json_annotation`.
* **`data`** implements `domain` repositories, maps DTOs ↔ entities, and owns all external I/O (Supabase, Firebase, Drift, `ReactivePreferences`, `FlutterSecureStorage`).
* **`presentation`** owns UI (`screens`, `widgets`, `flame`) and BLoCs. Calls `domain` UseCases only — NEVER Data Sources or Repositories directly.
* **`analytics`** (per feature) defines typed feature events and delegates to `core/analytics/`. BLoCs call it after an action succeeded; never pass personal data. Event table and rules: [`docs/analytics.md`](../../docs/analytics.md).

---

## 2. Directory Structure

```text
lib/
├── main.dart / main_dev.dart / main_prod.dart   # Flavor entrypoints (main delegates to dev)
├── bootstrap.dart / app.dart                    # Init + root MaterialApp / GoRouter / Responsive / i18n
├── core/
│   ├── analytics/        # AnalyticsService interface & Firebase Analytics impl
│   ├── concurrency/      # ComputeRunner (Web-safe isolate wrapper over compute())
│   ├── config/           # AppFlavor, AppConfig (--dart-define-from-file)
│   ├── crash/            # CrashReportingService (Crashlytics / no-op), Talker forwarding & sanitizer
│   ├── di/               # get_it + injectable setup & @module registrations
│   ├── error/            # Failure (Equatable / sealed) & AppException hierarchy
│   ├── logging/          # Talker logger, TalkerBlocObserver & FrameTiming monitor
│   ├── network/          # ConnectivityService & realtime/network helpers
│   ├── responsive/       # Breakpoints & wrappers over responsive_framework / responsive_builder
│   ├── router/           # GoRouter config & typed route constants
│   ├── storage/          # Drift AppDatabase, ReactivePreferences, FlutterSecureStorage
│   ├── theme/            # AppTheme, AppThemeMode, colors, typography, spacing & pixel borders
│   ├── usecases/         # Base UseCase, SyncUseCase, StreamUseCase & NoParams
│   └── widgets/          # Universal shared widgets (App*Widget)
└── features/<feature_name>/
    ├── analytics/        # <feature>_analytics.dart
    ├── data/
    │   ├── datasources/  # <name>_{remote,local}_data_source.dart (interface + impl)
    │   ├── dtos/         # <name>_dto.dart (@JsonSerializable + toEntity/fromEntity)
    │   └── repositories/ # <name>_repository_impl.dart (@LazySingleton(as: ...Repository))
    ├── domain/
    │   ├── entities/     # <name>.dart (@freezed / sealed)
    │   ├── repositories/ # <name>_repository.dart (abstract interface)
    │   ├── rules/        # (features/game/) Pure Dart Street Bridge rules engine
    │   └── usecases/     # <verb>_<noun>_use_case.dart (single file: interface + impl + Params)
    └── presentation/
        ├── bloc/         # <feature>_{bloc,event,state}.dart
        ├── screens/      # <name>_screen.dart (<Name>Screen)
        ├── widgets/      # <name>_widget.dart (<Name>Widget)
        └── flame/        # (features/game/) FlameGame, World, Components, Effects, Overlays
```

---

## 3. UI Decomposition & File Size Standards

* **Widgets Over Helper Methods (Mandatory):** NEVER extract UI into methods returning `Widget` (`Widget _buildHeader()`). Always extract into dedicated `const` `StatelessWidget` classes (private `_SectionName` if tiny and single-use, or `<name>_widget.dart` in `presentation/widgets/` once reused or growing).
* **Size & Nesting Thresholds** (enforced via `./scripts/check-file-sizes.sh`):
  * `build()` method: target `<= 60` lines; hard split trigger `> 80` lines or nesting `> 6` levels.
  * UI files (`*_screen.dart`, `*_widget.dart`): soft `<= 200` lines; hard limit `> 300` lines.
  * Logic files (`*_bloc.dart`, `*_repository_impl.dart`, `rules/*.dart`): soft `<= 250` lines; hard limit `> 400` lines.
  * **Exempt:** `lib/core/di/`, `lib/core/router/`, generated files (`*.g.dart`, `*.freezed.dart`, `*.config.dart`, `lib/gen/**`), `en.json`, and test suites.
* **Screen Pattern:** `*Screen` provides `BlocProvider` + `BlocListener` (navigation/dialogs/snackbars) → responsive layout shell → focused section widgets reading narrow state slices via **`BlocSelector`**.

---

## 4. DI (`get_it` + `injectable`), Single-State BLoC & Concurrency

* Register Services, DataSources, Repositories, and UseCases via `injectable` (`@lazySingleton`, `@LazySingleton(as: ...)`, `@module`).
* **BLoCs:** Always annotate with **`@injectable`** (Factory — NEVER `@singleton`/`@lazySingleton`). Provide exclusively via `BlocProvider` at the route boundary; widgets NEVER call `getIt<SomeBloc>()`.
* **Single-State `@freezed` BLoC:** One immutable state class per BLoC with a status enum (`initial`, `loading`, `success`, `failure`), typed data fields, and `Failure? failure` (reset `failure` to `null` before emitting `loading`). Follow all `bloc_lint` rules.
* **`bloc_concurrency` Transformers (Mandatory on async handlers):**
  * `droppable()` — double-tap guards (`PlayTurn`, `DrawCard`, `PassTurn`, `CreateTable`, `JoinTable`).
  * `restartable()` — latest-wins queries/refreshes (`RefreshTables`, `FilterTables`, `SearchHistory`).
  * `sequential()` — strict FIFO mutations (`ApplyRemoteMove`, `SaveMatchSnapshot`, `SyncQueue`).
  * `concurrent()` — independent non-conflicting background events only.
* **Streams in BLoC:** Consume `StreamUseCase` via **`emit.forEach`** / **`emit.onEach`** instead of manual `StreamSubscription` fields.

---

## 5. Single-File UseCase Contract

* **Base contracts (`lib/core/usecases/use_case.dart`):**
  * `UseCase<Type, Params>` → `Future<Either<Failure, Type>> call(Params params)`
  * `SyncUseCase<Type, Params>` → `Either<Failure, Type> call(Params params)`
  * `StreamUseCase<Type, Params>` → `Stream<Either<Failure, Type>> call(Params params)`
  * `NoParams extends Equatable`
* **Concrete UseCase (`<verb>_<noun>_use_case.dart`, one file):**
  1. `abstract interface class <Verb><Noun>UseCase implements UseCase<Result, Params>`
  2. `@LazySingleton(as: <Verb><Noun>UseCase) final class <Verb><Noun>UseCaseImpl implements <Verb><Noun>UseCase`
  3. Optional `final class <Verb><Noun>Params extends Equatable` (omit and use `NoParams` when parameterless).

---

## 6. Entities, DTOs, DataSources, Repositories & Error Handling

* **Entities (`domain/entities/`):** `@freezed` pure Dart; domain helper getters/invariants encouraged; use `sealed class` for finite unions (`GamePhase`, `SpecialCardEffect`, `Failure`).
* **DTOs (`data/dtos/`):** `@JsonSerializable(fieldRename: FieldRename.snake)` (NOT `@freezed`) with `toEntity()` / `fromEntity()`. Keep remote DTOs separate from Drift rows.
* **DataSources (`data/datasources/`):** `abstract interface class` + `@LazySingleton(as: ...)` impl. Thin, stateless I/O wrappers (1 method = 1 SDK/DB/RPC call) throwing typed `AppException`s (`ServerException`, `NetworkException`, `CacheException`, `AuthException`). Zero business/caching logic.
* **Repositories (`data/repositories/`):** Single Source of Truth coordinating Remote + Local DataSources with an explicit cache/offline policy, logging errors via `Talker`, and returning `Either<Failure, T>`. BLoCs/UI NEVER `try/catch` repository calls — handle via `.fold(...)`.

---

## 7. Web-Safe Background Isolates (`ComputeRunner`)

* **NEVER** call `dart:isolate` `Isolate.run()` directly in cross-platform code (throws `UnsupportedError` on Flutter Web).
* Inject **`ComputeRunner`** (`lib/core/concurrency/compute_runner.dart`) wrapping Flutter's `compute()` (true background isolate on Android/iOS/Linux, safe fallback on Web, synchronous fake in tests, keeps `domain/` & `data/` free of `flutter/foundation.dart`).
* **Offload when:** CPU work may exceed `~8–10 ms` (hard Bot AI minimax/Monte Carlo search, large match replay JSON parsing, bulk serialization).
* **Keep inline when:** fast sync logic (`move_validator`, scoring, small DTOs `< 50–100 KB`). Pass only immutable pure-Dart data (never `BuildContext`, Flame components, or platform handles).

---

## 8. Game Rules Module (`features/game/domain/rules/`)

Keep pure-Dart Street Bridge rules modular under `lib/features/game/domain/rules/` (`deck_rules.dart`, `sequence_validator.dart`, `turn_resolver.dart`, `scoring_rules.dart`, `bot_strategy.dart`) following `docs/game-rules.md` and `skills/project/game-rules-engine.md`:
* **Offline / Bot:** executed locally via UseCases.
* **Online Multiplayer:** local UX hints only (`getSelectableNextCards`, `canCommitTurn`); `supabase/functions/_shared/game_rules/` is authoritative (keep both in strict parity).

---

## 9. Theme, Responsive UI, i18n, Assets, Accessibility, Storage & Logging

* **Theme (`core/theme/`):** Centralize all tokens from `skills/project/design-system.md` & `design/DESIGN.md` (`app_colors.dart`, `app_typography.dart`, `app_spacing.dart`, `app_theme.dart`, pixel-notched border painters). Zero raw `Color(0x...)` in feature widgets. Core Flame-driven game scenes (**Main Menu** and **Game Table**) always render in the dark **Midnight Club & Neon Cyan** visual identity; `AppThemeMode { system, dark, light }` (defaulting to **`AppThemeMode.system`**) applies to **non-Flame Flutter utility screens** outside the dark game world (the Game Rules screen is dark as well).
* **Auth & Guest Identity (Stage 10.0):** The default entry is a persistent **Firebase Anonymous** guest (`signInAnonymously()`, auto-assigned `Guest_XXXX`). Optional registered accounts (email + password, Google, Apple) go through Firebase; registering uses `linkWithCredential`, which **keeps the guest UID** (history stays), and signing in to an existing account offers a one-time `POST /profiles/merge-guest` import. The verified Firebase JWT is passed to Supabase Third-Party Auth so RLS (`(select auth.jwt() ->> 'sub')` against `text` user IDs) and Edge Functions authorize against the Firebase UID. Biometric cold-start unlock uses `local_auth` behind `BiometricRepository`. Firebase Auth, Google/Apple sign-in and `local_auth` are called **only** from `lib/features/auth/data/` repositories (`AccountRepository`, `AuthRepository`, `BiometricRepository`) via UseCases — never from widgets or BLoCs; the app never stores passwords itself (OS autofill via `AutofillGroup`). Editable nicknames and custom avatars remain post-MVP.
* **Responsive & Platform Safety:** Breakpoints — **Phone** (`< 600 px`, Portrait-Locked via `DeviceOrientation.portraitUp`), **Tablet Portrait** (`600–1024 px`), **Tablet Landscape** (`1024–1280 px`), **Web / Linux** (`> 1024 px`). Never use `dart:io` `Platform` in shared UI; use `kIsWeb` and `defaultTargetPlatform`.
* **Navigation (`go_router`):** Declarative routes in `lib/core/router/` with Web URL & deep-link support.
* **Localization (`easy_localization`):** Hierarchical dot-separated `snake_case` keys in `assets/translations/en.json` + `uk.json` (`common.actions.cancel`, `main_menu.create_table`) with strict key parity, guarded by `test/core/localization/translations_parity_test.dart` (identical keys and placeholders, no empty values, every static key used in `lib/` present, no English copies left in `uk.json`). Supported locales `[en, uk]`, fallback `en`. The language is chosen via `AppLanguage` in `ReactivePreferences` (`system` = no pick yet, follows the device; the picker offers only `en` / `uk`; applied at the root app, where `LocaleRebuildScope` re-translates the whole tree without losing state) — never via easy_localization's own `saveLocale`. Counts use `.plural(count, name: 'count')` with `EasyLocalization(ignorePluralRules: false)` so CLDR categories apply (the package default collapses Ukrainian `few`/`many`). Flame components get text through injected `TableLabels` (no `BuildContext`). No hardcoded user-facing copy, and show failures only via `failureMessage(Failure)` (never the raw `Failure.message`).
* **Ukrainian copy style:** never use `й` as a separate word (conjunction or particle); write `і`, or rephrase if `і` sounds awkward. Write `брідж` with `і` (not `бридж`), and call the next player `сусідній гравець` (not `сусід`).
* **Assets (`flutter_gen`):** Copy finalized assets from `design/assets/` into `assets/` and access strictly via `Assets.*` (never import from `design/` at runtime).
* **UI-Tree Identifiers (`Semantics` / `Key`):** Every interactive Flutter control MUST define a stable `ValueKey` and `Semantics(identifier: '<screen>_<element>')` for deterministic `android layout` inspection and smoke tests.
* **Local Storage:**
  * Relational data (match history, cached tables) → **`drift` + `drift_flutter`**.
  * Small reactive preferences (theme mode, sound toggle, app language, nickname) → **Reactive `SharedPreferences` Wrapper** (`lib/core/storage/reactive_preferences.dart`, interface + impl):
    * Backed by **`SharedPreferencesWithCache`** (explicit `allowList`) for synchronous in-memory `get(...)`.
    * Uses a **typed key registry** (`PreferenceKey<T>` with name, default value, optional enum codec) — no raw string keys in features.
    * Exposes **`get(key)`**, **`put(key, value)`**, **`delete(key)`**, and seeded **`watch(key)`** (`async* { yield get(key); yield* ... }`, no `rxdart`) so root `MaterialApp` reacts immediately to `AppThemeMode` changes.
  * Sensitive credentials/tokens → **`flutter_secure_storage`**.
* **Logging & Performance (`core/logging/`):** Route logs through `Talker` + `TalkerBlocObserver`, and register a `SchedulerBinding.instance.addTimingsCallback` monitor (`kProfileMode || kDebugMode`) logging slow frames (`> 16.6 ms`) during `--profile` runs.
* **Crash Reports (`core/crash/`):** Only `CrashReportingService` touches Crashlytics. `Talker.handle` and `Talker.error` become non-fatal reports, so log expected outcomes as `warning` or lower, extend `isExpectedError` for new expected exceptions, and never put e-mails, nicknames, tokens, codes or cards into error or log messages. Rules and the `dev` / `prod` matrix: `docs/mvp-client-spec.md` §1.4.
* **UI Polish:** `skeletonizer` wrapping real widgets, `flutter_svg`, `cached_network_image` inside `AppImageWidget`, `flutter_animate`, `lottie`/`rive`.

---

## 10. Comments, Flavors & Verification

* **Comments ("Why, Not What"):** Keep `public_member_api_docs: false`. Write concise Effective Dart `///` doc comments (1-sentence summary, `[Symbol]` links, no Javadoc tags) on `core/` contracts, `domain/` interfaces, non-obvious `game/domain/rules/`, and non-obvious `App*Widget` APIs. Inline `//` comments explain **why** (invariants, race guards, platform workarounds), never restating obvious syntax.
* **Flavors (`dev` / `prod`):** `lib/main_dev.dart` (local Docker Supabase) and `lib/main_prod.dart` (Supabase Cloud) loaded via `--dart-define-from-file=.env.{dev,prod}` (never commit `.env.{dev,prod}` or backend secrets). Guard `firebase_crashlytics` behind `!kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS)`.
* **Verification Gate:** Run `dart run build_runner build --delete-conflicting-outputs` after codegen/asset edits, then `./scripts/verify.sh` (`dart format`, `flutter analyze` = 0 issues, `./scripts/check-file-sizes.sh`, `flutter test`). See `skills/project/testing.md` for test patterns.
