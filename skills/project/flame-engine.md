# Skill: Flame Game Engine Guidelines

This skill defines the architecture, asset pipeline, animation strategy, Flutter UI integration, performance discipline, and testing rules for the **Flame** 2D game engine in **Street Bridge**.

Read this skill before creating or modifying any code in `lib/features/game/presentation/flame/`.

---

## 1. Strict Boundary: Flame Is Presentation Only

Flame handles **rendering, animations, camera/viewport scaling, audio playback, and pointer/gesture input** — NEVER game rules or network I/O.

```text
features/game/
├── domain/
│   ├── entities/          # Card, Hand, TableState, MatchState
│   ├── rules/             # Pure Dart Street Bridge rules (deck, validator, scoring, turn, bot)
│   └── usecases/          # PlayTurnUseCase (PlayTurnCommand), DrawCardUseCase, PassTurnUseCase, RequestBotMoveUseCase, ...
└── presentation/
    ├── bloc/              # GameBloc (Single State + Freezed) — coordinates rules, bot, and Supabase Realtime
    ├── screens/           # GameScreen (hosts GameWidget + Flame overlays + HUD)
    ├── widgets/           # Flutter overlay widgets (HUD, score bar, end-game dialog, reconnect banner)
    └── flame/             # FlameGame, World, Components, Effects, Input handlers
        ├── street_bridge_game.dart
        ├── world/
        ├── components/
        └── effects/
```

* Flame components MUST NEVER import Supabase, Firebase, Drift, Repositories, or Data Sources.
* All game state mutations flow through `GameBloc` events.

---

## 2. Bridging Flame and BLoC (`flame_bloc`)

Use **`flame_bloc`** as the official bridge between `GameBloc` and the Flame component tree:

* Wrap or connect `GameBloc` via `FlameBlocProvider` / `FlameMultiBlocProvider` (passing the existing `GameBloc` created by `BlocProvider` on `GameScreen` via `FlameBlocProvider.value`).
* Components react to state changes using `FlameBlocListenable` or `FlameBlocReader` with explicit `listenWhen` filters so components only react to relevant slices of `GameState` (e.g., hand changed, draft sequence updated, turn played / discard pile updated, turn switched).
* User interactions inside Flame (tapping/dragging a card) dispatch `GameEvent`s to `GameBloc` — components do not mutate authoritative game state directly.

---

## 3. Flutter UI Overlays vs. Flame Canvas

Keep HUD and text-heavy dialogs in **Flutter** and interactive card-table gameplay in **Flame**:

| Belongs in Flame Canvas (`presentation/flame/`) | Belongs in Flutter Overlays (`presentation/widgets/`) |
| --- | --- |
| Card table surface, felt/board visuals | Top HUD bar (scores, player avatars, turn timer, settings button) |
| Playing cards, fanned hand, discard/draw piles | Suit picker modal / special-card choice dialog |
| Card dealing, flipping, sliding, particle effects | Pause menu, game-over summary dialog, connection status banner |
| Drag/tap hitboxes on cards and table zones | Localized text menus, accessibility-critical navigation buttons |

* Register overlay builders in `GameWidget.overlayBuilderMap` and toggle them via `game.overlays.add(...)` / `game.overlays.remove(...)` driven by `GameBloc` state.

---

## 4. Animations & Audio Stack

Choose the lightest appropriate tool for each animation type:

1. **Built-in Flame Effects (default for cards & board):**
   * Use `MoveEffect`, `RotateEffect`, `ScaleEffect`, `OpacityEffect`, `SequenceEffect`, `CombinedEffect`, and `ParticleSystemComponent` for dealing, fanning, hovering, playing, and flipping cards.
2. **Vector & Complex Animations:**
   * **`flame_svg`:** crisp scalable vector sprites (card suits, emblems, table markings) across mobile, tablet, and desktop DPIs.
   * **`flame_rive` (`rive`):** interactive state-machine animations (animated dealer, dynamic victory crest, interactive splash/logo).
   * **`flame_lottie` (`lottie`):** linear timeline vector effects (confetti bursts, badge unlocks).
3. **Sound Effects & Music (`flame_audio`):**
   * Preload frequently played SFX (`FlameAudio.audioCache.loadAll(...)`) on game load (card deal, flip, play, invalid move, win/lose chimes) to eliminate first-play latency.
   * Respect user sound/music preferences stored in `ReactivePreferences` (passed through an injected audio/settings service or `GameBloc` — never access storage directly inside Flame components) and pause background audio cleanly when the app goes to background (`AppLifecycleState.paused`).

---

## 5. Type-Safe Assets (`flutter_gen`) & Procedural Cards

* Always reference asset paths through generated **`flutter_gen`** accessors (`Assets.images...`, `Assets.icons...`, `Assets.audio...`, `Assets.animations...`) rather than hardcoded string paths.
* Remember Flame's default asset prefix behavior (`assets/images/` for `images`, `assets/audio/` for `FlameAudio`): configure prefixes consistently in `StreetBridgeGame.onLoad()` so `flutter_gen` paths match without double-prefixing.
* Render the 36-card Street Bridge deck (`6–A`) **procedurally** per `skills/project/design-system.md` and `docs/game-rules.md` (`120 × 164` aspect ratio, `#F8F6F0` face, `Roboto` Bold corner ranks, 4 shared suit SVGs, sequence order badges `1, 2, 3...` on selected cards, plus `card_back.png` and `card_deck.png`) instead of loading per-card bitmap textures.

---

## 6. Responsive Viewport & Cross-Platform Input

* Use `CameraComponent.withFixedResolution(...)` (or adaptive virtual world sizing based on aspect ratio) aligned with the breakpoints in `skills/project/design-system.md` so the card table scales cleanly across **Phone (portrait-locked `< 600 px`)**, **Tablet Portrait (`600–1024 px`)**, **Tablet Landscape (`1024–1280 px`)**, and **Web / Linux desktop (`> 1024 px`)** without clipping cards.
* Support both **touch gestures** (mobile/tablet) and **mouse click / hover** (Web & Linux desktop) cleanly via Flame's `TapCallbacks`, `DragCallbacks`, and `HoverCallbacks`.
* Keep the device screen awake during an active match via `wakelock_plus` (enabled on match start, released on match end/dispose).

---

## 7. Performance & FPS Hygiene

* Target steady **60 FPS** (and 120 Hz where supported) with zero frame drops during card dealing:
  * **Zero allocations in `update(double dt)` and `render(Canvas canvas)`** — pre-allocate `Paint`, `Vector2`, `Rect`, and `TextPaint` instances in `onLoad()`.
  * Preload sprites, SVGs, and audio caches during `onLoad()` / splash transition, never inside `render()`.
  * Remove finished temporary effects and particle components (`removeOnFinish: true`) so component count stays bounded.
  * Avoid unnecessary `TextComponent` rebuilds every frame; update text only when underlying state changes.

---

## 8. Testing Flame Components (`flame_test`)

* Write deterministic headless tests using **`flame_test`** (`testWithGame`, `FlameTester`) for:
  * Component mounting and lifecycle (`onLoad`, `onRemove`).
  * `GameBloc` → Flame component synchronization via `flame_bloc`.
  * Card interaction dispatching the expected `GameEvent`s.
  * Viewport resize behavior across phone, tablet, and wide desktop dimensions.
