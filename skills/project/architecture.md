# Skill: Flutter Clean Architecture & Client Conventions

This skill defines the authoritative client-side architecture, folder layout, UI decomposition standards, naming rules, DI lifecycle, Single-State BLoC concurrency, UseCase contracts, Web-safe isolate execution, reactive storage, error handling, documentation conventions, and cross-platform standards for **Street Bridge**.

Read this skill before creating or modifying any Dart/Flutter code in `lib/` or `test/`.

---

## 1. Architecture Style: Feature-First Clean Architecture

The Flutter client follows a **Feature-First Clean Architecture** with strict unidirectional dependencies:

```text
presentation ──▶ domain ◀── data
```

* **`domain`** is pure Dart. It MUST NEVER import Flutter (`package:flutter/...`), Flame, Drift, Supabase, Firebase, or `json_annotation`.
* **`data`** implements `domain` repository interfaces, maps DTOs to domain entities, and encapsulates all external I/O (Supabase, Firebase, Drift, SharedPreferences, FlutterSecureStorage).
* **`presentation`** owns UI (`screens`, `widgets`, `flame`) and BLoCs. It calls `domain` UseCases only — NEVER Data Sources or Repositories directly.
* **`analytics`** (per feature) isolates feature-specific analytics events and delegates tracking to `core/analytics/`.

---

## 2. Directory Structure

```text
lib/
├── main.dart                     # Default entrypoint (delegates to dev flavor)
├── main_dev.dart                 # Dev flavor entrypoint
├── main_prod.dart                # Prod flavor entrypoint
├── bootstrap.dart                # App initialization with AppFlavor
├── app.dart                      # Root MaterialApp / GoRouter / Responsive / Localization shell
├── core/                         # Shared infrastructure & universal reusable widgets
│   ├── analytics/                # AnalyticsService interface & Firebase Analytics implementation
│   ├── concurrency/              # ComputeRunner (Web-safe isolate wrapper over compute())
│   ├── config/                   # AppFlavor, AppConfig (--dart-define-from-file)
│   ├── di/                       # get_it + injectable setup & @module registrations
│   ├── error/                    # Failure (Equatable / sealed) hierarchy & AppException types
│   ├── logging/                  # Talker logger, TalkerBlocObserver & FrameTiming monitor
│   ├── network/                  # ConnectivityService & realtime/network helpers
│   ├── responsive/               # Breakpoints & wrappers over responsive_framework / responsive_builder
│   ├── router/                   # GoRouter configuration & typed route constants
│   ├── storage/                  # Drift AppDatabase, ReactivePreferences (SharedPreferences), FlutterSecureStorage
│   ├── theme/                    # AppTheme, AppThemeMode, color schemes, typography & pixel borders
│   ├── usecases/                 # Base UseCase, SyncUseCase, StreamUseCase & NoParams contracts
│   └── widgets/                  # Universal reusable widgets shared across all features (App*Widget)
└── features/
    └── <feature_name>/           # e.g., auth, home, lobby, game, history
        ├── analytics/            # Feature analytics events & tracker (may start empty)
        ├── data/
        │   ├── datasources/      # Remote & local data sources (interface + impl)
        │   ├── dtos/             # @JsonSerializable DTOs + toEntity/fromEntity mappers
        │   └── repositories/     # Repository implementations (@LazySingleton(as: ...Repository))
        ├── domain/
        │   ├── entities/         # Pure Dart domain models (@freezed / sealed)
        │   ├── repositories/     # Abstract repository interfaces
        │   ├── rules/            # (In features/game/) Pure Dart modular Street Bridge game rules
        │   └── usecases/         # Single-file UseCases (interface + impl + optional Params)
        └── presentation/
            ├── bloc/             # Single-State BLoC, Events, and State (@freezed)
            ├── screens/          # Top-level routed screens (*Screen)
            ├── widgets/          # Feature-scoped decomposed widgets (*Widget)
            └── flame/            # (In features/game/) FlameGame, Components, and Overlays
```

---

## 3. Naming Conventions

Every file and class MUST follow these naming conventions consistently:

| Layer / Artifact | File Naming | Class Naming | Example |
| --- | --- | --- | --- |
| Screen (route root) | `<name>_screen.dart` | `<Name>Screen` | `home_screen.dart` → `HomeScreen` |
| Feature widget | `<name>_widget.dart` | `<Name>Widget` | `table_card_widget.dart` → `TableCardWidget` |
| Shared universal widget (`core/widgets/`) | `app_<name>_widget.dart` | `App<Name>Widget` | `app_text_widget.dart` → `AppTextWidget`, `app_image_widget.dart` → `AppImageWidget`, `app_dialog_widget.dart` → `AppDialogWidget` |
| BLoC | `<feature>_bloc.dart` | `<Feature>Bloc` | `lobby_bloc.dart` → `LobbyBloc` |
| BLoC Event | `<feature>_event.dart` | `<Feature>Event` | `lobby_event.dart` → `LobbyEvent` |
| BLoC State | `<feature>_state.dart` | `<Feature>State` | `lobby_state.dart` → `LobbyState` |
| UseCase (single file: interface + impl + params) | `<verb>_<noun>_use_case.dart` | `<Verb><Noun>UseCase` / `<Verb><Noun>UseCaseImpl` / `<Verb><Noun>Params` | `play_card_use_case.dart` → `PlayCardUseCase` |
| Repository interface (`domain`) | `<name>_repository.dart` | `<Name>Repository` | `lobby_repository.dart` → `LobbyRepository` |
| Repository impl (`data`) | `<name>_repository_impl.dart` | `<Name>RepositoryImpl` | `lobby_repository_impl.dart` → `LobbyRepositoryImpl` |
| Remote DataSource | `<name>_remote_data_source.dart` | `<Name>RemoteDataSource` / `<Name>RemoteDataSourceImpl` | `lobby_remote_data_source.dart` |
| Local DataSource | `<name>_local_data_source.dart` | `<Name>LocalDataSource` / `<Name>LocalDataSourceImpl` | `lobby_local_data_source.dart` |
| DTO | `<name>_dto.dart` | `<Name>Dto` | `game_table_dto.dart` → `GameTableDto` |
| Domain Entity | `<name>.dart` | `<Name>` | `game_table.dart` → `GameTable` |
| Feature Analytics | `<feature>_analytics.dart` | `<Feature>Analytics` | `game_analytics.dart` → `GameAnalytics` |

* Reusable widgets in `core/widgets/` MUST be generic and parameterized so features reuse them instead of duplicating styled text, buttons, images, dialogs, or skeleton wrappers.

---

## 4. UI Decomposition & File Size Standards

Prevent monolithic screens and unreadable files by decomposing proactively according to official Flutter best practices:

### 4.1 Widgets Over Helper Methods (Mandatory)
* **NEVER** break down a large `build()` method using helper functions returning `Widget` (e.g., `Widget _buildHeader(BuildContext context)`). Helper methods re-execute on every parent rebuild, defeat `const` short-circuiting, and obscure the widget tree in DevTools.
* **ALWAYS** extract sub-trees into dedicated **`StatelessWidget`** classes with `const` constructors (private `class _LobbyHeader extends StatelessWidget` inside the file if tiny and single-use, or a standalone `<name>_widget.dart` in `presentation/widgets/` once reused or growing).

### 4.2 Quantitative Decomposition Thresholds
| Artifact | Soft Target | Hard Decomposition Trigger | Action When Triggered |
| --- | --- | --- | --- |
| `build()` method | `<= 60` lines | `> 80` lines or widget nesting `> 6` levels | Extract logical UI sections into `const` `StatelessWidget` classes |
| UI file (`*_screen.dart`, `*_widget.dart`) | `<= 200` lines | `> 300` lines | Split child sections into dedicated files under `presentation/widgets/` |
| Logic file (`*_bloc.dart`, `*_repository_impl.dart`, `rules/*.dart`) | `<= 250` lines | `> 350–400` lines | Extract focused helper rules, mappers, or sub-handlers |

* **Explicit Exemptions:** Central wiring and generated files are exempt from line-count limits — DI setup (`lib/core/di/`), route registration (`lib/core/router/`), generated code (`*.g.dart`, `*.freezed.dart`, `*.config.dart`, `lib/gen/**`), localization JSON files, and large unit/golden test suites.
* Run `./scripts/check-file-sizes.sh` during Stage 4 Quality Gate to catch oversized `lib/` files early.

### 4.3 Standard Screen Structure
Decompose every routed screen into clear layers:
1. **`*Screen`** — provides `BlocProvider` + `BlocListener` (navigation, snackbars, dialogs) and hosts the high-level layout scaffold.
2. **Responsive Layout Shell** — selects Phone / Tablet / Web-Desktop arrangement via `responsive_framework` / `responsive_builder`.
3. **Focused Section Widgets** — each subscribes only to its narrow slice of state via **`BlocSelector`** (or targeted `buildWhen`).

---

## 5. Dependency Injection (`get_it` + `injectable`) & BLoC Lifecycle

* **Services, Data Sources, Repositories, and UseCases** are registered in `GetIt` using `injectable` annotations (`@lazySingleton`, `@singleton`, `@LazySingleton(as: ...)`, `@injectable`, and `@module` for third-party SDKs).
* **BLoC Registration & Scoping Rule:**
  * Annotate every BLoC with **`@injectable`** (registers a **Factory** in `GetIt` — NEVER `@singleton` or `@lazySingleton` for feature BLoCs) so `injectable` wires all UseCases automatically.
  * Provide BLoCs to the widget tree **exclusively through `BlocProvider`** at the route/screen boundary:
    ```dart
    BlocProvider(
      create: (_) => getIt<LobbyBloc>()..add(const LobbyEvent.started()),
      child: const LobbyScreen(),
    )
    ```
  * Widgets MUST NEVER call `getIt<SomeBloc>()` directly. Always consume BLoCs via `context.read<T>()`, `BlocBuilder`, `BlocListener`, `BlocConsumer`, or `BlocSelector`.
  * `BlocProvider` owns the lifecycle and automatically closes the BLoC when the route is disposed.

---

## 6. Single-State BLoC & Async Concurrency (`flutter_bloc` + `bloc_concurrency`)

* Every BLoC uses a **Single-State Architecture**: one immutable `@freezed` state class per BLoC instead of multiple disconnected state subclasses.
* Model async phases using a dedicated status enum (e.g., `enum LobbyStatus { initial, loading, success, failure }`) alongside typed data fields and an optional `Failure? failure`:
  ```dart
  enum LobbyStatus { initial, loading, success, failure }

  @freezed
  abstract class LobbyState with _$LobbyState {
    const factory LobbyState({
      @Default(LobbyStatus.initial) LobbyStatus status,
      @Default(<GameTable>[]) List<GameTable> tables,
      Failure? failure,
    }) = _LobbyState;
  }
  ```
* Clear transient `failure` back to `null` before dispatching a new loading state.
* In UI widgets, prefer **`BlocSelector`** or explicit `buildWhen` / `listenWhen` predicates to avoid unnecessary widget rebuilds when unrelated fields change.
* Follow all `bloc_lint` rules (no Flutter imports inside BLoCs, no public non-event methods on BLoCs, no public mutable fields).

### Event Concurrency Transformers (`bloc_concurrency`)
Always assign an explicit `transformer` on async event handlers where concurrent execution could cause race conditions or duplicate actions:

| Transformer | Behavior | Required Street Bridge Usage |
| --- | --- | --- |
| **`droppable()`** | Ignores incoming events of this type until the current handler completes | Double-tap protection on mutations: `PlayCard`, `DrawCard`, `CreateTable`, `JoinTable`, `SubmitNickname` |
| **`restartable()`** | Cancels in-flight handler and restarts with the latest event | Latest-wins queries & refreshes: `RefreshTables`, `FilterTables`, `SearchHistory` |
| **`sequential()`** | Executes incoming events strictly in FIFO order | Ordered state/storage mutations: `ApplyRemoteMove`, `SaveMatchSnapshot`, `SyncQueue` |
| **`concurrent()`** | Runs handlers in parallel | Independent non-conflicting background operations only |

### Stream Consumption Inside BLoCs (`emit.forEach` / `emit.onEach`)
* When consuming a `StreamUseCase` (Supabase Realtime, Drift `watch*`, connectivity, reactive preferences), prefer **`emit.forEach`** or **`emit.onEach`** inside the event handler instead of manually managing `StreamSubscription` fields. `flutter_bloc` automatically cancels these subscriptions when the BLoC closes or restarts.

---

## 7. UseCase Architecture (Single-File Contract)

### Base Contracts (`lib/core/usecases/use_case.dart`)
Define reusable base contracts and `NoParams` centrally in `lib/core/usecases/use_case.dart`:

```dart
abstract interface class UseCase<Type, Params> {
  Future<Either<Failure, Type>> call(Params params);
}

abstract interface class SyncUseCase<Type, Params> {
  Either<Failure, Type> call(Params params);
}

abstract interface class StreamUseCase<Type, Params> {
  Stream<Either<Failure, Type>> call(Params params);
}

final class NoParams extends Equatable {
  const NoParams();

  @override
  List<Object?> get props => const [];
}
```

### Single-File Concrete UseCase Rule
Each concrete UseCase lives in **one single file** (`<verb>_<noun>_use_case.dart`) containing:
1. **Interface:** `abstract interface class <Verb><Noun>UseCase implements UseCase<Result, Params>` (enables trivial `mocktail` mocking in BLoC unit tests).
2. **Implementation:** `@LazySingleton(as: <Verb><Noun>UseCase) final class <Verb><Noun>UseCaseImpl implements <Verb><Noun>UseCase`.
3. **Parameters (only when needed):** `final class <Verb><Noun>Params extends Equatable` co-located in the same file (if no parameters are needed, use `NoParams` from `core/usecases/use_case.dart`).

---

## 8. Entities, DTOs, DataSources, Repositories & Error Handling

### Layer Contracts
* **Domain Entities (`domain/entities/`):** `@freezed` pure Dart classes (zero JSON, Drift, or SDK imports). Pure domain helper getters/invariants (e.g., `bool get isFull`) are encouraged. Use Dart 3 `sealed class` for finite algebraic unions (e.g., `GamePhase`, `SpecialCardEffect`, `Failure`).
* **DTOs (`data/dtos/`):** `@JsonSerializable(fieldRename: FieldRename.snake)` (NOT `@freezed`) to match Postgres/Supabase `snake_case` columns cleanly. Provide explicit `toEntity()` and `factory ...Dto.fromEntity(...)` mappers. Keep remote JSON DTOs separate from Drift database table rows.
* **DataSources (`data/datasources/`):** Define an `abstract interface class` + `@LazySingleton(as: ...)` implementation. Keep DataSources thin and stateless (1 method = 1 SDK/DB/RPC call), throwing typed `AppException` subclasses (`ServerException`, `NetworkException`, `CacheException`, `AuthException`). Zero business decisions or caching policy inside DataSources.
* **Repositories (`data/repositories/`):** Act as the **Single Source of Truth**. Coordinate Remote and Local DataSources with an explicit caching/offline strategy (e.g., *network-first with cached fallback* for live lobby tables; *local-first with remote sync* for match history and settings), catch exceptions, log them via `Talker`, and return `Either<Failure, T>`.
* **Error Handling Contract (`fpdart` `Either<Failure, T>`):**
  * Repository methods return `Future<Either<Failure, T>>` (or `Stream<Either<Failure, T>>`).
  * BLoCs and UI widgets NEVER wrap repository/UseCase calls in `try/catch`; they handle `Left(failure)` and `Right(data)` via `.fold(...)`.

---

## 9. Background Isolates & Web-Safe Concurrency (`ComputeRunner`)

Because Street Bridge runs on **Android, iOS, Linux, and Web**:
* **NEVER** call `dart:isolate` `Isolate.run()` directly inside cross-platform code — standard Flutter Web builds throw `UnsupportedError`.
* **ALWAYS** offload CPU-heavy work through a DI-injected **`ComputeRunner`** (`lib/core/concurrency/compute_runner.dart`) wrapping Flutter's `compute()` (`package:flutter/foundation.dart`):
  * On Android, iOS, and Linux, `compute()` executes in a real background isolate.
  * On Web, `compute()` safely falls back without crashing.
  * `domain/` and `data/` remain free of direct `package:flutter/foundation.dart` imports, and unit tests can inject a synchronous fake runner.

### When to Offload vs. Keep Synchronous
* **Offload via `ComputeRunner` when:** CPU-bound work can exceed **~8–10 ms** (half of a `16.6 ms` 60 Hz frame budget) — e.g., deep Bot AI search (minimax / Monte Carlo rollouts), parsing large match history / replay JSON payloads, bulk import/export serialization, or heavy decoding.
* **Do NOT offload when:** work is tiny and fast (single-move validation in `move_validator`, scoring arithmetic, small DTO JSON `< 50–100 KB`) — isolate spawn + message copy overhead (`~1–5 ms`) is slower than running inline.
* **Data purity:** pass only immutable pure-Dart data/DTOs/entities into worker callbacks — NEVER pass `BuildContext`, Flame components, or platform handles. *(Note: Drift already handles SQLite background workers via `drift_flutter`.)*

---

## 10. Game Rules Domain Module (`features/game/domain/rules/`)

Street Bridge game logic MUST be isolated in a dedicated, modular pure-Dart package inside `lib/features/game/domain/rules/`:

```text
lib/features/game/domain/rules/
├── deck_rules.dart       # Card deck creation, shuffling, dealing
├── move_validator.dart   # Legal move checks, suit/rank rules, special card effects
├── scoring_rules.dart    # Round/match score calculation and win conditions
├── turn_rules.dart       # Turn progression, direction, skip/draw resolution
└── bot_strategy.dart     # Local bot move selection
```

* **Offline / Bot mode:** executed directly by Flutter UseCases via `features/game/domain/rules/`.
* **Online Multiplayer mode:** used for instant local UI hints (highlighting playable cards), while the **Supabase backend** (`supabase/functions/_shared/game_rules/`) is the authoritative validator. See `skills/project/supabase-backend.md` for parity rules.

---

## 11. Theme, Navigation, Responsive UI, Localization, Storage & Logging

* **Theme & Design Tokens (`core/theme/`):**
  * Centralize all visual tokens from `skills/project/design-system.md` and `design/DESIGN.md` inside `lib/core/theme/` (`app_colors.dart`, `app_typography.dart`, `app_spacing.dart`, `app_theme.dart`, and shared pixel-notched border painters).
  * Feature widgets MUST read colors and text styles from `Theme.of(context)` / `ThemeExtension` tokens — NEVER hardcode raw `Color(0x...)` hex values or ad-hoc font styles in feature UI.
  * Support theme selection via an `AppThemeMode` enum (`system`, `dark`, `light`) defaulting to **`AppThemeMode.system`**, persisted reactively through `ReactivePreferences` so root `MaterialApp` updates immediately whenever the preference changes.
* **Navigation (`go_router`):** Declarative routes in `lib/core/router/`, supporting deep links and Web URLs.
* **Responsive Layout (`responsive_framework` + `responsive_builder`):**
  * Target form factors: **Phone** (`< 600 px`, Portrait-Locked via `DeviceOrientation.portraitUp`), **Tablet Portrait** (`600–1024 px`), **Tablet Landscape** (`1024–1280 px`), and **Web / Desktop (Linux)** (`> 1024 px`).
  * Never rely on `dart:io` `Platform` checks in shared UI code (throws on Web). Use `kIsWeb` and `defaultTargetPlatform` from `package:flutter/foundation.dart` for platform detection, and viewport breakpoints (`responsive_framework` / `responsive_builder`) for layout adaptation.
* **Localization (`easy_localization`):**
  * Base locale lives in `assets/translations/en.json`. Use hierarchical dot-separated `snake_case` keys grouped by domain/screen (e.g., `common.actions.cancel`, `main_menu.create_table`, `game.hud.your_turn`, `errors.network_unavailable`).
  * Never hardcode user-facing strings outside localization keys once localization is wired in the architecture skeleton.
* **Type-Safe Assets (`flutter_gen`):**
  * Copy finalized production assets from `design/assets/` into Flutter's `assets/` tree (`assets/images/`, `assets/icons/`, `assets/audio/`, `assets/animations/`) and access them strictly through generated `Assets.*` accessors. Never reference `design/` paths at runtime.
* **Accessibility & UI-Tree Test Identifiers (`Semantics` / `Key`):**
  * Every interactive Flutter control (buttons, inputs, dialogs, cards, navigation actions, HUD controls) MUST provide a stable `ValueKey` and `Semantics(identifier: '<screen>_<element>')` (e.g., `main_menu_create_table_btn`, `lobby_join_table_btn`).
  * Stable semantic identifiers enable deterministic Android UI-tree inspection (`android layout`) and automated smoke tests without fragile coordinate taps.
* **Local Storage:**
  * Structured relational data (match history, cached tables) → **`drift` + `drift_flutter`** (supports Android, iOS, Web WASM, Linux).
  * Small reactive preferences (theme mode, sound toggle, nickname) → **Reactive `SharedPreferences` Wrapper** (`lib/core/storage/reactive_preferences.dart`, interface + implementation):
    * Backed by **`SharedPreferencesWithCache`** (with an explicit `allowList` of registered keys) so `get(...)` reads are synchronous and instant from memory.
    * Uses a **centralized typed key registry** (`PreferenceKey<T>` carrying key name, default value, and optional `encode`/`decode` codec for enums) — never scatter raw string keys across features.
    * Exposes **`get(key)`**, **`put(key, value)`**, **`delete(key)`**, and **`watch(key)`** (a seeded broadcast stream implemented without `rxdart` via `async* { yield get(key); yield* ... }` so new subscribers receive the current cached value immediately followed by live updates).
    * Example built-in preference: **`AppThemeMode { system, dark, light }`** defaulting to **`AppThemeMode.system`**, watched at the root `MaterialApp` so updating the theme from any settings control immediately updates the entire app.
  * Sensitive tokens/credentials → **`flutter_secure_storage`**.
* **Logging & Profile Performance Hooks (`core/logging/`):**
  * Route all structured app, BLoC (`TalkerBlocObserver`), and repository error logs through `Talker`.
  * Register a lightweight `SchedulerBinding.instance.addTimingsCallback` monitor (active when `kProfileMode || kDebugMode`) in `core/logging/` that logs slow frames (UI build or raster time exceeding `16.6 ms` at 60 Hz) so `--profile` runs surface frame drops and jank directly in runtime logs.
* **UI Polish:**
  * Loading states → **`skeletonizer`** wrapping real widgets (avoid duplicate skeleton layouts).
  * Vector icons → **`flutter_svg`**.
  * Network images → **`cached_network_image`** wrapped in `AppImageWidget` (note: on Web, browser HTTP cache handles caching instead of local file storage).
  * Micro-animations → **`flutter_animate`**; complex vector/state-machine animations → **`lottie`** / **`rive`**.

---

## 12. Code Documentation & Comments ("Why, Not What")

* Keep `public_member_api_docs: false` in `analysis_options.yaml` so UI widgets and trivial fields are never cluttered with boilerplate doc comments.
* **Write Effective Dart `///` doc comments** (concise 1-sentence summary, `[Symbol]` links, no Javadoc `@param`/`@return` tags) for:
  * Public `lib/core/` abstractions (`UseCase`, `Failure`, `ComputeRunner`, reactive storage, theme helpers).
  * `domain/repositories/` and `domain/usecases/` interfaces (contracts, preconditions, expected failure cases).
  * Non-obvious business logic in `features/game/domain/rules/` (special card rules, scoring edge cases, turn invariants).
  * Shared `core/widgets/App*Widget` APIs where parameters are not self-explanatory.
* **Inline `//` comments explain WHY, never WHAT:** document non-obvious invariants, concurrency/transformer rationale (e.g., why `droppable()` prevents duplicate card plays), platform workarounds (`!kIsWeb` Crashlytics guard, `10.0.2.2` emulator host), or Flame geometry math — never narrate obvious Dart syntax.

---

## 13. Flavors (`dev` / `prod`) & Cross-Platform Safety

* **Entrypoints:** `lib/main_dev.dart` (`AppFlavor.dev` → local Docker Supabase) and `lib/main_prod.dart` (`AppFlavor.prod` → hosted Supabase Cloud). `lib/main.dart` delegates to `AppFlavor.dev`.
* **Environment variables:** loaded via `--dart-define-from-file=.env.dev` or `.env.prod` (never committed; keep `.env.*.example` synced). Never store `service_role` or secret backend keys in client `.env` files.
* **Firebase Crashlytics Guard:** `firebase_crashlytics` does **not** support Web (and has limited desktop support). Always guard Crashlytics calls behind `!kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS)` inside `core/`.

---

## 14. Code Generation, Linting & Testing

* **Codegen:** run `dart run build_runner build --delete-conflicting-outputs` after changing `@freezed`, `@JsonSerializable`, `@injectable`, Drift tables, `envied`, or asset entries (`flutter_gen_runner`).
* **Static analysis:** `analysis_options.yaml` enforces `very_good_analysis` + `bloc_lint` + strict async/resource-leak error rules (`unawaited_futures`, `cancel_subscriptions`, `close_sinks`). Always run `flutter analyze` and target **0 issues**.
* **Testing stack:**
  * Unit & BLoC tests: `flutter_test`, `bloc_test`, `mocktail` (no mock codegen). Always test `bloc_concurrency` edge cases (e.g., rapid double-taps ignored by `droppable()`).
  * Game loop & Flame component tests: `flame_test`.
  * Golden UI tests: `alchemist`.
  * Every UseCase, BLoC, and `features/game/domain/rules/` module must have deterministic unit tests.
