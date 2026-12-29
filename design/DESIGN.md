# Street Bridge — Design System Foundations

This document is the repository source of truth for **Street Bridge** visual tokens, typography, layout rules, reusable UI components, procedural playing cards, and brand assets. It mirrors the Penpot design library so both humans and AI agents (with or without MCP/vision) can implement the UI accurately.

> **UI Theme Direction:** Dark-first **Midnight Club & Neon Cyan** — deep midnight navy surfaces (`#060B16` → `#0E1D31` → `#12283F`), crisp steel-blue pixel-notched borders (`#2F6184` / `#3B6B8F`), luminous ice-cyan UI text & neon accents (`#8AD8F5` / `#38BDF8` / `#7CE8FF`), paired with **`Science Gothic`** game UI typography and **`Roboto`** procedural card ranks.

---

## 1. App Icon Specification

* **Master Asset:** [`design/assets/app_icon_1024.png`](assets/app_icon_1024.png)
* **Concept:** Neon Pixel Four Aces — four fanned pixel-art neon cyan Aces (`♦ ♥ ♠ ♣`) glowing against a deep midnight-navy background (`#0C1421`), unified with the Street Bridge evening club visual identity.
* **Master Dimensions:** `1024 × 1024` px, full-bleed square (`0 px` corner radius). Platform masks (iOS squircle, Android adaptive circle, desktop/web icons) are applied downstream during asset generation.
* **Background:** Uniform deep midnight navy `#0C1421`.
* **Safe Zone:** All four cards remain centered within the adaptive safe area.
* **Launcher Icons:** Android adaptive icons draw the artwork at `72 dp` of the `108 dp` foreground layer, with its outer edge faded into the `#0C1421` background layer so no seam shows under any mask. iOS icons are opaque RGB (the App Store rejects an alpha channel). Web maskable icons scale the artwork to `88%` so the cards stay inside the central `80%` safe circle; `web/manifest.json` uses `#0C1421` for `background_color` and `theme_color`; `favicon.png` is `48 × 48` px with thickened card outlines so it stays legible at `16 px`.

---

## 2. Color Palette (Synced with Main Menu & Game Table)

### 2.1 Core Midnight Surfaces

| Token | Hex / Value | Usage |
| --- | --- | --- |
| `bg.roomDeep` | `#060B16` | Deepest room shadows / scaffold background |
| `bg.icon` | `#0C1421` | App icon uniform midnight-navy background |
| `bg.panelDark` | `#0E1D31` | Main menu container panel interior |
| `surface.hud` | `#12283C` | Top HUD pills (`Guest_8401`) and Exit button fill |
| `surface.button` | `#12283F` | Menu button default fill |
| `surface.buttonHover` | `#183858` | Menu button hover / focused fill |
| `surface.avatarBg` | `#1B3A54` | Guest avatar inner frame fill |
| `overlay.scrim` | `rgba(6, 11, 22, 0.72)` | Modal backdrop scrim |

### 2.2 Borders & Neon Cyan Accents

| Token | Hex | Usage |
| --- | --- | --- |
| `border.button` | `#2F6184` | Stepped pixel-notched menu button border (`3 px`) |
| `border.hud` | `#3B6B8F` | Stepped pixel-notched HUD pill, Exit button & menu container border |
| `accent.neonCyan` | `#38BDF8` | Primary interactive focus border, playable card highlight & neon glow |
| `accent.neonTube` | `#7CE8FF` | Glowing neon cable / tube highlights & selected card border |
| `accent.textCyan` | `#8AD8F5` | Primary button labels, HUD text & Tabler SVG icons |

### 2.3 Text & Semantic Statuses

| Token | Hex | Usage |
| --- | --- | --- |
| `text.primary` | `#8AD8F5` | Primary interactive UI text & HUD labels |
| `text.secondary` | `#A8B8CE` | Status labels (`Online`) and version tags (`v0.2.1`) |
| `text.light` | `#F1F5F9` | High-contrast hover text and headings |
| `text.muted` | `#64748B` | Disabled / hint labels |
| `status.online` | `#22C55E` | Online indicator dot and connected / win states |
| `status.warning` | `#F59E0B` | Turn timer warning / reconnect notice |
| `status.error` | `#F43F5E` | Penalties, destructive actions, errors |

### 2.4 Playing Cards (Standard Black & Red)

| Token | Hex | Usage |
| --- | --- | --- |
| `card.face` | `#F8F6F0` | Playing card front (warm ivory for night comfort) |
| `card.border` | `#1E293B` | Crisp card outer border (`2 px`) |
| `suit.black` | `#0F172A` | Spades (`♠`) and Clubs (`♣`) |
| `suit.red` | `#DC2626` | Hearts (`♥`) and Diamonds (`♦`) |

---

## 3. Typography

All families are available in both **Google Fonts** (`google_fonts` in Flutter) and **Penpot**.

| Role | Font Family | Weights | Usage |
| --- | --- | --- | --- |
| **Game Logo** | `STREET BRIDGE` PNG Master | — | Glowing pixel-art title lockup (`design/assets/main_menu/street_bridge_logo.png`) |
| **Primary Game UI & Controls** | `Science Gothic` | `500`, `600`, `700` | Menu buttons (`Create Table`, `Options`), HUD pills (`Guest_8401`), Exit button, status (`Online`), version tags (`v0.2.1`), game headers (Latin + Cyrillic support) |
| **Playing Card Ranks** | `Roboto` | `700` | Procedural card ranks (`2–10`, `J`, `Q`, `K`, `A`) |
| **Canvas Annotations & Docs** | `Space Grotesk` | `500`, `700` | Penpot board titles, subtitles, artboard captions, design specs |
| **Technical / Dense Lists** | `JetBrains Mono` | `500`, `700` | Compact tabular codes and debug metadata |

### Game UI Type Scale (`Science Gothic`)

| Token | Size / Weight | Usage |
| --- | --- | --- |
| `game.display` | `30 px` / `700` | Screen / modal headings |
| `game.button` | `22–25 px` / `600` | Web / Desktop (`24 px`), Tablet Landscape (`22 px`), Tablet Portrait (`25 px`) menu buttons |
| `game.buttonSm` | `18 px` / `600` | Phone Portrait menu buttons |
| `game.hud` | `14–18 px` / `500` | Top-left `Guest_8401` pill (`17 px` Desktop, `16 px` Tablet Landscape, `18 px` Tablet Portrait, `14 px` Phone) |
| `game.status` | `14–16 px` / `500` | Bottom `Online` and `v0.2.1` labels |

---

## 4. Layout, Procedural Playing Cards & Responsive Breakpoints

* **Base Spacing Scale:** `4 / 8 / 12 / 16 / 24 / 32 / 48 px`
* **UI Controls Style:** Stepped `3 px` pixel-notched rectangular borders (`#2F6184` for menu buttons, `#3B6B8F` for HUD pills & Exit button).
* **Icons:** Official MIT-licensed **Tabler Icons** colored in `#8AD8F5` (`icon_guest_avatar.svg`, `icon_exit.svg`). Primary Main Menu panel uses **3 centered buttons** (`Create Table`, `Game Rules`, `Options`; the `Game Rules` button is implemented in code and not yet drawn on the Penpot artboards) without icons, paired with top-right `Exit` (plus a contextual `Reconnect` + `Leave Match` section only when returning to the Main Menu after a long network disconnect). **Options** contains a single **Sound Effects (SFX)** toggle in MVP (no background music). Public `Active Tables` browsing is omitted in favor of an **Invite Players** modal on the Game Table (`Add Player` progressive 1→2→3 slots, host `Kick` action on seated guests, digit-search dropdown with green Online / red Busy / grey Offline dots, real-time socket invite prompt, 2-minute **Paused Match** reconnect overlay with `End Game Now`, and host `Play Again` dialog after `±125`).

### Procedural Playing Card Specification

Playing cards are designed for **100% procedural rendering** in Flutter / Flame without per-card PNG assets:

* **Dimensions:** `120 × 164 px`, corner radius `8 px`, warm ivory fill (`#F8F6F0`), `2 px` inner border (`#1E293B`).
* **Corner Indices:** Top-left and mirrored `180°` bottom-right rank in **`Roboto` Bold** (`21 px`, `19 px` for `10`) stacked above a `15 × 15 px` suit SVG.
* **Center Emblem:** Identical uniform minimalist centered suit vector (`46 × 46 px`) for all ranks (`2–10`, `J`, `Q`, `K`, `A`).
* **Vector Suit Assets (`design/assets/cards/`):** Only 4 SVGs power the entire 52-card (or 36-card) deck: `suit_spade.svg`, `suit_heart.svg`, `suit_diamond.svg`, `suit_club.svg`.
* **Card Back & Draw Deck (`design/assets/game_table/`):** `card_back.png` (single card back) and `card_deck.png` (isometric draw pile stack placed bottom-left of the table felt during active 2/3/4-player matches; absent in Empty Lobby).
* **Interactive States:** `Default`, `Playable / Hover` (`#38BDF8` border + glow), `Selected (Lifted)` (`#7CE8FF` border + glow, elevated `-10 px`), `Unplayable` (translucent `#060B16` 45% scrim), `Card Back`.

### Responsive Breakpoints

| Form Factor | Reference Frame | Orientation | Width Range |
| --- | --- | --- | --- |
| **Phone** | `390 × 844` | **Portrait Locked** (`portraitUp`) | `< 600 px` |
| **Tablet Portrait** | `834 × 1194` | Portrait | `600 – 1024 px` |
| **Tablet Landscape** | `1194 × 834` | Landscape | `1024 – 1280 px` |
| **Web / Desktop** | `1440 × 900` | Shared Wide Layout | `> 1024 px` |

---

## 5. Penpot Workspace Structure (Single-Page Category & Screen Layers)

All design categories and screens live on a **single Penpot page (`Overview`)**, organized into dedicated top-level container Boards (layers):

* **`Cover`** — Project cover board.
* **`Icons`** — Dedicated category board containing `App Icon - 1024x1024` (Neon Pixel Four Aces on `#0C1421`).
* **`Styles`** — Dedicated category board synced to the Main Menu color palette, `Science Gothic` typography scale, spacing grid, pixel-border spec, and responsive breakpoints.
* **`UI Kit`** — Dedicated reusable component board & Penpot Local Library components (`Brand / Game Logo`, `Panel / Menu Container`, `Button / Menu Default`, `Button / Menu Hover`, `HUD / Guest Pill`, `HUD / Exit Button`, `HUD / Online Status`, `Background / Club Room`).
* **`Playing Cards`** — Dedicated procedural playing-card board showing all 52 uniform minimalist cards (`2–A` across all 4 standard Black & Red suits with `Roboto` Bold ranks), the 4 vector suit icons, and interactive card states (`design/screens/game_table/playing_cards_deck.png`).
* **`Screen - Main Menu`** — Dedicated screen layer containing all 4 responsive 2-button Main Menu artboards (`Web / Desktop 1440×900`, `Tablet Landscape 1194×834`, `Tablet Portrait 834×1194`, `Phone Portrait-Locked 390×844`), the **Incoming Table Invitation** modal artboards (`Desktop 1440×900`, `Phone Portrait 390×844`), the **Options Modal** (`Sound Effects` toggle), and the **Contextual Reconnect State** (`Reconnect` / `Leave Match` post-long-disconnect banner). Exported references live in `design/screens/main_menu/` (`web_desktop.png`, `tablet_landscape.png`, `tablet_portrait.png`, `phone_portrait.png`, `incoming_invite_modal.png`, `incoming_invite_modal_phone.png`, `options_modal.png`, `reconnect_state.png`) and assets in `design/assets/main_menu/`.
* **`Screen - Game Table`** — Dedicated screen layer containing all 4 Game Table scene states (`Empty Lobby`, `2 Players`, `3 Players`, `4 Players` across Desktop, Tablet, and Phone), the **Host Lobby & Invite Players** modal (with anchored digit-search player picker showing 🟢 Online / 🔴 Busy / ⚫ Offline states, `Kick`, `Cancel`, and progressive `Add Player`), the **Guest Lobby** read-only waiting modal, the **Active Match HUD** screens (`Desktop 1440×900`, `Phone Portrait 390×844` showing fanned procedural hand with numbered selection badges `1, 2`, center discard pile, opponent score/loss pills, and flanking `Pass Turn` / `Play Turn` controls), the **Paused Match Overlay** (`02:00` countdown + `End Game Now`), the **Jack Suit Picker Modal** (4 vector suits), the **Match Finished Overlay** (`±125` standings, `tableLosses`, `Kick`, `Play Again` / `Close Table`), reusable source layer Library Components (`Game / Room Background`, `Game / Table Empty Lobby`, `Game / Table 2 Players`, `Game / Table 3 Players`, `Game / Table 4 Players`, `Game / Card Back`, `Game / Card Deck`), and a clearly marked non-export Layout Prototype visual reference. Exported references live in `design/screens/game_table/` and assets in `design/assets/game_table/`.
