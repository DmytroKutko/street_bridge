# Skill: Flutter Clean Architecture & Client Conventions

This skill defines the authoritative client-side architecture, folder layout, naming rules, DI lifecycle, state management, error handling, and cross-platform standards for **Street Bridge**.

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
│   ├── config/                   # AppFlavor, AppConfig (--dart-define-from-file)
│   ├── di/                       # get_it + injectable setup & @module registrations
│   ├── error/                    # Failure (Equatable) hierarchy & AppException types
│   ├── logging/                  # Talker logger & TalkerBlocObserver
│   ├── network/                  # ConnectivityService & realtime/network helpers
│   ├── responsive/               # Breakpoints & wrappers over responsive_framework / responsive_builder
│   ├── router/                   # GoRouter configuration & typed route constants
│   ├── storage/                  # Drift AppDatabase, SharedPreferences, FlutterSecureStorage wrappers
│   ├── theme/                    # AppTheme, color schemes, typography tokens
│   └── widgets/                  # Universal reusable widgets shared across all features (App*Widget)
└── features/
    └── <feature_name>/           # e.g., auth, home, lobby, game, history
        ├── analytics/            # Feature analytics events & tracker (may start empty)
        ├── data/
        │   ├── datasources/      # Remote & local data sources
        │   ├── dtos/             # JSON-serializable DTOs + toEntity/fromEntity mappers
        │   └── repositories/     # Repository implementations (@LazySingleton(as: ...Repository))
        ├── domain/
        │   ├── entities/         # Pure Dart domain models (@freezed)
        │   ├── repositories/     # Abstract repository interfaces
        │   ├── rules/            # (In features/game/) Pure Dart modular Street Bridge game rules
        │   └── usecases/         # Single-responsibility UseCases with call(...)
        └── presentation/
            ├── bloc/             # Single-State BLoC, Events, and State (@freezed)
            ├── screens/          # Top-level routed screens (*Screen)
            ├── widgets/          # Feature-scoped widgets (*Widget)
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
| UseCase | `<verb>_<noun>_use_case.dart` | `<Verb><Noun>UseCase` | `create_table_use_case.dart` → `CreateTableUseCase` |
| Repository interface (`domain`) | `<name>_repository.dart` | `<Name>Repository` | `lobby_repository.dart` → `LobbyRepository` |
| Repository impl (`data`) | `<name>_repository_impl.dart` | `<Name>RepositoryImpl` | `lobby_repository_impl.dart` → `LobbyRepositoryImpl` |
| Remote DataSource | `<name>_remote_data_source.dart` | `<Name>RemoteDataSource` | `lobby_remote_data_source.dart` → `LobbyRemoteDataSource` |
| Local DataSource | `<name>_local_data_source.dart` | `<Name>LocalDataSource` | `lobby_local_data_source.dart` → `LobbyLocalDataSource` |
| DTO | `<name>_dto.dart` | `<Name>Dto` | `game_table_dto.dart` → `GameTableDto` |
| Domain Entity | `<name>.dart` | `<Name>` | `game_table.dart` → `GameTable` |
| Feature Analytics | `<feature>_analytics.dart` | `<Feature>Analytics` | `game_analytics.dart` → `GameAnalytics` |

* Reusable widgets in `core/widgets/` MUST be generic and parameterized so features reuse them instead of duplicating styled text, buttons, images, dialogs, or skeleton wrappers.

---

## 4. Dependency Injection (`get_it` + `injectable`) & BLoC Lifecycle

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

## 5. Single-State BLoC Architecture (`flutter_bloc` + `freezed`)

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
* In UI widgets, prefer **`BlocSelector`** or explicit `buildWhen` / `listenWhen` predicates to avoid unnecessary widget rebuilds when unrelated fields of the single state change.
* Follow all `bloc_lint` rules (no Flutter imports inside BLoCs, no public non-event methods on BLoCs, no public mutable fields).

---

## 6. Models, Serialization & Error Handling

### Package Responsibilities
* **BLoC States & Events:** `@freezed` (immutable, `copyWith`, pattern matching).
* **Domain Entities (`domain/entities/`):** `@freezed` (pure Dart, zero JSON annotations).
* **DTOs (`data/dtos/`):** `@JsonSerializable()` from `json_annotation` + `json_serializable` (NOT `@freezed`). Provide `fromJson`, `toJson`, and `toEntity()` / `fromEntity()` mapping.
* **Failures & Simple Value Objects:** `Equatable` (lightweight equality without codegen overhead).

### Error Handling Contract (`fpdart` `Either<Failure, T>`)
* Repository methods return `Future<Either<Failure, T>>` (or `Stream<Either<Failure, T>>`).
* Data Sources throw typed exceptions (or SDK exceptions). Repositories catch exceptions, log them via `Talker`, and map them to domain `Failure` subclasses (`NetworkFailure`, `AuthFailure`, `ServerFailure`, `CacheFailure`, `ValidationFailure`, `UnknownFailure`).
* BLoCs and UI widgets NEVER wrap repository calls in `try/catch`; they handle `Left(failure)` and `Right(data)` via `.fold(...)`.

---

## 7. Game Rules Domain Module (`features/game/domain/rules/`)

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

## 8. Navigation, Responsive UI, Localization & Storage

* **Theme & Design Tokens (`core/theme/`):**
  * Centralize all visual tokens from `skills/project/design-system.md` and `design/DESIGN.md` inside `lib/core/theme/` (`app_colors.dart`, `app_typography.dart`, `app_spacing.dart`, `app_theme.dart`, and shared pixel-notched border painters).
  * Feature widgets MUST read colors and text styles from `Theme.of(context)` / `ThemeExtension` tokens — NEVER hardcode raw `Color(0x...)` hex values or ad-hoc font styles in feature UI.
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
  * Simple flags/preferences (sound toggle, nickname, theme mode) → **`shared_preferences`**.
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

## 9. Flavors (`dev` / `prod`) & Cross-Platform Safety

* **Entrypoints:** `lib/main_dev.dart` (`AppFlavor.dev` → local Docker Supabase) and `lib/main_prod.dart` (`AppFlavor.prod` → hosted Supabase Cloud). `lib/main.dart` delegates to `AppFlavor.dev`.
* **Environment variables:** loaded via `--dart-define-from-file=.env.dev` or `.env.prod` (never committed; keep `.env.*.example` synced). Never store `service_role` or secret backend keys in client `.env` files.
* **Firebase Crashlytics Guard:** `firebase_crashlytics` does **not** support Web (and has limited desktop support). Always guard Crashlytics calls behind `!kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS)` inside `core/`.

---

## 10. Code Generation, Linting & Testing

* **Codegen:** run `dart run build_runner build` after changing `@freezed`, `@JsonSerializable`, `@injectable`, Drift tables, `envied`, or asset entries (`flutter_gen_runner`).
* **Static analysis:** `analysis_options.yaml` enforces `very_good_analysis` + `bloc_lint`. Always run `flutter analyze` and target **0 issues**.
* **Testing stack:**
  * Unit & BLoC tests: `flutter_test`, `bloc_test`, `mocktail` (no mock codegen).
  * Game loop & Flame component tests: `flame_test`.
  * Golden UI tests: `alchemist`.
  * Every UseCase, BLoC, and `features/game/domain/rules/` module must have deterministic unit tests.
