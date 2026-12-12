# Skill: Testing Strategy & Mocking Playbook

This skill defines the testing structure, mocking rules, concurrency checks, and test-harness conventions for **Street Bridge**.

Read this skill before writing or updating tests under `test/`.

---

## 1. Test Directory Mirror & Naming

Mirror `lib/` strictly inside `test/`:

```text
test/
├── helpers/                        # Shared test pumps, fake ComputeRunner, fixtures, mocks
├── core/                           # Storage (Drift/ReactivePreferences), theme, router, utils
└── features/
    └── <feature_name>/
        ├── data/                   # DTO round-trips, DataSource, Repository tests
        ├── domain/                 # Rules engine & UseCase unit tests
        └── presentation/           # BLoC tests, widget tests, Flame tests, Alchemist goldens
```

* Follow **Arrange → Act → Assert** with clear behavioral names: `should <expected behavior> when <condition>`.
* Keep every test **100% deterministic**: zero real network calls, zero Docker/Supabase/Firebase dependencies, and no flaky real-time delays (inject fake clocks/streams where needed).

---

## 2. Mocking & Fakes (`mocktail`)

* Use **`mocktail`** exclusively (no `mockito` / no mock codegen).
* Mock **interfaces** (`abstract interface class` UseCases, Repositories, DataSources, `ReactivePreferences`, `ComputeRunner`), never concrete implementations.
* Register dummy fallback values for custom parameter/entity types inside `setUpAll(() => registerFallbackValue(...))` whenever `any()` is used.
* For code using **`ComputeRunner`**, inject a synchronous `FakeComputeRunner` in unit tests so callbacks execute inline without spawning real isolates.

---

## 3. Domain Rules, UseCases & Data Layer Tests

* **Game Rules (`features/game/domain/rules/`):** Pure Dart unit tests covering legal/illegal moves, special-card effects, turn order, scoring, win/reset conditions, and edge cases. Keep test scenarios aligned with `supabase/functions/_shared/game_rules/` for client/server parity.
* **UseCases:** Verify both `Right(value)` and `Left(failure)` outcomes, parameter validation, and delegation to mocked repositories.
* **DTOs:** Test `fromJson` → `toEntity()` and `fromEntity()` → `toJson` round-trips with realistic `snake_case` Supabase payloads.
* **Repositories:** Test caching/offline fallback behavior and verify every typed `AppException` (`ServerException`, `NetworkException`, `CacheException`, `AuthException`) maps to the expected `Failure` subclass.
* **Drift Local Database:** Run against an in-memory SQLite instance (`NativeDatabase.memory()`) and always call `await db.close()` in `tearDown`.
* **Reactive Preferences:** Test `get` default fallback, `put` + immediate `get`, `delete` reset to default, and seeded `watch` emitting current value immediately followed by live updates.

---

## 4. BLoC & Concurrency Tests (`bloc_test`)

* Use `blocTest<FeatureBloc, FeatureState>` with mocked UseCase interfaces.
* Verify Single-State transitions (`initial → loading → success / failure`) and confirm stale `failure` is cleared back to `null` before entering a new `loading` state.
* **Test `bloc_concurrency` explicitly:**
  * `droppable()` — dispatch two rapid identical events and assert the UseCase is invoked **once**.
  * `restartable()` — dispatch a second query before the first resolves and assert only the latest result is emitted.
  * `sequential()` — dispatch ordered events and assert strict FIFO state transitions.
* **Test `StreamUseCase` (`emit.forEach` / `emit.onEach`):** Feed a `StreamController` in tests, verify live state emissions, and assert the controller has no active listeners after `bloc.close()`.

---

## 5. Flame, Widget & Golden Tests

* **Flame (`flame_test`):** Use headless `testWithGame` / `FlameTester` to verify `onLoad` / `onRemove`, `flame_bloc` state sync, card tap/drag event dispatching, and viewport resizing across Phone (`390 × 844`), Tablet (`834 × 1194` / `1194 × 834`), and Desktop (`1440 × 900`).
* **Widget Tests (`flutter_test`):** Pump widgets inside the Midnight Club `AppTheme` and locate interactive elements by `ValueKey` / `Semantics` identifiers rather than fragile widget-tree positions.
* **Golden Tests (`alchemist`):** Add `goldenTest` snapshots for core reusable `App*Widget` components and critical responsive screen states so visual regressions in pixel-notched borders, typography, or procedural cards are caught automatically.
