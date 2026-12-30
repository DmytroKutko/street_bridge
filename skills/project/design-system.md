# Skill: Design System & UI Visual Implementation

This skill translates the **Street Bridge** design specification in [`design/DESIGN.md`](../../design/DESIGN.md) and the live Penpot design file into concrete Flutter and Flame implementation rules.

Read this skill before creating or styling any theme file, reusable `App*Widget`, screen, modal, HUD overlay, or playing card renderer.

---

## 1. Sources of Truth

1. **Live Penpot Design (read-only):** [Street Bridge - Main Design](https://design.penpot.app/?screen=viewer&file-id=eefcddd4-c46e-813b-8009-0c8d046717db&page-id=eefcddd4-c46e-813b-8009-0c8d046717dc&section=interactions&index=0&share-id=cf2f0c14-6a86-4a2c-9d65-0d5eab6f121a)
2. **Text & Token Reference:** [`design/DESIGN.md`](../../design/DESIGN.md)
3. **Exported Visual References:**
   * Main Menu screens: `design/screens/main_menu/` (`phone_portrait.png`, `tablet_portrait.png`, `tablet_landscape.png`, `web_desktop.png`, `incoming_invite_modal.png`, `incoming_invite_modal_phone.png`, `options_modal.png`, `reconnect_state.png`)
   * Game Table screens: `design/screens/game_table/` (`empty_lobby.png`, `2_players.png`, `3_players.png`, `4_players.png`, `phone_portrait_4_players.png`, `tablet_portrait_4_players.png`, `tablet_landscape_4_players.png`, `playing_cards_deck.png`, `host_lobby_modal.png`, `guest_lobby_modal.png`, `active_match_hud.png`, `active_match_hud_phone.png`, `paused_match_overlay.png`, `jack_suit_picker_modal.png`, `match_finished_overlay.png`)
   * Source assets: `design/assets/` (copy finalized production assets into Flutter's `assets/` directory and access them exclusively through `flutter_gen` — never reference `design/` directly at runtime).

Before implementing a screen or component, inspect both `design/DESIGN.md` and the corresponding PNG reference in `design/screens/`.

---

## 2. Visual Identity: Midnight Club & Neon Cyan

Street Bridge uses a dark **Midnight Club & Neon Cyan** aesthetic for all core game scenes (**Main Menu** and **Game Table**, which are Flame-driven and always dark). Never introduce arbitrary hex values inside feature widgets — map every color through `lib/core/theme/app_colors.dart` and `ThemeExtension` tokens. The Game Rules screen (`/menu/rules`) uses the same dark palette. Other non-Flame Flutter auxiliary screens may follow `AppThemeMode` (`system` / `dark` / `light`) per `skills/project/architecture.md`.

### Core Surfaces & Overlays
| Token | Hex / Value | Usage |
| --- | --- | --- |
| `bgRoomDeep` | `#060B16` | Deepest room shadow / root scaffold background |
| `bgIcon` | `#0C1421` | App icon uniform midnight-navy background |
| `bgPanelDark` | `#0E1D31` | Main menu container panel & modal surface |
| `surfaceHud` | `#12283C` | Top HUD pills (`Guest_8401`) and Exit button fill |
| `surfaceButton` | `#12283F` | Default interactive menu button fill |
| `surfaceButtonHover` | `#183858` | Hovered / focused / pressed button fill |
| `surfaceAvatarBg` | `#1B3A54` | Player avatar inner frame fill |
| `surfaceButtonHint` | `#1E40AF` | Dark-blue fill a suggested (`hint`) button breathes towards |
| `overlayScrim` | `rgba(6, 11, 22, 0.72)` | Modal & pause backdrop scrim |

### Borders & Neon Accents
| Token | Hex | Usage |
| --- | --- | --- |
| `borderButton` | `#2F6184` | Stepped `3 px` pixel-notched menu button border |
| `borderHud` | `#3B6B8F` | Stepped `3 px` pixel-notched HUD pill, Exit button & menu container border |
| `accentNeonCyan` | `#38BDF8` | Primary focus border, playable card highlight & neon glow |
| `accentNeonTube` | `#7CE8FF` | Selected card border & active neon tube highlights |
| `accentTextCyan` | `#8AD8F5` | Primary button labels, HUD text & Tabler SVG icons |

### Text & Semantic Statuses
| Token | Hex | Usage |
| --- | --- | --- |
| `textPrimary` | `#8AD8F5` | Primary interactive UI text & HUD labels |
| `textSecondary` | `#A8B8CE` | Status labels (`Online`) and version tags |
| `textLight` | `#F1F5F9` | High-contrast hover labels and primary headings |
| `textMuted` | `#64748B` | Disabled controls and secondary hints |
| `statusOnline` | `#22C55E` | Online indicator dot, connected / win states |
| `statusWarning` | `#F59E0B` | Turn timer warning / reconnecting banner |
| `statusError` | `#F43F5E` | Penalties, destructive actions, error states |

---

## 3. Typography & Spacing

Load font families through `google_fonts` (or bundled font assets) and expose them via `lib/core/theme/app_typography.dart`:

* **`Science Gothic`** (`500`, `600`, `700`) — primary game UI, menu buttons, HUD pills, status labels, modal headings.
* **`Roboto`** (`700`) — procedural playing card ranks (Street Bridge gameplay uses the **36-card deck `6–10`, `J`, `Q`, `K`, `A`** per `docs/game-rules.md`; the procedural renderer supports all standard ranks).
* **`JetBrains Mono`** (`500`, `700`) — tabular room codes, scores/counters where fixed-width alignment helps, and debug metadata.

All three families ship Cyrillic glyphs, so Ukrainian text renders without fallback fonts; do not introduce a font without Cyrillic coverage for UI text.

### Type Scale (`Science Gothic`)
| Token | Size / Weight | Usage |
| --- | --- | --- |
| `gameDisplay` | `30 px` / `700` | Screen and modal headings |
| `gameButton` | `22–25 px` / `600` | Web/Desktop (`24 px`), Tablet Landscape (`22 px`), Tablet Portrait (`25 px`) buttons |
| `gameButtonSm` | `18 px` / `600` | Phone Portrait buttons |
| `gameHud` | `14–18 px` / `500` | HUD pills (`17 px` Desktop, `16 px` Tablet Landscape, `18 px` Tablet Portrait, `14 px` Phone) |
| `gameStatus` | `14–16 px` / `500` | Bottom connection status and version labels |

### Spacing & Control Geometry
* **Spacing scale:** `4 / 8 / 12 / 16 / 24 / 32 / 48 px`.
* **Stepped Pixel-Notched Borders:** Implement a single reusable `CustomPainter` / `ShapeBorder` in `lib/core/theme/` for the signature `3 px` pixel-notched rectangular frame (`#2F6184` buttons, `#3B6B8F` HUD/panels) so buttons, panels, HUD pills, and modals share identical geometry.
* **Suggested-Action Hint:** `PixelButton(suggested: true)` marks the recommended next action (e.g. `Draw` / `Pass Turn` when the hand has no legal turn, decided by `hasAnyLegalTurn` in `lib/features/game/domain/rules/legal_turn_finder.dart`). Its inner fill breathes between the normal surface and `surfaceButtonHint` (`2.4 s` ease-in-out cycle via `BreathingShapeFill`) — no outer halo, pulse, or scale. Under reduce motion (`MediaQuery.disableAnimationsOf`) the fill is a static `surfaceButtonHint`. The ticker only runs while a hint is visible, and the button's semantics `value` reads `hint` for UI-tree / smoke-test detection (existing `semanticsId`s stay unchanged).
* **Turn Action Controls:** Phone & Tablet Portrait stack `Clear` / `Draw` above full-width `Pass Turn` + `Play Turn`. Tablet Landscape & Web/Desktop dock one bottom-right 2×2 cluster (`Clear | Draw` over `Pass Turn | Play Turn`, `196–220 × 58–64 px` buttons); absent `Clear` / `Draw` keep their slot so buttons never jump, and `TableLayoutMetrics` narrows / slides the Flame hand left to stay clear of the cluster.
* **Icons:** Use MIT-licensed **Tabler SVG icons** tinted `#8AD8F5` via `flutter_svg`. Primary menu buttons (**`Create Table`**, **`Game Rules`**, **`Options`** — 3 centered buttons in the Main Menu panel, plus top-right **`Exit`**; no public `Active Tables` browser) use centered text without icons.

### Invite-Based Lobby, Reconnect & Availability Indicators (MVP Flow)
* **Main Menu & Options:** Center panel has **3 primary buttons** (`Create Table`, `Game Rules`, `Options`) plus top-right `Exit`. When recovering from a long network drop with a paused match still alive, a contextual **`Reconnect`** + **`Leave Match`** strip appears on the Main Menu. **Options** contains the **Sound Effects (SFX)** toggle (no background music) and a **Language** picker (flag + native name; `English` / `Українська`; bottom sheet on Android / iOS, dropdown on Web / desktop). Headings shrink to one line (`FittedBox`) and `PixelButton` labels shrink to fit instead of truncating, so longer translations never wrap mid-word.
* **Create Table → Invite Modal:** Tapping **`Create Table`** opens the Game Table scene (`Empty Lobby`) with an **Invite Players** modal showing seated players (host can **`Kick`** seated guests), pending invites (host can **`Cancel`**), and progressive **`Add Player`** slots (1st button initially → 2nd appears after 1st invite/seat → 3rd final button after 2nd; up to 3 invited opponents + host = 4 players; host can **Start Game** once `>= 2` players are seated, or **Close Table**).
* **Player Picker Dropdown:** Tapping **`Add Player`** opens a live player dropdown with a top digit-search field (filtering `Guest_XXXX` players immediately from the first digit typed) and status indicators driven by Realtime Presence + DB active-table status:
  * **`statusOnline` (`#22C55E`, green dot):** Online in menu — selectable to send an invite.
  * **`statusError` (`#F43F5E`, red dot):** Busy / already in a table lobby or match — disabled (non-clickable).
  * **`textMuted` (`#64748B`, grey dot):** Offline — disabled (non-clickable).
* **Incoming Invite, Pause & Match Restart Modals:** Invited players receive a real-time socket modal (**Accept** / **Decline**) to jump straight into the table lobby. If a player disconnects beyond the 15s grace window, remaining players see a **Paused Match** modal (`02:00` countdown + **`End Game Now`** button). When a match crosses `±125`, the host sees a **Play Again / Close Table** prompt over the standings summary. See [`docs/mvp-client-spec.md`](../../docs/mvp-client-spec.md) for full UI and state specs.

---

## 4. Procedural Playing Cards

Playing cards MUST be rendered **100% procedurally** (both in Flutter previews and in Flame gameplay components) rather than bundling per-card PNG images. While the Penpot `Playing Cards` board showcases all 52 standard ranks, **Street Bridge gameplay uses a 36-card deck (`6–A`)** per [`docs/game-rules.md`](../../docs/game-rules.md):

* **Card Geometry:** `120 × 164 px` logical base aspect ratio (`~0.7317`), `8 px` corner radius, warm ivory face (`#F8F6F0`), `2 px` border (`#1E293B`).
* **Corner Indices:** Top-left and `180°`-mirrored bottom-right rank in `Roboto` Bold (`21 px`, `19 px` for `10`) stacked over a `15 × 15 px` suit SVG.
* **Center Emblem:** Uniform centered suit SVG (`46 × 46 px`) for all ranks.
* **Suit Colors:** Spades (`♠`) and Clubs (`♣`) in `#0F172A`; Hearts (`♥`) and Diamonds (`♦`) in `#DC2626`.
* **Shared Assets:** Only 4 suit SVGs (`suit_spade.svg`, `suit_heart.svg`, `suit_diamond.svg`, `suit_club.svg`), plus `card_back.png` and `card_deck.png` (isometric draw pile shown bottom-left during active 2/3/4-player matches; omitted in Empty Lobby).
* **Interactive Card States:**
  * `Default` — standard `#1E293B` border.
  * `Playable / Hover` — `#38BDF8` border + subtle cyan glow (highlights legal next cards returned by `getSelectableNextCards`).
  * `Selected (Lifted)` — `#7CE8FF` border + cyan glow + `-10 px` vertical lift + **sequence order badge (`1`, `2`, `3`, ...)** indicating the card's exact position in the atomic turn array (`PlayTurnCommand.cards`).
  * `Unplayable` — translucent `#060B16` (`45%` opacity) scrim over the face.
  * `Card Back` — `card_back.png`.
* **Declared Suit Badge:** after a Jack, the declared suit is shown as an icon, never as text: a card-face (`#F8F6F0`) tile with the suit SVG in its card colour, `2 px` `#7CE8FF` border and soft cyan glow, directly under the discard pile (`28 px` phone / `34 px` otherwise). It is a Flutter widget over the Flame pile with a localized `Semantics` label.
* **Last Move Panel:** tapping the top discard card opens a compact `PixelPanel` (`#38BDF8` border, max `260 px`) just above the pile with the player and the played cards as mini card faces in play order. It is passive (`IgnorePointer`, no scrim) and must never cover the hand, draw deck or turn action controls.

### Opponent Pills
* Never position an opponent pill by a viewport inset: anchor it to its character's head in normalized `1024 × 576` table-sprite coordinates (`TableLayoutMetrics`: side heads at `0.5 ± 0.175` of the width, head tops at `0.174` / `0.307` of the height) and let `OpponentPillsLayout` center and clamp it using its real size.
* New or redrawn `table_*_players.png` art must keep these head positions, or the constants (and `opponent_pills_test.dart`) change with it.

---

## 5. Responsive Breakpoints & Orientation Rules

| Form Factor | Reference Frame | Orientation Policy | Width Range |
| --- | --- | --- | --- |
| **Phone** | `390 × 844` | **Portrait Locked** (`portraitUp` only) | `< 600 px` |
| **Tablet Portrait** | `834 × 1194` | Portrait | `600 – 1024 px` |
| **Tablet Landscape** | `1194 × 834` | Landscape | `1024 – 1280 px` |
| **Web / Desktop** | `1440 × 900` | Shared Wide Layout | `> 1024 px` |

* Enforce portrait lock on phones (`shortestSide < 600`) at app bootstrap / layout level; allow free rotation on tablets and arbitrary window resizing on Web/Linux.
* Never assume fixed pixel screen dimensions — compose screens with `responsive_framework` / `responsive_builder` and verify all 4 form factors before shipping UI features.

---

## 6. Flutter UI vs. Flame Canvas, Loading & Splash

* **Flame Canvas owns:** The interactive **Game Table** scene (`Empty Lobby`, `2/3/4 Players`), draw/discard piles, fanned hand, dealing/playing animations, particle effects, card hitboxes, and the atmospheric **Main Menu** scene backdrop/effects (always rendered in the dark Midnight Club palette).
* **Flutter UI owns:** Splash, Lobby & Invite modals, Paused Match overlay, Match Finished summary, Match History, Options (SFX toggle, Language selector), top/bottom HUD & menu overlays, accessibility-critical controls, and standalone non-Flame reading/utility screens such as the Game Rules post (`lib/features/guide/`, always dark so its cards and panels match the table).
* **Loading states (`Skeletonizer`):** Wrap real layout widgets in `Skeletonizer` (tuned to Midnight Navy shimmer tones `#12283C` → `#1B3A54`) instead of building duplicate skeleton screens.
* **Splash:** Keep `flutter_native_splash` aligned with `#0C1421` (`bgIcon`) and `app_icon_1024.png`, transitioning smoothly into the Midnight Club main menu without white flash frames.
