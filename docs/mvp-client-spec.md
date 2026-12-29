# Street Bridge — MVP Client Architecture, UI & Entities Specification

This document is the authoritative functional and architectural specification for the **Street Bridge** Flutter + Flame client (`lib/`). It defines every MVP screen, modal, user flow, Flame canvas boundary, Clean Architecture feature module, `@freezed` entity, Single-State BLoC, UseCase, local storage table, localization namespace, and UI-tree `Semantics` identifier.

> **Companion Specs:**
> * Backend HTTP API, Entities & Realtime WebSockets: [`docs/mvp-backend-spec.md`](mvp-backend-spec.md)
> * Street Bridge 36-Card Rules: [`docs/game-rules.md`](game-rules.md)
> * Visual Tokens, Breakpoints & Procedural Cards: [`design/DESIGN.md`](../design/DESIGN.md) and [`skills/project/design-system.md`](../skills/project/design-system.md)
> * Flutter & Flame Implementation Rules: [`skills/project/architecture.md`](../skills/project/architecture.md) and [`skills/project/flame-engine.md`](../skills/project/flame-engine.md)

---

## 1. Session Lifecycle & Platform Rules

### 1.1 Persistent Anonymous Guest Identity
* **MVP Auth Rule:** The same device/browser profile is always the **same anonymous guest**. On every cold launch (including after **`Exit`** or a Web reload) the client reuses the Firebase user persisted by the SDK (Android/iOS native storage, Web IndexedDB) — keeping the same Firebase UID and the same `Guest_XXXX`. On Web the client first waits for the SDK to restore the persisted user (`authStateChanges().first`, `5s` timeout).
* The stored session is validated once per launch with a forced ID-token refresh. `FirebaseAuth.instance.signInAnonymously()` is called **only** when no user is stored or the stored one is permanently invalid (`user-not-found`, `user-disabled`, `user-token-expired`, `invalid-user-token`, `user-mismatch`, `invalid-credential`); transient errors such as `network-request-failed` keep the identity and show the Splash **`Retry`** card.
* After the session is resolved, the client calls `POST /functions/v1/profiles/ensure` (idempotent per UID) to obtain the server-guaranteed unique 4-digit **`Guest_XXXX`** profile. The response is the source of truth and overwrites a local cache (`userId`, `guestCode`, `displayName`, `createdAt` in `ReactivePreferences`); the cache only drives an instant **"Welcome back, `Guest_XXXX`"** hint on Splash and is discarded when it belongs to a different UID.
* **Known limits (guest):** uninstalling the app, clearing app/site data, or switching browser/device creates a new anonymous guest unless the player signs in to a registered account (§1.2).
* **In-Memory Survival During Brief Backgrounding / Network Drops:** While the app process remains alive (e.g., temporary Wi-Fi/cellular drop or briefly switching apps), the same Firebase UID stays active so **short auto-reconnect (`< 15s`)** and **Main Menu manual Reconnect (`<= 120s`)** work seamlessly. Because the UID also survives a full relaunch, a player who killed the app can return through the same Main Menu Reconnect while the match is still paused.
* **Backgrounded = Disconnected (Android/iOS):** `RealtimeLifecycleBinder` suspends every Realtime channel when the app is paused (presence leaves, so other players pause the match after the `15s` grace window) and restores them on resume. Web/desktop keep their channels while hidden.
* **Resync After Any Channel Drop:** When `table:<tableId>` is subscribed again after a drop or suspension, the client calls `POST /game/:matchId/resume` and applies the returned view. `403 FORBIDDEN` (removed while away) returns the player to the Main Menu; `409 MATCH_NOT_PAUSED` reloads `GET /game/:matchId/state`. A Realtime `Unauthorized` on the table channel first gets a bounded token refresh (see the Realtime token gate below); only if it is still denied does the client emit `realtime_channel_access_denied` and run the same resync, leaving the table/hand channels solely on `FORBIDDEN`. Older snapshots never overwrite a newer `stateVersion` of the same match.
* **Realtime Token Gate:** private channels are never joined without a Realtime token. `RealtimeAuthGate` retries `POST /profiles/realtime-token` with backoff (`0.5 s`, `1 s`, `2 s`, `4 s`, `8 s`, `15 s`, then every `30 s`, logging `[Realtime] no realtime token (attempt n)`), applies the token with `realtime.setAuth(token)` and only then subscribes. Joins run in the background, so callers (Main Menu, Lobby, lifecycle queue) are never blocked by a slow or failing token endpoint, and `getToken()` never returns an expired cached token. On `Unauthorized` (also `InvalidJWTToken` / `Token has expired`) the channel is removed at once (stopping `realtime_client`'s endless rejoin), the cached token is dropped, a new one is fetched and applied, and the channel is resubscribed — at most `3` times per scope, the budget resetting after a successful subscribe. Per scope: `presence:players` / `user:<uid>` give up for the session after the budget; `table:<id>` emits `realtime_channel_access_denied` (game resync, see above) and keeps retrying in slow rounds (every `30 s`, max `10` rounds); `hand:` is left (a finished match's hand topic is legitimately denied).
* **Session Guard:** `GoRouter` redirects every route except `/splash` to Splash until a guest session exists, so a Web reload on a deep link (e.g. `/#/menu`) always signs in first.
* **Platform Safety Guards:**
  * Android / iOS / Web: full Firebase Anonymous Auth + Analytics + Supabase Realtime.
  * Crashlytics: enabled only on `!kIsWeb && (Android || iOS)`, see §1.4.
  * Linux Desktop: Firebase Flutter SDKs are unsupported; guarded cleanly via `FirebaseConfig.isPlatformSupported` (for local UI layout preview only).
  * Phone Portrait Lock: enforce `DeviceOrientation.portraitUp` when `shortestSide < 600 px`; allow free orientation on tablets and resizing on Web/Desktop.

### 1.2 Registered Accounts & Guest History Import (Stage 10.0)
* **Anonymous guest stays the default entry.** Accounts are optional: email + password, Google, or Apple through Firebase Auth. All Firebase / `local_auth` calls live behind `AccountRepository` and `BiometricRepository` (data layer); widgets and BLoCs only call UseCases.
* **Prepare:** before any account flow `PrepareAccountUpgradeUseCase` keeps the guest ID token in memory and fetches `GET /profiles/history-count` (`N`).
* **Register (email + password + nickname):** nickname checked live via `GET /profiles/nickname-available`. If `N > 0` a dialog asks `You played N matches as a guest. Add them to your account?` — **Yes** → `linkWithCredential` (same UID, history and `table_losses` stay); **No** → a brand-new account/UID (guest data is orphaned). `N = 0` links silently. Then the ID token is force-refreshed, `POST /profiles/register` runs and a verification email is sent.
* **Sign in (existing email account):** if the result is a different UID and `N > 0`, the same **one-time** dialog `You played N matches as a guest. Add them to your account?` — **Yes** → `POST /profiles/merge-guest`; **No** → discarded (never offered again, the anonymous user is gone after sign-in).
* **Google / Apple:** with `N > 0` the same Yes/No question is asked **before** the provider sheet. Yes → link the provider to the guest UID; on `credential-already-in-use` sign into the existing account and `merge-guest`. No → plain sign-in. Google (Android, iOS, Web): `google_sign_in` on Android/iOS, Firebase popup on Web. Apple (**iOS only**, native Firebase provider flow; hidden on Android, Web and Linux, and refused by the data layer elsewhere). Both buttons carry the provider logo (`assets/icons/icon_google.svg`, `icon_apple.svg`) and need owner console setup (Firebase providers, Android SHA fingerprints, iOS URL scheme + Sign in with Apple capability).
* **Nickname screen (`/account/nickname`):** a signed-in non-anonymous user without a registered profile (first Google/Apple sign-in, interrupted registration → `409 REGISTRATION_REQUIRED` from `/ensure`) must pick a nickname (`^[A-Za-z0-9_]{3,16}$`, `Guest_` / `Bot_` reserved, case-insensitive unique) before reaching `/menu`; a deferred accepted import runs after `/register`.
* **Log out:** Options → `Log out` → confirm → sign out, then a brand-new anonymous `Guest_XXXX` is created and the menu works as a fresh guest. Resets the biometric-offer flag.
* **Biometric unlock (Android/iOS with biometrics or device PIN; never Web/Linux):** after the **first** successful sign-in on a device the Splash shows a card `Sign in with Face ID / fingerprint next time?` once (reset on logout). **Enable** → one system prompt → toggle on; **Not now** → Main Menu toast `You can change this anytime in Settings.` With the toggle on and a persisted registered session, a cold start shows the system prompt on Splash **before the session is used**; cancel/fail → `Session Locked` card with `Unlock` (retry) or `Sign in again` (logs out → new guest). Implemented with `local_auth` behind `BiometricRepository`; the toggle lives in `ReactivePreferences`.
* **Credential policy:** the app never stores passwords or tokens itself; the Firebase SDK persists the session. Forms use `AutofillGroup` + `autofillHints` (email/username, `password` / `newPassword`, `newUsername`) so the OS password manager (Android Credential Manager / browser) offers to save and fill.

### 1.3 Screen Wake & Audio Lifecycle
* Enable `wakelock_plus` while on `/table/:tableId` during an active/paused match; release on dispose or navigation to `/menu`.
* Preload short SFX assets (`card_deal`, `card_play`, `card_draw`, `turn_bell`, `bridge_fanfare`, `invalid_move`, `invite_ping`, `match_win`, `match_lose`) via `FlameAudio.audioCache.loadAll(...)`.
* **No background music in MVP.** **Sound Effects (SFX)** is the only audio setting in Options, persisted in `ReactivePreferences` (Options also holds the separate **Language** selector, see §2.4).

### 1.4 Crash Reporting (Stage 10.10)
All Crashlytics calls live behind `CrashReportingService` (`lib/core/crash/`); Web, Linux, a missing Firebase configuration and a failing SDK get a no-op.

| Build | Collection |
| --- | --- |
| Any debug build | Off (the SDK flag is also written as `false`) |
| `prod`, profile / release | On |
| `dev`, profile / release | Off; opt in with `--dart-define=CRASHLYTICS_ENABLED_IN_DEV=true` |

`dev` is off by default because both flavors share one Firebase app: local QA noise would distort the prod crash-free rate.

* **Fatal:** uncaught Flutter errors (except `silent` ones) and uncaught async errors. The console output of Flutter and the engine stays as it is.
* **Non-fatal:** errors passed to `Talker.handle` and error-level logs, each distinct one once per app session. `isExpectedError` drops normal outcomes: offline and timeouts, rules rejections, `VERSION_CONFLICT`, `MATCH_PAUSED`, other backend `4xx`, wrong credentials and a cancelled sign-in. Backend `5xx`, unreadable responses, storage failures, a session rejected after a token refresh and programming errors are reported. Use `Talker.warning` or lower for anything that must not become a report.
* **Context:** the custom keys `flavor` and `screen` (route pattern such as `/table/:tableId`, never the real ID). Firebase Analytics events are attached automatically as breadcrumbs, so the same privacy rules apply to their parameters.
* **No personal data:** no user ID is set. Exceptions are reduced to type and code, programming errors to their first line without the invalid value, and e-mails, tokens, UIDs, table IDs and `Guest_XXXX` codes are redacted. Free text cannot be recognised as a nickname, so never put player data or cards into error or log messages.
* **Readable stack traces:** Dart code is built without `--obfuscate`, so Dart frames need no symbols. Flutter enables R8 for release builds; the Crashlytics Gradle plugin uploads `mapping.txt` during `flutter build apk --release` whenever `google-services.json` exists, which `scripts/build-release-apk.sh` guarantees for signed builds. No extra CI secret is needed. Adding `--obfuscate` later would also require `firebase crashlytics:symbols:upload`. Native (NDK) crashes are not collected.

---

## 2. Screen & Modal Functional Specification

### 2.1 Route Map (`GoRouter` in `lib/core/router/app_router.dart`)

| Route | Screen Widget | Purpose | Guards / Entry Behavior |
| --- | --- | --- | --- |
| `/splash` | `SplashScreen` | Cold-start auth, profile provisioning, SFX preload | Auto-redirects to `/menu` once `GuestProfile` is ensured and `presence:players` + `user:<uid>` connect |
| `/menu` | `MainMenuScreen` | Midnight Club Main Menu + live Online status + contextual Reconnect | Listens globally for `invite_received` on `user:<uid>` |
| `/menu/rules` | `GameGuideScreen` | Player guide: the game rules as one scrolling post | Opened by **`Game Rules`** in the Main Menu. Nested under `/menu`, so the menu stays alive below it and system / browser back returns there |
| `/table/:tableId` | `GameTableScreen` | Unified Flame Game Table canvas + Flutter overlays (Lobby, Active Match, Paused Match, Match Finished) | Redirects to `/menu` if table is `closed` or player is kicked |
| `/account` | `AccountScreen` | `Sign in` / `Register` tabs (email + password, + nickname when registering), forgot password, Google / Apple buttons | Reached from the Main Menu guest pill and Options → Account; guest import dialog is shown from here |
| `/account/nickname` | `NicknameScreen` | Pick a nickname for a signed-in account without a registered profile | Redirect target when `/profiles/ensure` returns `409 REGISTRATION_REQUIRED`; `Sign out` returns to a new guest |
| `/history` | `MatchHistoryScreen` | Completed (`±125`) match history list | Accessible from Main Menu history icon/trigger (or post-match); offline-cached via Drift |

### 2.2 Splash Screen (`/splash`)
* Matches native splash background `#0C1421` (`AppColors.bgIcon`) + centered `app_icon_1024.png` to eliminate white flash frames.
* Executes sequential bootstrap steps:
  0. If biometric unlock is enabled and a registered session is persisted, show the system biometric/device-PIN prompt first; on cancel/fail show **`Try again`** and **`Sign in again`** (logs out → new guest). The session is not used until unlock succeeds.
  1. Show the cached `Guest_XXXX` ("Welcome back, …") if one exists, then restore the persisted anonymous Firebase user (signing in anonymously only when none/invalid — see §1.1).
  2. Call `POST /profiles/ensure` → receive `GuestProfile` (`Guest_XXXX`) and refresh the local profile cache.
  3. On `/menu`, call `GET /tables/current` to surface any seat or paused match left over from a previous launch.
  4. Subscribe to `presence:players` (track `availability: 'online'`) and `user:<uid>`.
  5. Navigate via `context.go('/menu')`.
* On network failure during splash: display Midnight Club pixel-notched error card with **`Retry`** button.

### 2.3 Main Menu Screen (`/menu`)
* **Visual Layer:** Flame atmospheric Midnight Club backdrop (`#060B16` room + subtle neon ambient pulse) beneath a responsive Flutter HUD overlay matching `design/screens/main_menu/` across all 4 breakpoints.
* **Top HUD Bar:**
  * **Top-Left:** Pixel-notched profile pill (Tabler avatar SVG + `displayName`: `Guest_XXXX` for guests, the nickname for registered accounts). **Tappable for guests only** — opens `/account`; non-interactive for registered accounts.
  * **Top-Right:** Pixel-notched **`Exit`** button (Tabler exit SVG).
    * If the user is seated at a table or has an active/paused match awaiting reconnect, tapping **`Exit`** first calls `POST /tables/:tableId/leave` (immediately ending the wait for other players) before untracking Presence and closing the app (`SystemNavigator.pop()` on mobile/desktop; "refresh to continue" notice on Web). Exit **never signs out**: the next launch returns as the same guest.
* **Center Menu Panel (`bgPanelDark` `#0E1D31` + `3 px` pixel-notched border):**
  * **Primary Buttons (ONLY 3 buttons, centered text, no icons):**
    1. **`Create Table`** — disabled while an active reconnectable match exists, while still seated at a table, or while offline. Calls `POST /tables`, updates `presence:players` to `in_table`, and navigates to `/table/:tableId`.
       * **`Return to Table`** replaces it when `GET /tables/current` reports an open `activeTable` without a reconnectable match (e.g. the app was killed while waiting in a lobby). It navigates back to `/table/:tableId`, where the player can continue or **`Leave`** — so a stale seat never blocks `POST /tables` (`409 ALREADY_IN_TABLE`).
    2. **`Game Rules`** — opens the player guide (`/menu/rules`, §2.8). Needs no connection; disabled only while the menu is busy.
    3. **`Options`** — opens the **Options Modal**.
  * **Contextual Reconnect Section (hidden by default; shown ONLY after a long disconnect while the player's paused/active match is still alive):**
    * Displays highlighted status banner (`"Match in progress — paused"`).
    * **`Reconnect`** button — calls `POST /game/:matchId/resume`, updates Presence to `in_table`, and navigates straight back into `/table/:tableId`.
    * **`Leave Match`** secondary button — calls `POST /tables/:tableId/leave` so the player can abandon the table directly from Main Menu and immediately return to `online` status (and unblock remaining players).
* **Bottom Status Bar:**
  * **Bottom-Left:** Connection dot + label (`Online` 🟢 `#22C55E`, `Reconnecting...` 🟡 `#F59E0B`, `Offline` ⚫ `#64748B`).
  * **Bottom-Right:** Full app version + build number from `package_info_plus`, formatted `v<semver> (<build>)` (e.g., `v1.0.1 (15)`; fallback `v1.0.0` if unavailable). Identifier `menu_app_version`.
  * **Center (Web only):** two square pixel-notched icon buttons (`PixelIconButton`, the same control as `Exit`, with tooltip): **GitHub** (`menu_github_button`) opens `https://github.com/DmytroKutko/street_bridge`, **YouTube** (`menu_youtube_button`) opens the public `Street Bridge` playlist `https://www.youtube.com/playlist?list=PLGDxsJl_AiSM`. Each opens a new browser tab; a failed launch is only logged. On phone widths they sit in their own row above the status and version. Android, iOS and Linux do not show them. Both URLs live in `ProjectLink` (`lib/features/menu/domain/entities/project_link.dart`).

### 2.4 Options Modal (Flutter Overlay)
* Dark scrim (`rgba(6, 11, 22, 0.72)`) + pixel-notched Midnight Navy dialog (`#0E1D31`).
* **Sound:** **`Sound Effects`** toggle (`On` / `Off`) bound to `SettingsBloc` → `ReactivePreferences` (`sfxEnabled`). *(No music volume slider or music toggle in MVP.)*
* **Language:** row between the Sound Effects row and the Account section showing the active language as flag + native name + chevron (identifier `options_language_selector`). Tapping it opens the picker with the concrete languages only (`English`, `Українська`, each with its flag; no "System" entry; options `options_language_option_en` / `options_language_option_uk`, semantics `selected` on the active one): a bottom sheet (`options_language_sheet`, scrollable list) on Android / iOS phones and tablets, an anchored dropdown on Web / desktop. Until the player picks a language the app follows the device (Ukrainian devices → Ukrainian, anything else → English) and the row shows that concrete language. Language names are never translated. The choice is persisted in `ReactivePreferences` (`appLanguage`) and applied live at the root app (no restart; `LocaleRebuildScope` re-translates the whole tree while keeping state); `bootstrap` passes it as the start locale so the first frame is already in the chosen language.
* **Account section (Stage 10.0):**
  * **Guest:** **`Sign in / Register`** button → `/account`.
  * **Registered:** nickname + email (`Email not verified · Resend` while unverified), **biometric switch** (only on supported devices, Android/iOS), **`Log out`** (confirmation dialog) → new anonymous `Guest_XXXX`.
* **Version line:** subtle, read-only line `Version v1.0.1 (15)` below the Account section and above `Close` (identifier `options_app_version`). The version string is passed in from the Main Menu's already-loaded value (no extra plugin call).
* **`Close`** button to dismiss.

### 2.4.1 Account Dialogs
* **Guest import dialog:** `You played N matches as a guest. Add them to your account?` (register / sign in / social) with **Yes, add them** / **No** (§1.2).
* **Biometric offer dialog:** `Sign in with Face ID / fingerprint?` with **Enable** / **Not now**; shown once per device after the first sign-in, never on Web/Linux.

### 2.5 Incoming Invite Modal (Global Listener on `user:<uid>`)
* Triggered whenever `invite_received` arrives while the user is on `/menu` (and not already seated at a table).
* Displays:
  * Heading: `"Table Invitation"`
  * Body: `"Guest_XXXX invited you to a table"`
  * Expiry indicator (5-minute TTL)
  * **`Accept`** button → calls `POST /tables/invites/:inviteId/respond { action: "accept" }`, updates Presence to `in_table`, navigates to `/table/:tableId`.
  * **`Decline`** button → calls `POST /tables/invites/:inviteId/respond { action: "decline" }`, dismisses modal.
* Auto-dismisses with subtle toast if `invite_cancelled` arrives or invite expires (`410 INVITE_EXPIRED`).

### 2.6 Game Table Screen (`/table/:tableId`) — 4 Unified States

`GameTableScreen` hosts a single persistent `GameWidget<StreetBridgeGame>` (Flame Canvas) with Flutter overlays toggled reactively by `GameBloc` / `LobbyBloc` state.

#### State A: Lobby Overlay (`tables.status == 'waiting'`)
* **Flame Background:** `Empty Lobby` table scene (no draw deck visible yet) transitioning seat silhouettes cleanly as players join (`2 / 3 / 4 Players`).
* **Host View — Invite Players Modal:**
  * **Seated Players List:**
    * Seat `0`: Host (`Guest_XXXX (Host)`).
    * Seats `1..3`: Seated guests (`Guest_XXXX`) each with a destructive **`Kick`** icon/button (`POST /tables/:tableId/kick`).
    * **Bot rows** (`lobby_bot_row_<seatIndex>`): a server-side bot (`Bot_XXXX`, synthetic `bot:XXXX` id) shows a robot icon (`lib/core/widgets/bot_icon.dart`) next to its name and a destructive **`Remove`** button for the host (same `lobby_kick_player_<seatIndex>` id and `POST /tables/:tableId/kick`, the backend accepts `bot:XXXX`).
  * **Pending Invites Rows:** Shows invited `Guest_XXXX` (`Pending...`) with a **`Cancel`** button (`DELETE /tables/:tableId/invites/:inviteId`).
  * **Progressive `Add Player` Buttons (max 3 opponent slots total = seated guests + pending invites + visible `Add Player` buttons):**
    * Initially displays **1 `Add Player` button**.
    * Once 1st opponent is invited or seated, a **2nd `Add Player` button** appears below it.
    * Once 2nd opponent is invited or seated, a **3rd (final) `Add Player` button** appears below it.
    * Once all 3 opponent slots are occupied (4 players total), no `Add Player` button is shown.
  * **Player Picker Dropdown (opened on tapping `Add Player`):**
    * **`Add Bot`** button (robot icon, `lobby_add_bot_button`) above the search input: enabled only while an opponent slot is open (`openInviteSlotCount > 0`) and no action is in flight. Dispatches `AddBotRequested` → `POST /tables/:tableId/bots`, seats the bot in the next open slot and closes the picker.
    * **One-time bots notice:** the first bot ever added on the device opens the dialog `bots_notice_dialog` — title `Playing with bots`, body `Matches with bots don't count toward rating but are saved in history.`, button `Got it` (`bots_notice_ok_button`, dispatches `BotsNoticeDismissed`). Shown once per device (`lobby_bots_notice_shown` in `ReactivePreferences`, claimed atomically by `ClaimBotsNoticeUseCase`).
    * Top numeric search input (`keyboardType: TextInputType.number`, max 4 digits): filters `Guest_XXXX` players immediately from the **1st digit** typed (host does not need to type `Guest_`). Calls `GET /profiles/search?digits=...` (with `restartable()` debounce `150 ms`) and merges results with live `presence:players`.
    * Each row shows `Guest_XXXX` + status dot + label:
      * 🟢 **`#22C55E` Online** — enabled; tapping sends `POST /tables/:tableId/invites`.
      * 🔴 **`#F43F5E` Busy (In Table)** — disabled (`onTap: null`, muted row styling).
      * ⚫ **`#64748B` Offline** — disabled (`onTap: null`, muted row styling).
  * **Footer Actions:**
    * **`Start Game`** — enabled ONLY when `seatedPlayers.length >= 2` (2 to 4 players; bots count, so a solo host with 1–3 bots can start). Calls `POST /tables/:tableId/start`.
    * **`Close Table`** — calls `POST /tables/:tableId/close`, returning everyone to `/menu` (guests see the toast `"Table was closed by the host."`; the `"Host disconnected — table closed"` toast is reserved for a host who dropped).
* **Guest View — Waiting in Lobby Modal:**
  * Displays current seated players (`Guest_XXXX`, Host badge on seat 0; bot rows `lobby_bot_row_<seatIndex>` show the robot icon and a read-only `BOT` badge, never `Remove`) and status message `"Waiting for host to start the game..."`.
  * Displays **`Leave Table`** button (`POST /tables/:tableId/leave`) to return to `/menu` (`online`).
  * Also shown automatically after a mid-match abort caused by *another* guest leaving/disconnecting (remaining guests stay seated in Lobby while host decides whether to invite a replacement or start).

#### State B: Active Match (`tables.status == 'playing' && matchStatus == 'in_progress'`)
* **Flame Canvas Owns:**
  * Responsive 2/3/4-player card table felt and seat anchors.
  * Isometric draw deck (`card_deck.png`, bottom-left) with remaining card count badge; tapping dispatches `DrawCardRequested` when it is the local player's turn and `!hasDrawnThisTurn` (or when `uncoveredSixPending`).
  * Central discard pile showing top procedural card and consecutive same-rank badge (`×2`, `×3`, `BRIDGE!` flash on `×4`). A Flutter layer (`DiscardPileOverlay`, positioned from `TableLayoutMetrics`) sits over the Flame pile:
    * **Declared suit badge** (`game_declared_suit`): while a Jack is on top, a card-face tile with the declared suit's glyph in its card colour (`#0F172A` spades / clubs, `#DC2626` hearts / diamonds) and a neon-tube border sits directly under the pile (`28 px` phone, `34 px` otherwise; read-only, `IgnorePointer`). Its `Semantics` label names the suit in the current language (`game.declared_suit`: `Suit in play: Hearts` / `Масть у грі: Чирви`). There is no text label for the suit.
    * **Last move panel** (`game_discard_pile` tap target over the top card → `LastMoveToggled`): a small non-blocking panel (`game_last_move_panel`, `IgnorePointer`, no barrier) opens just above the pile, clamped to the viewport, so it never covers the hand, the draw deck or the action buttons. It shows `LAST MOVE`, the player (`(You)` suffix for the viewer, robot icon for bots) and the cards of that play as mini cards in play order, plus the declared suit for a Jack finish. Data: `GameState.lastPlayedMove` is the last `CardsPlayedEvent` of the `events` the backend already returns (move receipts, bot-move replies, `turn_resolved`); no extra endpoint. It is reset on a new match / round, and shown only while its last card is still the top discard card (`lastMoveOnDiscard`), otherwise the panel says `This move was not received` (e.g. after a reconnect that skipped the events). It hides on a second tap, after `5 s` (`LastMoveHidden`), or when a new move arrives (any new event batch or a newer `state_version`).
  * Opponent fanned card backs (`card_back.png`) + live card count badges at top / left / right table edges.
  * Bottom local player procedural fanned hand (`120 × 164` aspect ratio, `Roboto` Bold corner ranks, 4 vector suit SVGs):
    * Computes local legal hints instantaneously via pure Dart `getSelectableNextCards()` (strict parity with backend `_shared/game_rules/`).
    * **Playable next cards:** `#38BDF8` border + cyan glow.
    * **Selected cards (in draft sequence):** `#7CE8FF` border + `-10 px` vertical lift + circular **sequence order badge (`1`, `2`, `3`, ...)**; tapping the last selected card deselects it (LIFO undo), or tapping any earlier card truncates after it.
    * **Unplayable cards:** `#060B16` `45%` scrim.
  * Smooth Flame Effects (`MoveEffect`, `RotateEffect`, `ScaleEffect`, `OpacityEffect`) driven by `TurnEvent`s (`cards_played`, `card_drawn`, `penalty_applied`, `deck_reshuffled`, `round_ended`).
* **Flutter HUD Overlay Owns:**
  * **Opponent & Self Score Pills:** `Guest_XXXX`, current `matchScore` (e.g., `45 / 125`), cumulative `tableLosses` badge (e.g., `L: 2`), active turn neon cyan ring, and connection indicator dot. A bot seat (`isBot`) shows a robot icon instead of the dot and is always treated as connected: bots never join Realtime Presence, so presence deltas never start a grace window or pause for them.
    * **Placement (`OpponentPills`):** each opponent pill hangs right above its own character and is centered on the head (anchors normalized to the table sprite in `TableLayoutMetrics`), so it follows the table at any window size. The layout uses the pills' real sizes: a side pill too wide for its spot slides outwards, stays inside the viewport and never covers the other pills, the HUD row, faces or cards; long names first shrink by up to `15 %`, then get an ellipsis. In short windows the table sprite scales down to keep room for the top pill, and on very small tables the three pills stand side by side.
  * **Bot turns (client-paced):** the server plays bots, but Edge Functions cannot schedule work, so while a bot holds the turn (`GameBloc` `BotTurnTicked`, only when in progress and no round-summary gate) the host client calls `POST /game/:matchId/bot-move { expected_version }` after `1 s` and every other human after a `3 s` fallback; a non-advancing tick is retried no faster than every `3 s`. The server is idempotent per `expected_version` and plays exactly one bot command per call, so consecutive bot moves are ~`1 s` apart; the reply is applied like a move receipt (events animated once, never replayed after the Realtime `turn_resolved`).
  * **Top-Right Compact Controls:** Sound toggle icon + **`Leave Table`** (or **`Close Table`** for host) with confirmation dialog.
  * **Bottom Turn Action Bar (visible on local player's turn):**
    * **`Play Turn`** — enabled strictly when local `canCommitTurn(round, draftCards)` is `true` (never allows committing an uncovered `6`). If final card is a Jack (`J`), opens the **Jack Suit Picker Modal** first; otherwise submits `POST /game/:matchId/play-turn` with a freshly generated `move_id` UUID and `expected_version`.
    * **`Clear`** — clears current draft selection (`draftCards.isNotEmpty`).
    * **`Draw`** — enabled when `!hasDrawnThisTurn || uncoveredSixPending`.
    * **`Pass Turn`** — enabled ONLY when `hasDrawnThisTurn && !uncoveredSixPending && draftCards.isEmpty`.
    * **Move submit lock & ignored input:** `isSubmittingMove` is tied to the `moveId` of the move in flight; a late reply of an earlier move never releases the lock of a newer one. A snapshot whose `stateVersion` equals (or is older than) the one already held — typically the HTTP move receipt arriving after `player_state_synced` — is not re-applied: it keeps `draftTurn` and the suit picker, plays the receipt's events once if they were not animated yet, and only releases the lock of its own move. Card taps, `Play Turn`, suit pick, `Draw` and `Pass Turn` are checked for a move in flight and for not my turn (card taps and `Play Turn` also for an open suit picker); an ignored input is logged to Talker (`[Game] <action> ignored: <reason>`), plays the invalid sound and shows a short hint floating over the table (`InputRejectionHint`, `IgnorePointer`, `game_input_hint`, cleared after `1.5 s`; `game.input_ignored.move_in_flight` "Sending your move…", `not_your_turn` "Wait for your turn", `suit_picker_open` "Choose a suit first"; the same hint is not repeated within `2 s`). Rule refusals (card not playable, nothing to commit) only play the invalid sound and log at debug level.
    * **Draw / Pass hint:** when it is the local player's turn and there is no legal complete turn (`hasAnyLegalTurn` in `domain/rules/legal_turn_finder.dart`; a `6` that cannot be covered is not a legal turn), `Draw` (before drawing) or `Pass Turn` (after drawing) shows a slow (`2.4 s`) breathing dark-blue inner fill (`AppColors.surfaceButtonHint #1E40AF`); the fill is static when the OS reduce-motion setting is on. `Semantics` value is `hint` while active.
    * **Wide layouts (Web / Desktop / tablet landscape):** the four buttons form one **2×2 cluster docked bottom-right** — `[Clear | Draw]` over `[Pass | Play]` (≈`196–220 × 58 px`, `64 px` tall at width `>= 1600`); empty slots keep `Pass` / `Play` positions stable and the hand is kept clear of the cluster. Phone / portrait layout is unchanged.
  * **Jack Suit Picker Modal:** 4 pixel-notched suit buttons (`♠ Spades`, `♥ Hearts`, `♦ Diamonds`, `♣ Clubs`) triggered upon committing a sequence ending in `J`.
  * **Round Summary Modal (`RoundSummaryBanner`, blocking, not dismissible by tapping outside):** Shows round end reason (`Empty Hand`, `Bridge!`, `Deck Exhausted`), Jack finish bonus (`-20`), exact `+125 → 0` reset highlight, and updated round deltas. Every player row has a **cards line**: the cards left in that hand, or, for the player who emptied their hand, a `LAST MOVE` label followed by their final move in play order; `No cards left` when empty (Bridge / Deck Exhausted have no last move). Flow: **`Continue`** (`round_summary_continue_button`) dispatches `RoundContinueRequested` → `POST /game/:matchId/round/continue`; afterwards the button reads `Waiting…` (disabled), `Waiting for: <names>` (`round_summary_waiting_label`) lists players who have not confirmed, and a countdown `Next round starts in {N}s` (`round_summary_countdown`) runs from the server `deadline_at` (server-time synced, `60s`). When it reaches `0` the client sends Continue itself (retry every `3s` while still waiting; absorbs clock skew), and the backend auto-confirms silent seats at the deadline. Bot seats auto-confirm at once, so the waiting list and the countdown only involve humans (a solo host with bots confirms alone). New hands appear only after the server deals (`round_started` / `player_state_synced`); the modal then hides automatically.
  * **Short Unstable Network Banner (`< 15s`):** Non-blocking amber `#F59E0B` top strip (`"Connection unstable — reconnecting..."`) while client attempts silent auto-reconnect.

#### State C: Paused Match Overlay (`matchStatus == 'paused'`)
* Triggered on receiving `match_paused` (or `409 MATCH_PAUSED`).
* Blocks all Flame card input behind `overlayScrim` (`rgba(6, 11, 22, 0.72)`).
* Displays:
  * Heading: `"Game Paused"`
  * Message: `"Waiting for Guest_XXXX to reconnect..."`
  * Live server-synced countdown timer (`02:00` → `00:00`) calculated from `pauseExpiresAt - (now + clockSkew)`.
  * Action button: **`End Game Now`** — available to **every remaining connected player** (host OR guest). Calls `POST /game/:matchId/abort { reason: "user_decision" }`.
* If countdown hits `00:00`, client automatically calls `POST /game/:matchId/abort { reason: "disconnect_timeout" }` (idempotent across clients).
* On `match_resumed`: overlay dismisses cleanly and gameplay continues.
* On `match_aborted` (guest dropped): host and remaining connected guests transition immediately to **State A (Lobby Overlay)** with remaining seats intact; the removed guest (if online) returns to `/menu`.
* On `table_closed` (host dropped): all players navigate to `/menu` with toast `"Host disconnected — table closed"`.

#### State D: Match Finished Overlay (`tables.status == 'match_finished'`)
* Triggered on `match_ended` (`score > +125` or `score < -125`).
* Displays:
  * Match result banner (`Match #N Finished` — winner / loser highlight).
  * Scoreboard table: each seated player's `displayName`, final `matchScore`, updated cumulative `tableLosses` (`L: X`), and the same cards line as the round summary (remaining hand, or `LAST MOVE` for an empty-hand finish) taken from `view.round_end`.
  * **Host Controls:**
    * **`Play Again`** (primary, enabled when `seatedPlayers.length >= 2`) → calls `POST /tables/:tableId/play-again`.
    * Optional inline **`Kick`** icon next to guest rows if host wants to remove someone before restarting; bot rows show a robot icon and **`Remove`** (same `lobby_kick_player_<seatIndex>` id). **`Play Again`** keeps the bots seated.
    * **`Close Table`** → calls `POST /tables/:tableId/close`.
  * **Guest Controls:**
    * Status label: `"Waiting for host to start next match..."`
    * **`Leave Table`** → calls `POST /tables/:tableId/leave`.

### 2.7 Match History Screen (`/history`)
* Displays only **completed matches (`±125`)** queried from `public.match_history` and cached locally in Drift.
* Each card row shows: date/time, match number, players' `Guest_XXXX`, final `matchScores`, and `tableLosses` snapshot.
* **Bots:** a match with at least one bot (`withBots`) shows a **`With bots`** badge (`history_with_bots_badge`) under the result badge and a robot icon before each bot name (`MatchHistoryPlayerSummary.isBot`). Bot matches are saved in history but skip the rating; bots have no history of their own.
* Wrapped in `Skeletonizer` while loading; displays clean empty state when no completed matches exist yet.

### 2.8 Game Rules Screen (`/menu/rules`)
* **Purpose:** explains the game to a player in one short illustrated post (no slides, up to 2 minutes of reading): the match, a turn, chapters for `6`, `7`, `8`, `A`, `J`, «Bridge!», counting points and the 125 line. Content follows [`docs/game-rules.md`](game-rules.md); where that document and the rules code differ, the guide describes what the game really does.
* **Feature module:** `lib/features/guide/` (`domain/turn_example.dart` + presentation, no BLoC and no backend calls).
* **Computed examples:** the outcomes shown for `7`, `8` and `A` ("neighbour +4 cards, skips", "plays again") come from `applyTurn` of the rules engine through `playTurnExample`, and card prices from `cardPoints`. Changing a rule changes the guide; `test/features/guide/domain/` checks the claims made in words.
* **Table size picker:** `2` / `3` / `4` players in the `7` and `A` chapters (shared choice, default `3`) recomputes their examples.
* **Layout:** always dark Midnight Club. One column up to `899 px`, text beside the figure from `900 px`; there the text stays in view while a longer figure scrolls. A neon cable runs through the chapter plugs and lights up down to the reading line.
* **Motion:** the page grows from the menu panel as a pixel-notched frame (`460 ms`), the hero hand fans out, and the cards of each example are put down in play order when they scroll into view. Under reduce motion everything is shown complete at once.
* **Controls:** touch, wheel and scrollbar; `↑` `↓` `PgUp` `PgDn` `Space` `Shift+Space` `Home` `End` scroll and `Esc` closes. Close: `✕` in the fixed top bar, **`Back to Menu`** at the end, system or browser back.
* **Invites:** an invite that arrives while the guide is open returns the player to the Main Menu, where the invite modal is shown. The Flame backdrop is paused while the guide covers it.

---

## 3. Flutter Clean Architecture Feature Blueprint (`lib/`)

```text
lib/
├── core/
│   ├── analytics/          # AnalyticsService, AnalyticsMode, ScreenViewTracker (events: docs/analytics.md)
│   ├── audio/              # AudioService (FlameAudio SFX preload + sfxEnabled reactive gate)
│   ├── concurrency/        # ComputeRunner (Web-safe compute() wrapper)
│   ├── config/             # AppFlavor, AppConfig, FirebaseConfig (existing)
│   ├── crash/              # CrashReportingService (Crashlytics / no-op), Talker forwarding, sanitizer
│   ├── di/                 # get_it + injectable container & external modules
│   ├── error/              # sealed Failure hierarchy & AppException hierarchy
│   ├── logging/            # Talker, TalkerBlocObserver, FrameTimingMonitor
│   ├── network/            # ConnectivityService, SupabaseEdgeClient, RealtimeConnectionService
│   ├── responsive/         # Breakpoint helpers (Phone <600 portrait-locked, Tablet, Desktop)
│   ├── router/             # GoRouter configuration & typed route paths
│   ├── storage/            # Drift AppDatabase, ReactivePreferences (+ PreferenceKey registry), SecureStorage
│   ├── theme/              # AppColors, AppTypography, AppSpacing, PixelNotchedBorder, AppTheme
│   ├── usecases/           # UseCase, SyncUseCase, StreamUseCase, NoParams
│   └── widgets/            # PixelButton, PixelPanel, PixelModal, PlayerStatusDot, GuestAvatarPill, BotIcon
└── features/
    ├── auth/               # Anonymous guest default + registered accounts (AccountRepository), guest history import, biometric unlock (BiometricRepository), POST /profiles/ensure + local profile cache
    ├── settings/           # Sound Effects (SFX) toggle + AppThemeMode preference
    ├── menu/               # Main Menu, presence:players tracking, contextual Reconnect, incoming invite listener
    ├── guide/              # Game rules post (/menu/rules) with examples computed by the rules engine
    ├── lobby/              # Private table creation, progressive Add Player 1->2->3, digit search, Add Bot / Remove, one-time bots notice, Kick, Start
    ├── game/               # Pure Dart rules parity (domain/rules/), GameBloc, Flame canvas, Pause/Reconnect/Abort
    └── history/            # Completed (±125) Match History (Supabase + Drift cache), With bots badge
```

---

## 4. Client Domain Entities (`@freezed` Pure Dart)

Every client domain entity mirrors [`docs/mvp-backend-spec.md`](mvp-backend-spec.md) 1:1 with zero Flutter/Flame/JSON imports inside `domain/entities/`:

| Feature | Entity (`domain/entities/`) | Key Fields & Domain Getters |
| --- | --- | --- |
| `core/error` | `sealed class Failure` | `NetworkFailure`, `AuthFailure`, `ServerFailure(code, message)`, `VersionConflictFailure(currentView)`, `MatchPausedFailure(currentView)`, `RuleFailure(code, message)`, `CacheFailure` |
| `auth` | `GuestProfile` | `userId`, `guestCode`, `displayName`, `accountType` (`AccountType`: `guest \| registered`), `createdAt` |
| `auth` | `AccountInfo` | Signed-in account view (nickname, email, verified flag, provider) |
| `auth` | `AccountAuthOutcome` | Result of register / sign-in (profile + pending guest import, if any) |
| `auth` | `NicknameAvailability` | `available`, `reason?` (`invalid \| taken`); rules in `nickname_rules.dart` |
| `auth` | `SocialProvider` | `google \| apple` |
| `settings` | `AppSettings` | `sfxEnabled` (`bool`, default `true`), `themeMode` (`AppThemeMode`, default `system`), `appLanguage` (`AppLanguage` = `system \| en \| uk`, default `system`) |
| `menu` | `PlayerPresence` | `userId`, `guestCode`, `displayName`, `availability` (`online \| inTable \| offline`) |
| `menu` | `CurrentSessionContext` | `profile`, `activeTable?`, `activeMatch?`, `pendingInvites`, getter `hasReconnectableMatch` |
| `lobby` | `TableLobby` | `tableId`, `hostUserId`, `status`, `maxPlayers`, `players`, `pendingInvites`, `activeMatchId?`, getters `canStartMatch` (`players.length >= 2`), `openInviteSlotCount`, `visibleAddPlayerCount` (`1..3` progressive logic) |
| `lobby` | `SeatedPlayer` | `seatIndex`, `userId`, `displayName`, `isHost`, `tableLosses`, `isConnected`, `joinedAt`, `isBot` (`bot:XXXX` seat, default `false`) |
| `lobby` | `TableInvite` | `inviteId`, `tableId`, `inviterUserId`, `inviterDisplayName`, `inviteeUserId`, `inviteeDisplayName`, `status`, `createdAt`, `expiresAt` |
| `lobby` | `PlayerSearchResult` | `userId`, `guestCode`, `displayName`, `availability` (computed from `inTable` + live `PlayerPresence`) |
| `game` | `PlayingCard` | `suit` (`CardSuit`), `rank` (`CardRank`: `six`..`ace`), value equality |
| `game` | `PlayTurnCommand` | `cards` (`List<PlayingCard>`), `declaredSuit?` (`CardSuit`) |
| `game` | `MatchPauseState` | `disconnectedUserIds`, `disconnectedDisplayNames`, `pausedAt`, `pauseExpiresAt`, `graceWindowSeconds`, `timeoutSeconds` |
| `game` | `SanitizedPlayerView` | Mirrors backend `SanitizedPlayerView` (`viewerSeatIndex`, `hand`, `players`, `drawDeckCount`, `topDiscardCard`, `activeSuit`, `topRank`, `consecutiveSameRankCount`, `matchScores`, `tableLosses`, `activeSeatIndex`, `hasDrawnThisTurn`, `uncoveredSixPending`, `winnerSeatIndex`, `loserSeatIndices`); each `SanitizedSeatSummary` (`seatIndex`, `userId`, `displayName`, `cardCount`) carries `isBot` (default `false`) |
| `game` | `MultiplayerPlayerView` | `matchId`, `tableId`, `stateVersion`, `matchStatus`, `pauseState?`, `handChannelTopic`, `view` |
| `game` | `DraftTurnState` | `selectedCards` (`List<PlayingCard>`), `selectableNextCards` (`Set<PlayingCard>`), `canCommit`, `requiresSuitSelection` |
| `game` | `sealed class TurnEvent` | `CardsPlayedEvent`, `CardDrawnEvent`, `TurnPassedEvent`, `PenaltyAppliedEvent`, `DeckReshuffledEvent`, `RoundEndedEvent`, `MatchEndedEvent` |
| `history` | `MatchHistoryRecord` | `id`, `tableId`, `matchId`, `matchNumber`, `endReason`, `players` (`MatchHistoryPlayerSummary`, each with `isBot`), `finishedAt`, `withBots` (default `false`) |

---

## 5. Single-State BLoCs, Concurrency Transformers & UseCases

All BLoCs are `@injectable` factories provided via `BlocProvider`, using a single `@freezed` state class and mandatory `bloc_concurrency` transformers:

| BLoC | State Slice | Key Events & Transformers | Consumed UseCases |
| --- | --- | --- | --- |
| `AuthBloc` | `status`, `profile?` (cached while loading, authoritative once authenticated), `failure?`, account / biometric-lock slices | `BootstrapSessionRequested` (`droppable`) plus account events (register, sign in, social, import, nickname, log out, biometric unlock; all `droppable`) | `EnsureGuestSessionUseCase`, `GetCachedGuestProfileUseCase`, `PrepareAccountUpgradeUseCase`, `RegisterWithEmailUseCase`, `SignInWithEmailUseCase`, `SignInWithSocialUseCase`, `ImportGuestHistoryUseCase`, `DiscardGuestImportUseCase`, `CompleteRegistrationUseCase`, `CheckNicknameAvailabilityUseCase`, `SendPasswordResetUseCase`, `ResendEmailVerificationUseCase`, `GetAccountInfoUseCase`, `SignOutUseCase`, `DisconnectGuestSessionUseCase`, `IsBiometricUnlockRequiredUseCase`, `UnlockWithBiometricsUseCase`, `GetBiometricAvailabilityUseCase`, `ShouldOfferBiometricUnlockUseCase`, `MarkBiometricOfferShownUseCase`, `SetBiometricUnlockUseCase`, `WatchBiometricUnlockUseCase` |
| `SettingsBloc` | `sfxEnabled`, `themeMode`, `appLanguage` | `WatchSettingsStarted` (`emit.forEach`), `ToggleSfxRequested` (`sequential`), `AppLanguageChanged` (`sequential`) | `WatchSettingsUseCase`, `SetSfxEnabledUseCase`, `SetAppLanguageUseCase` |
| `MenuBloc` | `status`, `connectionPhase`, `activeMatch?`, `incomingInvite?`, `failure?` | `MenuStarted` (`emit.forEach` presence + `user:<uid>`), `CreateTableRequested` (`droppable`), `ReturnToTableRequested` (`droppable`), `ReconnectMatchRequested` (`droppable`), `LeavePausedMatchRequested` (`droppable`), `RespondInviteRequested` (`droppable`) | `GetCurrentSessionUseCase`, `WatchIncomingInvitesUseCase`, `WatchGlobalPresenceUseCase`, `CreateTableUseCase`, `RespondInviteUseCase`, `ResumeMatchUseCase`, `LeaveTableUseCase` |
| `LobbyBloc` | `status`, `lobby?`, `searchDigits`, `searchResults`, `isPickerOpen`, `showBotsNotice`, `failure?` | `LobbySubscribed` (`emit.forEach` `table:<id>`), `SearchDigitsChanged` (`restartable` + 150ms debounce), `InvitePlayerRequested` (`droppable`), `CancelInviteRequested` (`droppable`), `KickPlayerRequested` (`droppable`), `AddBotRequested` (`droppable`; also claims the one-time notice and sets `showBotsNotice`), `BotsNoticeDismissed`, `StartMatchRequested` (`droppable`), `LeaveTableRequested` (`droppable`), `CloseTableRequested` (`droppable`) | `WatchTableLobbyUseCase`, `SearchPlayersUseCase`, `InvitePlayerUseCase`, `CancelInviteUseCase`, `KickPlayerUseCase`, `AddBotUseCase`, `ClaimBotsNoticeUseCase`, `StartMatchUseCase`, `LeaveTableUseCase`, `CloseTableUseCase` |
| `GameBloc` | `status`, `playerView?`, `draftTurn`, `pendingSuitPicker`, `latestEvents`, `connectionPhase`, `pauseRemainingSeconds`, `isSubmittingMove`, `isConfirmingRoundContinue`, `roundContinueRemainingSeconds`, `inputRejection?` (`GameInputRejection`), `lastPlayedMove?` (`CardsPlayedEvent`), `isLastMoveVisible`, `failure?` (getters `isAwaitingRoundContinue`, `hasConfirmedRoundContinue`, `lastMoveOnDiscard`) | `GameSubscribed` (`emit.forEach` `table:<id>` + `hand:<id>:<secret>`), `CardTapped` (`sequential`, local rules validation), `ClearDraftTapped`, `CommitTurnRequested` (`concurrent` + explicit `isSubmittingMove` / turn / suit-picker check instead of silent `droppable`), `JackSuitSelected` (`concurrent`, same check), `DrawCardRequested` (`concurrent`, same check), `PassTurnRequested` (`concurrent`, same check), `InputRejectionCleared` (when the hint expires), `LastMoveToggled` / `LastMoveHidden` (last-move panel near the discard pile), `RoundContinueRequested` (`droppable` → `ContinueRoundUseCase`), `RoundContinueTicked` (`droppable` 1 s ticker from server `deadline_at`; sends Continue at `0`), `BotTurnTicked` (`sequential`; host `1 s` / others `3 s` after a bot takes the turn → `AdvanceBotTurnUseCase`), `PresenceDropElapsed` (`droppable`, after 15s grace → `PauseMatchUseCase`), `ReconnectRecovered` (`droppable` → `ResumeMatchUseCase`), `AbortMatchRequested` (`droppable`), `PlayAgainRequested` (`droppable`), `RemoteEventReceived` (`sequential`) | `GetMatchStateUseCase`, `WatchMatchEventsUseCase`, `WatchPrivateHandUseCase`, `PlayTurnUseCase`, `DrawCardUseCase`, `PassTurnUseCase`, `ContinueRoundUseCase`, `AdvanceBotTurnUseCase`, `PauseMatchUseCase`, `ResumeMatchUseCase`, `AbortMatchUseCase`, `PlayAgainUseCase`, `ComputeDraftTurnUseCase` (`SyncUseCase` over `domain/rules/`) |
| `HistoryBloc` | `status`, `records`, `failure?` | `HistoryLoaded` (`restartable`), `HistoryRefreshed` (`restartable`) | `GetMatchHistoryUseCase` |

---

## 6. Local Storage (`ReactivePreferences` & Drift)

### 6.1 `ReactivePreferences` Key Registry (`lib/core/storage/preference_keys.dart`)
* `PreferenceKeys.sfxEnabled` (`'settings_sfx_enabled'`, `bool`, default `true`)
* `PreferenceKeys.themeMode` (`'settings_theme_mode'`, `AppThemeMode`, default `AppThemeMode.system`)
* `PreferenceKeys.appLanguage` (`'settings_app_language'`, `AppLanguage`, default `AppLanguage.system`)

* `PreferenceKeys.lobbyBotsNoticeShown` (`'lobby_bots_notice_shown'`, `bool`, default `false`) — set once the first-bot "Playing with bots" notice was claimed
* Biometric unlock toggle and the once-per-device offer flag are persisted in `ReactivePreferences` via `BiometricRepository` (names in `preference_keys.dart`).

### 6.2 Drift Relational Schema (`lib/core/storage/app_database.dart`)
* **`cached_match_history`:** stores completed `±125` `MatchHistoryRecord` rows (`id TEXT PK`, `table_id TEXT`, `match_id TEXT`, `match_number INT`, `end_reason TEXT`, `players_json TEXT`, `finished_at DATETIME`; `withBots` and each player's `isBot` live inside the JSON payloads) for offline-first history viewing.

---

## 7. Dart ↔ TypeScript Game Rules Parity (`lib/features/game/domain/rules/`)

Pure Dart mirror of `supabase/functions/_shared/game_rules/`:
* `deck_rules.dart`, `sequence_validator.dart`, `turn_resolver.dart`, `scoring_rules.dart`, `session_rules.dart`, `rules_types.dart`.
* **Mandatory Parity Test:** Unit tests in `test/features/game/domain/rules/` MUST load `supabase/functions/_shared/game_rules/test_vectors.json` directly and assert 100% identical outputs (`getSelectableNextCards`, `canCommitTurn`, `applyTurn`, `applyDrawCard`, `applyPassTurn`, scoring, Bridge!, ±125, `tableLosses`) across both runtimes.

---

## 8. UI-Tree `Semantics` & `ValueKey` Catalog (Automated Smoke Testing)

Every interactive Flutter control MUST provide both `ValueKey('<id>')` and `Semantics(identifier: '<id>')`. The smoke suite in [`docs/qa/smoke-tests.md`](qa/smoke-tests.md) drives the app through these identifiers:

| Screen / Modal | Identifier | Control |
| --- | --- | --- |
| Splash | `splash_retry_button` | Retry bootstrap button on error |
| Main Menu | `menu_guest_pill` | Top-left profile badge (`Guest_XXXX` / nickname); tappable for guests → `/account` |
| Main Menu | `menu_exit_button` | Top-right `Exit` button |
| Main Menu | `menu_history_button` | Top HUD Match History button |
| Main Menu | `menu_create_table_button` | Primary `Create Table` button |
| Main Menu | `menu_return_to_table_button` | Primary `Return to Table` button (still seated after relaunch) |
| Main Menu | `menu_options_button` | Primary `Options` button |
| Main Menu | `menu_rules_button` | Primary `Game Rules` button → `/menu/rules` |
| Main Menu | `menu_reconnect_button` | Contextual `Reconnect` button (long disconnect) |
| Main Menu | `menu_leave_paused_button` | Contextual `Leave Match` button |
| Main Menu | `menu_online_status` | Bottom-left connection status label |
| Main Menu | `menu_app_version` | Bottom-right app version label (`v1.0.1 (15)`) |
| Main Menu | `menu_github_button` | Footer GitHub button, opens the repository in a new tab (Web only) |
| Main Menu | `menu_youtube_button` | Footer YouTube button, opens the `Street Bridge` playlist in a new tab (Web only) |
| Options Modal | `options_sfx_toggle` | Single `Sound Effects` switch |
| Options Modal | `options_language_selector` | Language row button (flag + active language) opening the picker |
| Options Modal | `options_language_sheet` | Language bottom sheet (Android / iOS) |
| Options Modal | `options_language_option_en` | `English` picker option (semantics `selected` when active) |
| Options Modal | `options_language_option_uk` | `Українська` picker option (semantics `selected` when active)
| Options Modal | `options_close_button` | Dismiss Options modal |
| Options Modal | `options_app_version` | Read-only app version line (`Version v1.0.1 (15)`) |
| Options Modal | `options_account_sign_in_button` | Guest `Sign in / Register` button |
| Options Modal | `options_resend_verification_button` | `Resend` verification email |
| Options Modal | `options_biometric_switch` | Biometric unlock switch (Android/iOS only) |
| Options Modal | `options_logout_button` | `Log out` (opens confirmation) |
| Logout Confirm | `logout_confirm_button` | Confirm log out |
| Logout Confirm | `logout_cancel_button` | Cancel log out |
| Splash | `splash_unlock_button` | `Try again` biometric unlock |
| Splash | `splash_sign_in_again_button` | `Sign in again` (logs out → new guest) |
| Account | `account_back_button` | Back from `/account` |
| Account | `account_tab_sign_in` | `Sign in` tab |
| Account | `account_tab_register` | `Register` tab |
| Account | `account_email_field` | Email input |
| Account | `account_password_field` | Password input |
| Account | `account_nickname_field` | Nickname input (Register tab) |
| Account | `account_submit_button` | Sign in / Register submit |
| Account | `account_forgot_password_button` | Send password reset email |
| Account | `account_google_button` | Continue with Google, with the Google logo (hidden on Linux) |
| Account | `account_apple_button` | Continue with Apple, with the Apple logo (iOS only) |
| Guest Import Dialog | `guest_import_yes_button` | Add guest matches to the account |
| Guest Import Dialog | `guest_import_no_button` | Skip the import |
| Nickname | `nickname_field` | Nickname input |
| Nickname | `nickname_submit_button` | Confirm nickname |
| Nickname | `nickname_sign_out_button` | Sign out → new guest |
| Biometric Offer | `biometric_offer_enable_button` | `Enable` biometric unlock |
| Biometric Offer | `biometric_offer_decline_button` | `Not now` |
| Incoming Invite | `invite_accept_button` | Accept table invitation |
| Incoming Invite | `invite_decline_button` | Decline table invitation |
| Lobby Modal | `lobby_add_player_slot_<1..3>` | Progressive `Add Player` buttons |
| Lobby Picker | `lobby_search_digits_input` | Numeric digit-search input |
| Lobby Picker | `lobby_player_row_<guestCode>` | Search result row (with Online/Busy/Offline dot) |
| Lobby Modal | `lobby_kick_player_<seatIndex>` | Host `Kick` button for a seated guest, or `Remove` for a bot (also in Match Finished standings) |
| Lobby Modal | `lobby_bot_row_<seatIndex>` | Bot row (`Bot_XXXX`, robot icon; `BOT` badge for guests) |
| Lobby Picker | `lobby_add_bot_button` | Host `Add Bot` button (enabled only with an open slot) |
| Bots Notice | `bots_notice_dialog` | One-time "Playing with bots" dialog |
| Bots Notice | `bots_notice_ok_button` | `Got it` dismiss button |
| Lobby Modal | `lobby_cancel_invite_<inviteId>` | Host `Cancel` pending invite button |
| Lobby Modal | `lobby_start_game_button` | Host `Start Game` button |
| Lobby Modal | `lobby_close_table_button` | Host `Close Table` button |
| Lobby Modal | `lobby_leave_table_button` | Guest `Leave Table` button |
| Active Game HUD | `game_play_turn_button` | Commit atomic card sequence |
| Active Game HUD | `game_clear_draft_button` | Clear selected cards |
| Active Game HUD | `game_draw_card_button` | Draw 1 card from deck |
| Active Game HUD | `game_pass_turn_button` | Pass turn after drawing |
| Active Game HUD | `game_leave_button` | Leave/Close table action |
| Active Game HUD | `game_sfx_toggle_button` | Compact in-match SFX toggle |
| Active Game HUD | `game_input_hint` | Ignored-input hint over the table, read-only and non-blocking (`Semantics` only): `Sending your move…` / `Wait for your turn` / `Choose a suit first` |
| Active Game HUD | `game_discard_pile` | Tap target over the top discard card; toggles the last-move panel (`Discard pile. Tap to see the last move`) |
| Active Game HUD | `game_declared_suit` | Declared suit badge under a Jack on the discard pile (read-only; label `Suit in play: <suit>`) |
| Active Game HUD | `game_last_move_panel` | Non-blocking last-move panel (read-only; label `Last move by <player>: <cards>`, plus `. Suit in play: <suit>` after a Jack, or `This move was not received`) |
| Round Summary | `round_summary_continue_button` | Confirm Continue (then `Waiting…`, disabled) |
| Round Summary | `round_summary_waiting_label` | `Waiting for: <names>` |
| Round Summary | `round_summary_countdown` | `Next round starts in {N}s` |
| Round Summary / Match Finished | `round_result_hand_<seat>` | Remaining-hand cards line for a seat |
| Round Summary / Match Finished | `round_result_last_move_<seat>` | `LAST MOVE` cards line for the finisher |
| Table Load Error | `table_load_retry_button` | Retry loading the table |
| Table Load Error | `table_load_back_to_menu_button` | Return to Main Menu |
| Jack Suit Modal | `suit_picker_<spades\|hearts\|diamonds\|clubs>` | Suit declaration buttons |
| Paused Overlay | `pause_countdown_text` | `02:00` countdown display |
| Paused Overlay | `pause_end_game_button` | `End Game Now` button |
| Match Finished | `match_play_again_button` | Host `Play Again` button |
| Match Finished | `match_close_table_button` | Host `Close Table` button |
| Match Finished | `match_leave_table_button` | Guest `Leave Table` button |
| Match History | `history_back_button` | Back to Main Menu |
| Match History | `history_with_bots_badge` | `With bots` badge on a match card that included a bot |
| Match History | `history_refresh_button` | Refresh history list |
| Match History | `history_retry_button` | Retry after load error |
| Game Rules | `rules_scroll_view` | Scrolling post |
| Game Rules | `rules_close_button` | `✕` in the top bar, back to Main Menu |
| Game Rules | `rules_seven_players_<2\|3\|4>` | Table size of the `7` examples (semantics `selected` when active) |
| Game Rules | `rules_ace_players_<2\|3\|4>` | Table size of the ace examples (same shared choice) |
| Game Rules | `rules_back_to_menu_button` | `Back to Menu` at the end of the post |

---

## 9. Localization Key Namespaces (`assets/translations/en.json`, `assets/translations/uk.json`)

All user-facing copy lives in `assets/translations/en.json` and `assets/translations/uk.json` under dot-separated `snake_case` namespaces. Both files keep strictly identical key sets, `{placeholder}` sets per key, and non-empty values; `test/core/localization/translations_parity_test.dart` (part of `./scripts/verify.sh`) enforces this, and also that every static key the client translates (`'a.b'.tr(` / `.plural(`) exists in both files and that `uk.json` holds no English copies (allow-list: `common.app_name`, `game.score_pill`). Toasts and snackbars carry translation keys (e.g. a refused move toasts `failureMessageKey(failure)`). Supported locales are `[en, uk]` (`lib/core/localization/app_locales.dart`), fallback `en`, `saveLocale: false` (the language is stored via `AppLanguage` in `ReactivePreferences`, not by `easy_localization`). Count strings use `plural` with `ignorePluralRules: false` (English `one` / `other`; Ukrainian `one` / `few` / `many` / `other`), e.g. `game.cards_short`, `account.import.body`, `account.toasts.imported`, `account.guest_matches_hint`. The backend stays English: the client maps canonical error codes to keys with `failureMessageKey(Failure)` (`lib/core/error/failure_message_key.dart`) and translates them with `failureMessage(Failure)` (`lib/core/localization/failure_message.dart`); UI never shows the raw backend `message`.
* `common.*` (`actions.close`, `actions.cancel`, `actions.retry`, `actions.leave`, `status.online`, `status.reconnecting`, `status.offline`, `status.busy`)
* `main_menu.*` (`create_table`, `rules`, `options`, `exit`, `reconnect`, `leave_match`, `paused_banner`)
* `options.*` (`title`, `sound_effects`, `language` (row and picker title; language names are never translated), account / biometric / logout copy)
* `common.errors.*` (`codes.<code>` for backend error codes, `rules.<code>` for game-rule codes with the `RULE_` prefix stripped, plus `generic` for unknown codes; aliases cover `NETWORK_ERROR`, `UNSUPPORTED_PLATFORM`, `NICKNAME_*`, `INVITE_EXPIRED`)
* `account.*` (sign-in / register forms, nickname rules, import and biometric dialogs, errors)
* `invite.*` (`title`, `body`, `accept`, `decline`, `cancelled`, `expired`, `kicked_toast`)
* `lobby.*` (`title`, `waiting_for_host`, `add_player`, `search_placeholder`, `start_game`, `close_table`, `leave_table`, `kick`, `pending`, `host_badge`, `min_players_hint`, `add_bot`, `remove_bot`, `bot_label`, `bots_notice.{title,body,ok}`)
* `game.*` (`play_turn`, `clear`, `draw`, `pass_turn`, `choose_suit`, `your_turn`, `waiting_turn`, `bridge_banner`, `jack_bonus`, `reset_125`, `round_summary`, `input_ignored.{move_in_flight,not_your_turn,suit_picker_open}`, `suits.<suit>` (nominative), `suits_of.<suit>` + `ranks.<rank>` + `card_label` (spoken card names such as `Jack of Spades` / `Валет пік`, via `card_names.dart`), `declared_suit`, `discard_pile_hint`, `last_move.{title,declared,unknown,semantics}`); card faces keep the international `6–10 J Q K A` indices
* `pause.*` (`title`, `waiting_for_player`, `end_game_now`, `host_closed_toast`, `returned_to_lobby_toast`)
* `match_end.*` (`title`, `winner`, `loser`, `play_again`, `close_table`, `waiting_host_rematch`, `losses_label`)
* `history.*` (`title`, `empty_state`, `score_over_limit`, `instant_negative_win`, `with_bots`)
* `guide.*` (`title`, `close`, `hero`, `seats`, one group per chapter: `goal`, `turn`, `six`, `seven`, `eight`, `ace`, `jack`, `bridge`, `points`, `limit`); `**words**` are highlighted by `GuideText`
