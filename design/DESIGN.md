# Street Bridge — Design System Foundations

This document is the repository source of truth for **Street Bridge** visual tokens, typography, layout rules, and brand assets. It mirrors the Penpot design library so both humans and AI agents (with or without MCP/vision) can implement the UI accurately.

> **UI Theme Direction:** Dark-first **Evening Midnight Navy** — an atmospheric, focused evening card-club aesthetic with warm amber-gold highlights and twilight cyan accents.
> **In-Game Art Direction (Stage 4.1+):** Clean 2D adult-animation aesthetic inspired by *The Simpsons*, *Futurama*, and *South Park* (bold dark outlines, flat cel-shading / layered cutouts, subtle geometric/pixel charm for lightweight SVG animations) set in a confident late-night high-stakes card room.

---

## 1. App Icon Specification

* **Source Vector:** [`design/assets/app_icon.svg`](assets/app_icon.svg)
* **Exported Raster Master:** [`design/assets/app_icon_1024.png`](assets/app_icon_1024.png)
* **Concept:** Minimalist Twin Card Contours (`W3-A`) — two crisp overlapping playing card outlines (`#0F172A`, `38 px` stroke) on a pure flat white background, featuring a crimson Heart (`#DC2626`) on the back card and a clean solid Spade (`#0F172A`) on the front card.
* **Master Dimensions:** `1024 × 1024` px, full-bleed square (`0 px` corner radius). Platform masks (iOS squircle, Android adaptive circle, desktop/web icons) are applied downstream during asset generation.
* **Background:** Uniform flat `#FFFFFF` (no gradients, no shadows, no yellow/cyan accents).
* **Safe Zone:** All foreground elements remain centered within the inner `66%` adaptive safe circle.

---

## 2. Color Palette

### 2.1 Core Evening Navy Surfaces (Dark-First UI)

| Token | Hex / Value | Usage |
| --- | --- | --- |
| `bg.abyss` | `#080D1A` | Deepest application canvas / scaffold background |
| `bg.icon` | `#FFFFFF` | App icon uniform flat background |
| `bg.dusk` | `#0E172A` | Primary screen surface |
| `surface.card` | `#16223D` | Cards, dialogs, lobby table rows |
| `surface.elevated` | `#1F3056` | Hovered states, active panels, sheets |
| `border.subtle` | `#283B66` | Hairline dividers (`1 px`) and input outlines |
| `overlay.scrim` | `rgba(8, 13, 26, 0.72)` | Modal backdrop scrim |

### 2.2 Brand Accents

| Token | Hex | Usage |
| --- | --- | --- |
| `accent.gold` | `#F5B942` | Primary CTA buttons, selected card border, brand highlights |
| `accent.goldSoft` | `#FFD479` | Primary CTA hover / warm highlight state |
| `accent.twilight` | `#38BDF8` | Active turn indicator, online presence, focus ring |
| `accent.indigo` | `#6366F1` | Secondary brand tint and subtle highlights |

### 2.3 Text & Semantic Statuses

| Token | Hex | Usage |
| --- | --- | --- |
| `text.primary` | `#F1F5F9` | Primary readable text (soft moonlight, avoids harsh pure-white glare) |
| `text.secondary` | `#94A3B8` | Supporting labels, captions, metadata |
| `text.muted` | `#64748B` | Placeholders, disabled labels |
| `status.success` | `#2DD4BF` | Win states, ready status, connected indicators |
| `status.warning` | `#F59E0B` | Turn-timer low warning, reconnect notice |
| `status.error` | `#F43F5E` | Penalties, destructive actions, errors |

### 2.4 Playing Cards & Suits

| Token | Hex | Usage |
| --- | --- | --- |
| `card.face` | `#F8F6F0` | Playing card front (warm ivory for night comfort) |
| `card.faceMuted` | `#EAE4D6` | Secondary / stacked card front tint |
| `card.back` | `#152B56` | Playing card back fill |
| `suit.spade` | `#0F172A` | Spades (`♠`) and classic Clubs (`♣`) |
| `suit.heart` | `#DC2626` | Hearts (`♥`) and classic Diamonds (`♦`) |
| `suit.diamond4c` | `#2563EB` | Diamonds (`♦`) in optional 4-color Bridge deck mode |
| `suit.club4c` | `#15803D` | Clubs (`♣`) in optional 4-color Bridge deck mode |

*(Game table surface tokens will be calibrated alongside gameplay visual concepts in upcoming design steps.)*

---

## 3. Typography

All families are available in both **Google Fonts** (`google_fonts` in Flutter) and **Penpot**.

| Role | Font Family | Weights | Usage |
| --- | --- | --- | --- |
| **Display & Headings** | `Space Grotesk` | `600`, `700` | Screen titles, brand title, round banners, modal titles |
| **UI Body & Controls** | `Plus Jakarta Sans` | `400`, `500`, `600`, `700` | Navigation, buttons, lobby items, body copy, captions |
| **Numeric / Mono** | `JetBrains Mono` | `500`, `700` | Scores, turn timers, room codes (`tabular-nums` to avoid jitter) |

### Type Scale

| Token | Family | Weight | Size / Line Height | Letter Spacing |
| --- | --- | --- | --- | --- |
| `display.lg` | `Space Grotesk` | `700` | `32 px` / `38 px` | `-0.02em` |
| `heading.md` | `Space Grotesk` | `700` | `22 px` / `28 px` | `-0.015em` |
| `heading.sm` | `Space Grotesk` | `600` | `18 px` / `24 px` | `-0.01em` |
| `body.lg` | `Plus Jakarta Sans` | `500` | `16 px` / `24 px` | `0` |
| `body.md` | `Plus Jakarta Sans` | `400` | `14 px` / `20 px` | `0` |
| `label.md` | `Plus Jakarta Sans` | `600` | `14 px` / `18 px` | `0.01em` |
| `caption.sm` | `Plus Jakarta Sans` | `500` | `12 px` / `16 px` | `0.02em` |
| `mono.score` | `JetBrains Mono` | `700` | `18 px` / `22 px` | `0.04em` |
| `mono.code` | `JetBrains Mono` | `500` | `13 px` / `18 px` | `0.06em` |

---

## 4. Layout, Spacing, Radii & Elevation

* **Base Spacing Scale:** `4 / 8 / 12 / 16 / 24 / 32 / 48 px`
* **Corner Radii:**
  * Chips & badges: `8 px`
  * Playing cards (UI preview): `10 px` (aspect ratio `5:7`)
  * Buttons & text inputs: `12 px`
  * Cards & lobby rows: `16 px`
  * Modals & bottom sheets: `24 px`
* **Dark-Mode Elevation:** Build visual hierarchy via stepped navy surfaces (`#0E172A` → `#16223D` → `#1F3056`) paired with a crisp `1 px` top/edge rim (`rgba(255, 255, 255, 0.08)` or `#283B66`) rather than heavy black drop shadows.

### Responsive Breakpoints

| Form Factor | Reference Frame | Width Range |
| --- | --- | --- |
| **Phone** | `390 × 844` | `< 600 px` |
| **Tablet** | `834 × 1194` | `600 – 1024 px` |
| **Web / Desktop** | `1440 × 900` | `> 1024 px` |

---

## 5. Penpot Workspace Structure (Single-Page Category Boards)

All design categories and screens live on a **single Penpot page (`Overview`)**, organized into dedicated top-level container Boards (layers):

* **`Cover`** — Project cover board.
* **`Icons`** — Dedicated category board containing `App Icon - 1024x1024` (full-bleed square, `0 px` radius, flat `#FFFFFF` background, Twin Card Contours `W3-A` vector artwork) and future game/app icons.
* **`Styles`** — Dedicated category board containing Color Palette swatches, Typography Scale specimens, Spacing Scale, Corner Radii, and Responsive Breakpoints.
* **Penpot Local Library:** `23` color assets (`Surface`, `Accent`, `Text`, `Status`, `Card`, `Suit`) and `9` typography styles (`Space Grotesk`, `Plus Jakarta Sans`, `JetBrains Mono`).
* *(Upcoming category/screen boards on the same page)*: `Moodboard` (Stage 4.1), `UI Kit & Modals` (Stage 4.2), individual `Screen - *` boards (Stage 4.3 & Stage 4.4).
