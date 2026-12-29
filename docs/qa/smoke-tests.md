# Street Bridge — MVP Smoke Test Suite

Step-by-step smoke cases for the playable MVP. Each case is written so a human tester **or** an AI agent (see [`skills/project/qa-smoke-runner.md`](../../skills/project/qa-smoke-runner.md)) can run it on one Web (Chrome) and one Android device by driving the UI tree through `Semantics` identifiers (Android `resource-id`, Web `flt-semantics-identifier` attribute).

> **Source of truth for identifiers:** the code (`Semantics(identifier: ...)` / `PixelButton(semanticsId: ...)`) and [`docs/mvp-client-spec.md` §8](../mvp-client-spec.md#8-ui-tree-semantics--valuekey-catalog-automated-smoke-testing). When a change renames, adds, or removes an identifier, screen, or flow, update the affected cases here in the same PR (see `skills/personal/dev-pipeline.md`, Stage 3).

---

## Conventions

* **Devices:** **A** = host player on **Web (Chrome)**, `dev` profile build served at `127.0.0.1:8080`; **B** = guest player on the Android Phone AVD `Medium_Phone`. Both use `lib/main_dev.dart` against local Supabase. Web keeps Realtime channels while hidden (no background pause), so every background / force-stop step targets Android player **B**. `Medium_Tablet` (player C) is optional and only needed for future 3-player cases.
* **SFX:** running with SFX off is fine; SMK-03 restores the original value.
* **Locators:** `` `menu_create_table_button` `` = tap/read the node whose identifier (`resource-id` on Android, `flt-semantics-identifier` on Web) equals that value. Controls without an identifier are located by visible text (e.g. `"Leave"`) and marked *(text)*.
* **`<code>`** = the 4-digit guest code shown in `menu_guest_pill` (`Guest_<code>`). Record both codes in SMK-01 (`codeA`, `codeB`).
* **Waits:** Realtime-driven UI may take a few seconds. Poll the UI tree for up to **10 s** before failing an expected state, unless the step states a longer window (pause grace = `15 s`, pause timeout = `120 s`).
* **Run order:** Cases are ordered so each leaves the state the next one needs. When run in isolation, satisfy the listed Preconditions first.
* **Account cases (SMK-13+):** need the Firebase **Email/Password** provider enabled in the dev Firebase project (Console → Authentication → Sign-in method) and use throwaway addresses such as `smk-<n>+<ts>@example.com` with a password of at least 6 characters (record each address; they persist in Firebase). Verification emails are not required to play. Google / Apple cases additionally require owner console setup (see SMK-21). These cases change the signed-in identity; run them after SMK-12, which leaves both A and B guests with at least one completed match (the *guest history* the import cases need).
* **Flame canvas:** cards, deck, and table felt are rendered by Flame and expose no `Semantics` nodes. Smoke cases therefore drive turns through the HUD (`Draw` / `Pass Turn`) only; selecting and playing cards stays a manual check (SMK-06 step 8). The discard pile is the exception: a Flutter layer over it exposes `game_discard_pile` (tap target on the top card), `game_declared_suit` and `game_last_move_panel` (SMK-34, SMK-35); bots play cards on their own, so bot tables give these cases card plays without touching the hand.

---

## Case Index

| ID | Title | Devices |
| --- | --- | --- |
| SMK-01 | Cold launch creates a guest profile | A, B |
| SMK-02 | Same `Guest_XXXX` after relaunch and Exit | A, B |
| SMK-03 | Options modal and SFX toggle persistence | B |
| SMK-04 | Create table, invite, accept (2 players) | A, B |
| SMK-05 | Kick a seated guest and re-invite | A, B |
| SMK-06 | Start match, draw and pass a turn | A, B |
| SMK-07 | Background → pause → return → resume | A, B |
| SMK-08 | Relaunch while paused → Reconnect | A, B |
| SMK-09 | Pause → End Game Now → back to lobby / menu | A, B |
| SMK-10 | Relaunch while seated in lobby → Return to Table | A, B |
| SMK-11 | Match finished → Play Again | A, B |
| SMK-12 | Match history | A, B |
| SMK-13 | Register from a guest with history → import Yes (same UID) | B |
| SMK-14 | Register from a guest with history → import No (new account) | A |
| SMK-15 | Sign in to an existing account from a guest with history → one-time import | B (A optional) |
| SMK-16 | Nickname validation (taken / invalid / reserved) | B |
| SMK-17 | Forgot password sends reset email | B |
| SMK-18 | Biometric opt-in, Settings toggle, cold-start unlock (Android only) | B |
| SMK-19 | Log out from Options → brand-new guest | B |
| SMK-20 | Password manager autofill offer (manual) | B, A |
| SMK-21 | Google / Apple sign-in (requires owner console setup) | B, A |
| SMK-22 | Web build on GitHub Pages loads (release check) | Web (manual) |
| SMK-23 | Round end gate: results, Continue, waiting list, next round | A, B (C optional) |
| SMK-24 | Round end AFK: auto-continue after 60 s | A, B |
| SMK-25 | Round results cards: last move vs Bridge / Deck Exhausted | A, B |
| SMK-26 | Match finished standings show cards | A, B |
| SMK-27 | Draw / Pass breathing hint (incl. uncoverable 6, reduce motion) | A or B |
| SMK-28 | Wide-layout 2×2 action cluster and phone no-regression | A, B |
| SMK-29 | Realtime token outage and move feedback | A, B |
| SMK-30 | Ukrainian locale: language picker, persistence and localized UI | A, B |
| SMK-31 | Solo host with 3 bots: notice, paced bot moves, round end | A |
| SMK-32 | Mixed table (2 humans + 1 bot): BOT badge, Play Again, Remove bot | A, B |
| SMK-33 | History "With bots" badge after a finished bot match (manual / optional) | A |
| SMK-34 | Declared suit icon under a Jack on the discard pile | A (B optional) |
| SMK-35 | Last move panel on tap of the top discard card | A, B |
| SMK-36 | Opponent pills follow the characters at any window size | A |
| SMK-37 | Release APK downloads, installs and updates (release check) | B (manual) |
| SMK-38 | Analytics events: debug delivery, no IDs, silent dev build | A |
| SMK-39 | Crash reports reach Crashlytics with readable stacks | B (manual) |
| SMK-40 | GitHub and YouTube buttons in the Web Main Menu | A, B |
| SMK-41 | Launcher and browser icons show the four neon aces | B, Web (manual) |
| SMK-42 | Game Rules: open, read, table size, close | A, B |

---

## SMK-01 — Cold launch creates a guest profile

**Preconditions**
* Local Supabase running (`./scripts/supabase-dev-up.sh`), `adb reverse tcp:54321 tcp:54321` applied on B.
* True first launch on both: on A (Web) clear site data (delete all IndexedDB databases including `firebaseLocalStorageDb`, clear `localStorage`) and reload; on B run `adb shell pm clear io.github.dkutko.streetbridge` before launching.

**Steps**
1. Open the app on A (Web).
2. Wait for the Splash screen to finish.
3. Read `menu_guest_pill`, `menu_online_status`.
4. Launch the app on B and repeat steps 2–3.

**Expected Result**
* Splash navigates to the Main Menu without showing `splash_retry_button`.
* `menu_guest_pill` shows `Guest_` + 4 digits; A and B have **different** codes (record `codeA`, `codeB`).
* `menu_online_status` reads `Online`.
* `menu_create_table_button`, `menu_rules_button`, `menu_options_button`, `menu_history_button`, `menu_exit_button` are present; `menu_reconnect_button` and `menu_return_to_table_button` are absent.

---

## SMK-02 — Same `Guest_XXXX` after relaunch and Exit

**Preconditions**
* SMK-01 passed (`codeA`, `codeB` known). Neither player is seated at a table.

**Steps**
1. On B, force-stop the app, then launch it again (cold relaunch).
2. On B, read `menu_guest_pill`.
3. On B, tap `menu_exit_button`; confirm the app closes.
4. Launch the app on B again and read `menu_guest_pill`.
5. On A, reload the page, re-enable semantics, and read `menu_guest_pill`.

**Expected Result**
* Splash may briefly show `Welcome back, Guest_<codeB>`.
* After step 1 and after step 4, `menu_guest_pill` on B still shows `Guest_<codeB>` (Exit never signs out).
* After step 5, A still shows `Guest_<codeA>`.
* `menu_online_status` returns to `Online` each time.
* While still a guest, `menu_guest_pill` is tappable (opens the Account screen, SMK-13); it is not tapped in this case.

---

## SMK-03 — Options modal and SFX toggle persistence

**Preconditions**
* B on the Main Menu, signed in as an anonymous guest.

**Steps**
1. On B, read `menu_app_version`, then tap `menu_options_button`.
2. Read `options_app_version`, the `options_language_selector` row, and the toggled state of `options_sfx_toggle` (label `Sound Effects On` / `Off`).
3. Tap `options_sfx_toggle`.
4. Tap `options_close_button`.
5. Force-stop and relaunch the app on B; open `menu_options_button` again.
6. Tap `options_sfx_toggle` to restore the original value, then `options_close_button`.

**Expected Result**
* The Options modal opens with `options_sfx_toggle`, the Language row (`options_language_selector`, covered by SMK-30), an Account section containing `options_account_sign_in_button` (guest; no biometric switch, no `options_logout_button`), `options_app_version`, and `options_close_button`.
* `menu_app_version` reads `v<X.Y.Z> (<N>)` matching `pubspec.yaml` of the installed build; `options_app_version` reads `Version v<X.Y.Z> (<N>)` with the same values.
* Step 3 flips the toggle state and label.
* After the relaunch (step 5) the toggle keeps the value set in step 3.
* Step 6 restores the original value and the modal closes back to the Main Menu.

---

## SMK-04 — Create table, invite, accept (2 players)

**Preconditions**
* A and B on the Main Menu, both `Online`, neither seated.

**Steps**
1. On A, tap `menu_create_table_button`.
2. On A, tap `lobby_add_player_slot_1`.
3. On A, type the first 1–4 digits of `codeB` into `lobby_search_digits_input` (the search matches codes that *contain* the digits, so other guests may be listed too).
4. On A, wait for `lobby_player_row_<codeB>` (status `Online`) and tap it.
5. On B, wait for the Incoming Invite modal and tap `invite_accept_button`.
6. Read both lobbies.

**Expected Result**
* Step 1: A opens `/table/<id>` with the host lobby; `lobby_start_game_button` is disabled (1 player), `lobby_close_table_button` is visible.
* Step 3: rows of other guests may show `In Table` / `Offline`; only `lobby_player_row_<codeB>` with `Online` is required.
* Step 4: a pending-invite row with `lobby_cancel_invite_<inviteId>` appears on A.
* Step 5: B shows `Table Invitation` / `Guest_<codeA> invited you to a table`, then opens the guest lobby (`Waiting for host to start the game...`, `lobby_leave_table_button`).
* Step 6: A lists B in seat 1 with `lobby_kick_player_1`; `lobby_start_game_button` is enabled; `lobby_add_player_slot_2` is visible.

---

## SMK-05 — Kick a seated guest and re-invite

**Preconditions**
* SMK-04 state: A hosts a waiting table, B seated in seat 1.

**Steps**
1. On A, tap `lobby_kick_player_1`.
2. On B, read the screen.
3. On A, tap `lobby_add_player_slot_1`, search `codeB`, tap `lobby_player_row_<codeB>`.
4. On B, tap `invite_accept_button`.

**Expected Result**
* Step 1: B disappears from A's seat list; `lobby_start_game_button` becomes disabled.
* Step 2: B is back on the Main Menu with the toast `You were removed from the table by the host.`; `menu_create_table_button` is enabled.
* Step 3: `lobby_player_row_<codeB>` shows `Online` (other guests' rows may differ) and the invite is sent.
* Step 4: B is seated again (seat 1) and A's `lobby_start_game_button` is enabled.

---

## SMK-06 — Start match, draw and pass a turn

**Preconditions**
* SMK-05 state: A hosts a waiting table with B seated.

**Steps**
1. On A, tap `lobby_start_game_button`.
2. On both devices, wait for the active-match HUD (`game_leave_button`, `game_sfx_toggle_button`).
3. On the device whose turn it is (the one exposing `game_draw_card_button`; A leads round 1), tap `game_draw_card_button`.
4. On the same device, wait for `game_pass_turn_button` to become enabled and tap it.
5. On the other device, wait for `game_draw_card_button`.
6. Repeat steps 3–4 on that device.
7. Read both devices.
8. *(Manual, optional)* On the active device, tap a highlighted playable card on the canvas and tap `game_play_turn_button`; or tap `game_clear_draft_button` to reset the draft.

**Expected Result**
* Step 1: both devices leave the lobby and show the Flame table with 5 cards in the local hand.
* Only the active player sees the turn action bar (`game_draw_card_button`, `game_pass_turn_button`, `game_play_turn_button`).
* Step 3: the local hand grows by one card; `game_draw_card_button` becomes disabled and `game_pass_turn_button` enabled.
* Steps 4–6: the turn passes back and forth; the opponent's card-count badge grows by one on each draw.
* Step 8 (if run): the selected sequence is committed, the discard pile updates on both devices, and the turn moves to the next player.

---

## SMK-07 — Background → pause → return → resume

**Preconditions**
* SMK-06 state: an active match between A (host) and B.

**Steps**
1. On B, press `HOME` (app goes to background).
2. On A, wait up to **25 s** for the Paused overlay.
3. On A, read `pause_countdown_text`.
4. Within the countdown, bring the app on B back to the foreground.
5. On both devices, wait for the Paused overlay to disappear.

**Expected Result**
* Step 2: after the `15 s` grace window (the overlay appears ~16–17 s after backgrounding) A shows `Game Paused` / `Waiting for Guest_<codeB> to reconnect...` and `pause_end_game_button`.
* Step 3: the countdown starts near `02:00` and decreases.
* Step 5: the match resumes on both devices with the same hands, scores, and active player as before the pause; no error toast.

---

## SMK-08 — Relaunch while paused → Reconnect

**Preconditions**
* An active (not paused) match between A (host) and B.

**Steps**
1. Force-stop the app on B.
2. On A, wait up to **25 s** for the Paused overlay.
3. Launch the app on B (cold start) and wait for the Main Menu.
4. On B, read the Main Menu.
5. On B, tap `menu_reconnect_button`.

**Expected Result**
* Step 2: A shows `Game Paused` with a running `pause_countdown_text`.
* Step 4: B still shows `Guest_<codeB>`; the Reconnect strip (`Match in progress — paused`) with a countdown shows `menu_reconnect_button` and `menu_leave_paused_button`; `menu_create_table_button` is present but disabled.
* Step 5: B returns to `/table/<id>` in the same match; A's Paused overlay disappears and play continues on both devices.

---

## SMK-09 — Pause → End Game Now → back to lobby / menu

**Preconditions**
* An active (not paused) match between A (host) and B.

**Steps**
1. On B, press `HOME`.
2. On A, wait for the Paused overlay (up to **25 s**).
3. On A, tap `pause_end_game_button`.
4. Bring the app on B back to the foreground.

**Expected Result**
* Step 3: A shows `Match ended — returned to table lobby.` and returns to the host lobby of the same table; B is no longer seated; `lobby_add_player_slot_1` is visible and `lobby_start_game_button` is disabled.
* Step 4: B lands on the Main Menu (`Online`), with no Reconnect strip and `menu_create_table_button` enabled.
* The aborted match is **not** recorded in Match History (checked in SMK-12).

---

## SMK-10 — Relaunch while seated in lobby → Return to Table

**Preconditions**
* A hosts a waiting table; B seated in it (re-invite as in SMK-05 steps 3–4 after SMK-09).

**Steps**
1. Force-stop the app on B.
2. Launch the app on B and wait for the Main Menu.
3. On B, read the Main Menu.
4. On B, tap `menu_return_to_table_button`.

**Expected Result**
* Step 3: `menu_return_to_table_button` is shown in place of `menu_create_table_button`; no Reconnect strip.
* Step 4: B opens the guest lobby of the same table (`lobby_leave_table_button`); A still lists B in seat 1.

---

## SMK-11 — Match finished → Play Again

**Preconditions**
* SMK-10 state: A hosts a waiting table with B seated.

**Steps**
1. On A, tap `lobby_start_game_button`.
2. Run the Draw/Pass loop on both devices concurrently (an in-page loop on A, a shell loop on B). Each iteration taps whichever enabled control is present (`round_summary_continue_button`, `game_draw_card_button`, `game_pass_turn_button`; Continue is a server confirmation, so both devices must tap it before the next round is dealt) until `match_play_again_button` / `match_leave_table_button` appears.
3. On both devices, read the Match Finished overlay.
4. On A, tap `match_play_again_button`.

**Expected Result**
* Step 2: drawing only (no plays) exhausts the deck; each round ends with `Deck Exhausted` and large penalty totals, so a player crosses `+125` within a few rounds. The match can also end after a single round (e.g. one player above `+125` while the other lands exactly on `+125` and resets to `0`), so a round summary may never appear. Each round summary stays until both players confirmed Continue (or the `60 s` AFK timeout, SMK-24).
* Step 3: both devices show `Match #N Finished` with each player's final score, `L:` losses and cards line (see SMK-26); the player above `+125` has `L: 1`.
* A (host) sees `match_play_again_button` (enabled) and `match_close_table_button`; B (guest) sees `Waiting for host to start next match...` and `match_leave_table_button`.
* Step 4: a new match starts on both devices with fresh hands and scores reset to `0`; table losses keep their values.

---

## SMK-12 — Match history

**Preconditions**
* SMK-11 finished at least one match; A and B are still in the table (A hosts).

**Steps**
1. On A, tap `game_leave_button` (labelled `Close Table` for the host) → *(text)* `Leave` in the confirmation. This closes the table for both players.
2. On A, tap `menu_history_button`.
3. Read the list.
4. Tap `history_refresh_button`.
5. Tap `history_back_button`.
6. Repeat steps 2–3 on B.

**Expected Result**
* Step 1: A lands on the Main Menu; B lands on the Main Menu with the toast `Table was closed by the host.` (`Host disconnected — table closed.` is only for a host who dropped).
* The history screen lists the match finished in SMK-11 (date/time, match number, both `Guest_XXXX`, final scores, losses); the matches aborted in SMK-09 and by the leave above are **not** listed.
* Refresh keeps the same rows without errors (`history_retry_button` absent).
* Back returns to the Main Menu.
* B sees the same completed match.

---

## SMK-13 — Register from a guest with history → import Yes (same UID)

**Preconditions**
* Firebase Email/Password provider enabled. B is an anonymous guest `Guest_<codeB>` with ≥ 1 completed match (SMK-12 shows it in history); record the number of history rows `N`.

**Steps**
1. On B, tap `menu_guest_pill` (or `menu_options_button` → `options_account_sign_in_button`). The Account screen opens.
2. Tap `account_tab_register`.
3. Type a new email into `account_email_field`, a password into `account_password_field`, and a free nickname (e.g. `Smk13_<ts>`, 3–16 chars of `A-Za-z0-9_`) into `account_nickname_field`.
4. Tap `account_submit_button`.
5. In the dialog `You played N matches as a guest. Add them to your account?` tap `guest_import_yes_button`.
6. If the Splash shows the biometric offer card (Android with biometrics or device PIN enrolled), tap `biometric_offer_decline_button`.
7. On the Main Menu read `menu_guest_pill`, then tap `menu_history_button` and read the list.
8. Tap `menu_options_button` and read the Account section.

**Expected Result**
* Step 5: the dialog names the exact number of guest matches. Yes links the email credential to the **same** Firebase UID (no new account).
* Step 7: `menu_guest_pill` shows the chosen nickname (no `Guest_` prefix); the history list still shows all `N` matches with the nickname replacing `Guest_<codeB>` on those rows.
* Step 8: Account section shows the nickname and email (`Email not verified` + `options_resend_verification_button` until verified), `options_logout_button`; `options_account_sign_in_button` is absent.
* A verification email is sent; the app never asks to store the password itself.

---

## SMK-14 — Register from a guest with history → import No (new account)

**Preconditions**
* A (Web) is an anonymous guest `Guest_<codeA>` with ≥ 1 completed match. Email/Password provider enabled.

**Steps**
1. On A, tap `menu_guest_pill` → `account_tab_register`.
2. Fill `account_email_field` (new address), `account_password_field`, `account_nickname_field` (new free nickname) and tap `account_submit_button`.
3. In the import dialog tap `guest_import_no_button`.
4. On the Main Menu read `menu_guest_pill`, then tap `menu_history_button`.

**Expected Result**
* Step 3: a **new** Firebase account/UID is created (not linked to the guest); no error toast.
* Step 4: `menu_guest_pill` shows the new nickname; the history list is empty (the old `Guest_<codeA>` matches stay with the abandoned guest profile and are not moved).
* The biometric offer card is never shown on Web.

---

## SMK-15 — Sign in to an existing account from a guest with history → one-time import

**Preconditions**
* The registered account from SMK-13 exists (email `E13`, password `P13`). The target device is a **fresh anonymous guest with ≥ 1 completed match** (log out of the device per SMK-19, then play a short match as in SMK-04–SMK-11, or use a guest that still has history). Record `N` and the account's current history count `M`.

**Steps**
1. Tap `menu_guest_pill` → `account_tab_sign_in`.
2. Type `E13` into `account_email_field`, `P13` into `account_password_field`, tap `account_submit_button`.
3. In the dialog `You played N matches as a guest. Add them to your account?` tap `guest_import_yes_button`.
4. Dismiss the biometric offer if shown (`biometric_offer_decline_button`).
5. Open `menu_history_button` and read the list.
6. *Variant (No):* from another fresh guest with history repeat steps 1–2 and tap `guest_import_no_button` in step 3; then open `menu_history_button`.

**Expected Result**
* Step 3: the app signs into the existing account (different UID than the guest) and calls `merge-guest`; the dialog appears **once**.
* Step 5: history shows `M + N` matches (rows where both the guest and the account played are left untouched, not duplicated).
* Variant: after No the guest matches are not imported and the prompt never re-appears (the anonymous user is discarded on sign-in); history shows only `M`.
* A wrong password shows an inline error on the Account screen and the guest stays signed in.

---

## SMK-16 — Nickname validation (taken / invalid / reserved)

**Preconditions**
* A nickname `T` is already registered (from SMK-13). B is an anonymous guest with no history needed (N = 0 links silently) or any guest.

**Steps**
1. On B, open the Account screen → `account_tab_register`; fill `account_email_field` (new address) and `account_password_field`.
2. Type `T` (try also with different letter case) into `account_nickname_field`; read the field error.
3. Type `ab` (too short), `has space`, `waytoolongnickname_1` (> 16 chars); read the error each time.
4. Type `Guest_1234`, then `Bot_Alice`; read the error.
5. Type a free valid nickname and read the field; tap `account_submit_button` only if continuing the registration.

**Expected Result**
* Step 2: the helper line under the field reads `Nickname is already taken` (case-insensitive) and `account_submit_button` is disabled while it is taken.
* Step 3: the helper line shows the invalid-format hint for each (allowed: `A-Za-z0-9_`, 3–16 characters; input is capped at 16); tapping submit shows `Pick a valid nickname first.` and nothing is sent.
* Step 4: reserved prefixes (`Guest_` / `Bot_`) get the same invalid-format hint and are never submitted.
* Step 5: the helper line reads `Nickname is available`; submit proceeds once email and password are also valid.
* The same rules apply on `nickname_field` / `nickname_submit_button` of `/account/nickname` (reached via an interrupted registration or a first Google/Apple sign-in).

---

## SMK-17 — Forgot password sends reset email

**Preconditions**
* B on the Account screen, `account_tab_sign_in`, a registered email `E13` exists.

**Steps**
1. Type `E13` into `account_email_field`.
2. Tap `account_forgot_password_button`.
3. Repeat with an empty / malformed email.

**Expected Result**
* Step 2: the snackbar `Password reset email sent. Check your inbox.` appears; the user stays on the Account screen.
* Step 3: the inline error `Enter a valid email.` under `account_email_field` and no snackbar.
* Delivery of the reset mail to the test mailbox is a manual, optional check.

---

## SMK-18 — Biometric opt-in, Settings toggle, cold-start unlock (Android only)

**Preconditions**
* **Android B only** with a fingerprint (or device PIN) enrolled in emulator settings (the offer, toggle and lock are hidden on Web/Linux). B is signed out of any account (SMK-19) so the offer has not been shown on this device.

**Steps**
1. Sign in with `E13` / `P13` (SMK-15 steps 1–2; choose `guest_import_no_button` if the import dialog appears).
2. When the Splash shows the Quick Unlock card tap `biometric_offer_decline_button`; read the Main Menu toast.
3. Open `menu_options_button` and read `options_biometric_switch`; tap it to turn it on and complete the system prompt (`adb -e emu finger touch 1`); close the modal.
4. Force-stop and relaunch the app. On the Splash screen read `splash_unlock_button` and the system prompt.
5. Cancel the system prompt (`adb -e shell input keyevent KEYCODE_BACK`); read `splash_unlock_button` and `splash_sign_in_again_button`.
6. Tap `splash_unlock_button` and complete the prompt with `adb -e emu finger touch 1`.
7. Open Options and tap `options_biometric_switch` to turn it off; force-stop and relaunch.
8. *Variant:* log out (SMK-19), sign in again and this time tap `biometric_offer_enable_button`; complete the prompt.
9. *Variant:* with the toggle on, relaunch, cancel, and tap `splash_sign_in_again_button`.

**Expected Result**
* Step 2: the Splash card `Sign in with Face ID / fingerprint next time?` offers `Enable` / `Not now`; Not now opens the Main Menu with the toast `You can change this anytime in Settings.`; the offer is not shown again on this device until logout.
* Step 3: the switch turns on only after a successful system prompt; a cancelled prompt leaves it off.
* Step 4: with the toggle on, the Splash shows the system prompt before the session is used; the app does not reach `/menu` until it succeeds.
* Step 5: cancel/fail shows the `Session Locked` card with `splash_unlock_button` (`Unlock`) and `splash_sign_in_again_button` (`Sign in again`).
* Step 6: success navigates to the Main Menu as the same registered account.
* Step 7: with the toggle off the app opens straight to the Main Menu.
* Step 8: Enable runs one system prompt and the toggle ends on.
* Step 9: `Sign in again` logs out, creates a brand-new `Guest_XXXX` and opens the Main Menu.

---

## SMK-19 — Log out from Options → brand-new guest

**Preconditions**
* B signed in as a registered account (SMK-13 or SMK-15).

**Steps**
1. Tap `menu_options_button`, then `options_logout_button`.
2. In the confirmation tap `logout_cancel_button`; then tap `options_logout_button` again and `logout_confirm_button`.
3. Read `menu_guest_pill` and `menu_online_status`; tap `menu_create_table_button` and then leave the table.
4. Tap `menu_history_button`.

**Expected Result**
* Step 2: cancel keeps the account signed in; confirm signs out.
* Step 3: a **new** `Guest_<code>` (different from any earlier `codeB`) appears, status `Online`, the menu works (a table can be created).
* Step 4: the history list is empty (the account's history stays with the account).
* The biometric offer (SMK-18) is offered again after the next sign-in.

---

## SMK-20 — Password manager autofill offer (manual)

**Preconditions**
* B: a Google password manager / Android Credential Manager service enabled in emulator settings. A: Chrome with password saving enabled.

**Steps**
1. On the Account screen `account_tab_register`, fill email, password, nickname and submit.
2. Observe the OS / browser prompt to save the credentials.
3. Log out (SMK-19), open `account_tab_sign_in`, and tap `account_email_field`.

**Expected Result**
* Step 2: the system offers to save the new login (Android Credential Manager / browser). The app itself never persists the password (no `flutter_secure_storage` copy).
* Step 3: the password manager offers the saved credentials for `account_email_field` / `account_password_field`; accepting them fills both fields.
* Reported as `Skipped (manual)` when no password manager is available.

---

## SMK-21 — Google / Apple sign-in (requires owner console setup)

**Preconditions**
* **Requires owner console setup** (Firebase Google and Apple providers enabled, Android SHA-1/SHA-256 fingerprints registered, `GOOGLE_SERVER_CLIENT_ID` set; iOS URL scheme and Sign in with Apple capability). Runners must mark this case `Skipped (not configured)` until the owner confirms the setup. `account_google_button` (with the Google logo) shows on Android, iOS and Web; `account_apple_button` (with the Apple logo) shows **on iOS only** — on Android/Web verify it is absent. Both are hidden on Linux.

**Steps**
1. From a guest with history, open the Account screen and tap `account_google_button` (then, on iOS only, separately `account_apple_button`).
2. If asked, answer the import question (`guest_import_yes_button` / `guest_import_no_button`) before the provider sheet; complete the provider sheet.
3. First-time provider account: enter a nickname on `nickname_field` and tap `nickname_submit_button`.

**Expected Result**
* Yes links the provider to the guest UID (history stays); if the provider account already exists the app signs into it and merges the guest history once. No performs a plain sign-in.
* A new provider account without nickname lands on `/account/nickname`; `nickname_sign_out_button` returns to a new guest.

---

## SMK-22 — Web build on GitHub Pages loads (release check)

Manual Web (Chrome) check run once after each release merge `release/vX.Y.Z → main`; it does not use devices A/B or the local dev stack.

**Preconditions**
* The deploy workflow triggered by the `main` merge has finished successfully: its `backend` job (migrations, Edge Functions, `realtime-token` smoke) ran before the web build and deploy.
* The Firebase authorized domain `dmytrokutko.github.io` is configured.

**Steps**
1. Open `https://dmytrokutko.github.io/street_bridge/` in Chrome (fresh profile or cleared site data).
2. Wait for the splash to finish and the Main Menu to load; read `menu_guest_pill` and `menu_app_version`.
3. Navigate to `https://dmytrokutko.github.io/street_bridge/#/menu` directly (reload the page).
4. Open the browser DevTools console.

**Expected Result**
* Step 2: the splash → Main Menu loads, a `Guest_<code>` profile is created, and `menu_app_version` shows the released `v<X.Y.Z> (<N>)` from `pubspec.yaml` on `main`.
* Step 3: the hash route reloads straight into the Main Menu (no 404, no blank screen).
* Step 4: no uncaught errors in the console.

---

## SMK-23 — Round end gate: results, Continue, waiting list, next round

Needs a round that ends without ending the match (a deck-exhaustion round with low penalties, a `Bridge!`, or an empty-hand finish). Cards cannot be played through the UI tree, so an empty-hand or Bridge end is a manual / seeded setup; a Draw-only loop reaches `Deck Exhausted` (SMK-11). With the optional third player C (`Medium_Tablet`) seated, repeat the waiting-list checks with 3 players.

**Preconditions**
* A hosts a started 2-player match (SMK-11 step 1); scores are well below `±125`.

**Steps**
1. Play (Draw/Pass loop on both devices, or the manual setup) until the round ends; on both devices wait for the round summary modal.
2. On both devices, read the modal: end reason, score deltas, `round_result_hand_<seat>` per player, `round_summary_continue_button`.
3. Tap outside the modal on A.
4. On A, tap `round_summary_continue_button`.
5. On A, read `round_summary_continue_button`, `round_summary_waiting_label`, `round_summary_countdown`.
6. On B (still not confirmed), read the modal and the table behind it.
7. On B, tap `round_summary_continue_button`.
8. On both devices, read the table.

**Expected Result**
* Step 2: both devices show every player's remaining cards in the modal and no new hand is dealt yet; the table has no active turn (no `game_draw_card_button` / `game_pass_turn_button`).
* Step 3: the modal stays open (not dismissible by tapping outside).
* Step 5: the button reads `Waiting…` and is disabled; the label reads `Waiting for: Guest_<codeB>`; the countdown reads `Next round starts in {N}s` and counts down from about `60`.
* Step 6: B's button is still enabled and its waiting list is `Waiting for: Guest_<codeB>` only; sending a gameplay action is impossible (no turn controls).
* Steps 7–8: the modal hides on both devices only after the server deals; both receive new 5-card hands, the previous round winner leads, scores keep the round deltas. With 3 players, the waiting list shrinks as each player confirms (`Waiting for: <names>`), and the round starts only after the last one.

---

## SMK-24 — Round end AFK: auto-continue after 60 s

**Preconditions**
* A round just ended and the round summary modal is open on both devices (SMK-23 step 1).

**Steps**
1. On A, tap `round_summary_continue_button`. Do **not** touch B.
2. On A, watch `round_summary_countdown` until it reaches `0` (about `60 s` after the round ended).
3. Read both devices.

**Expected Result**
* Step 2: the countdown is derived from the server deadline (identical on both devices within a second or two); at `0` the clients send Continue themselves (retry every `3 s` while still waiting).
* Step 3: B is auto-confirmed without any tap: the modal hides on both devices and the next round is dealt (new hands, leader = previous round winner). Reopening `GET /state` (relaunch) shows the same dealt round — no stuck gate.

---

## SMK-25 — Round results cards: last move vs Bridge / Deck Exhaustion

**Preconditions**
* A started 2-player match. Reaching an empty-hand end or a Bridge needs manual play (or a seeded setup); the `Deck Exhausted` end is reachable by the Draw loop.

**Steps**
1. End a round by **Deck Exhausted** (Draw loop); read the modal on both devices.
2. *(Manual)* End a round by **Empty Hand** (a player plays their last card); read the modal.
3. *(Manual)* End a round by **Bridge!** (4 cards of one rank in a row); read the modal.
4. In each modal read `round_result_hand_<seat>` and `round_result_last_move_<seat>`.

**Expected Result**
* Step 1 and 3: every player's row lists their remaining hand cards (`No cards left` if empty); no `LAST MOVE` label appears and no `round_result_last_move_<seat>` node exists.
* Step 2: the finisher's row shows `LAST MOVE` with the final move's cards in play order and `round_result_last_move_<seat>`; other players show their remaining hands; a finisher with Jacks shows the `-20` per Jack bonus.
* The cards shown match the penalty points in every row; both devices show identical lines.

---

## SMK-26 — Match finished standings show cards

**Preconditions**
* SMK-11 state with a match about to finish (or run SMK-11 and read the overlay).

**Steps**
1. Finish a match (SMK-11 step 2).
2. On both devices, read the Match Finished overlay.
3. Read `round_result_hand_<seat>` / `round_result_last_move_<seat>` in the standings rows.

**Expected Result**
* Step 2: `Match #N Finished` appears directly after the deciding round, with no Continue gate and no round summary modal.
* Step 3: each standings row shows the cards line of the deciding round (remaining hand, or `LAST MOVE` for the empty-hand finisher; `No cards left` when empty), identical on both devices.

---

## SMK-27 — Draw / Pass breathing hint (incl. uncoverable 6, reduce motion)

**Preconditions**
* A started match; the tester reads the active player's hand from the table (Flame canvas, manual). The hint appears only when the active player has **no legal complete turn** (no playable card, or only a `6` that cannot be covered).

**Steps**
1. On the active device with no playable card, read `game_draw_card_button` (before drawing); watch it for ~5 s.
2. Tap `game_draw_card_button`; if the drawn card is still unplayable, read `game_pass_turn_button` and watch it for ~5 s.
3. *(Manual)* With a hand whose only playable card is a `6` that no card in hand can cover, read `game_draw_card_button`.
4. With a playable card in hand, read `game_draw_card_button`.
5. Enable the OS reduce-motion setting (Android: Remove animations; Chrome: `prefers-reduced-motion`), relaunch, and repeat step 1.

**Expected Result**
* Steps 1–2: the control shows a slow (about `2.4 s` cycle) breathing dark-blue inner fill (`#1E40AF`) and exposes Semantics value `hint`.
* Step 3: a `6` that cannot be covered is not a legal turn, so the Draw hint is shown.
* Step 4: no hint (no breathing, no `hint` value) while a legal turn exists.
* Step 5: the dark-blue fill is shown but static (no animation).

---

## SMK-28 — Wide-layout 2×2 action cluster and phone no-regression

**Preconditions**
* A in Chrome at a wide window (≥ 1024 px, then ≥ 1600 px), B on the phone AVD in portrait; a started match with it being the tested device's turn.

**Steps**
1. On A, read the positions of `game_clear_draft_button`, `game_draw_card_button`, `game_pass_turn_button`, `game_play_turn_button`.
2. On A, widen the window to ≥ 1600 px and read the button size.
3. On A, check that the hand does not overlap the cluster; make the turn change to the other player and back.
4. On B (phone portrait), read the same four controls.

**Expected Result**
* Step 1: the four buttons form one 2×2 cluster docked at the bottom-right: `[Clear | Draw]` above `[Pass | Play]` (each ≈ `196–220 × 58 px`); the cluster is visible but with disabled slots when not on turn, so `Pass` / `Play` do not shift.
* Step 2: buttons are `64 px` tall.
* Step 3: the fanned hand stays clear of the cluster.
* Step 4: the phone layout is unchanged (single action bar as before, only the hint of SMK-27 added).

---

## SMK-29 — Realtime token outage and move feedback

Checks that private Realtime channels wait for a Realtime token instead of looping on `Unauthorized`, and that ignored taps during a move in flight give feedback. Log lines are read from the `flutter run` log of each device (`/tmp/street_bridge_smoke_<A|B>.log`) or `adb logcat`; how to stop and restart the local Edge Functions server is described in [`skills/project/qa-smoke-runner.md`](../../skills/project/qa-smoke-runner.md) §4.

**Preconditions**
* A and B are signed in and in the Main Menu (not seated at a table); `menu_online_status` reads `Online` on both.
* The local Edge Functions server (`./scripts/supabase-dev-functions.sh`) is running.

**Steps**
1. Note the current end of both device logs. Stop the local Edge Functions server.
2. On B, press `HOME`, then bring the app back to the foreground (B leaves and rejoins its Realtime channels, so it needs a fresh Realtime token while the token route is down). Keep the server stopped for about **20 s** and read `menu_online_status` on B.
3. Restart the Edge Functions server; on B wait up to **30 s** and read `menu_online_status`.
4. Read the device logs written since step 1.
5. Start a 2-player match (A hosts, invites B, `lobby_start_game_button`, as in SMK-04 / SMK-06). While it is A's turn, tap a card of B's hand once (B is off-turn). Then, on B's turn, tap `game_draw_card_button` and immediately tap a card of B's hand (on Android send both taps in one shell command, e.g. `adb shell "input tap <draw>; input tap <card>"`, so the card tap lands while the draw is in flight). `game_draw_card_button` itself is disabled while a move is in flight, so a second Draw tap never reaches the game.
6. On B, read `game_input_hint` right after each tap (the hint floats over the table for about `1.5 s` and never blocks the buttons), the local hand, and the B log; on A, read B's card-count badge.
7. *(Manual)* On B's next turn, tap `game_draw_card_button`; right after the drawn card appears, tap a highlighted playable card on the canvas, wait about `2 s`, then tap `game_play_turn_button`.

**Expected Result**
* Step 2: B's `menu_online_status` reads `Reconnecting` (not `Online`) while the server is down; the B log shows `[Realtime] no realtime token (attempt n)` warnings with growing retry delays and **no** `status=channelError … Unauthorized` line for `presence:players` or `user`.
* Step 3: within about `30 s` of the restart B's `menu_online_status` reads `Online` again (A sees B online again, e.g. a green dot in the lobby picker search for `codeB`).
* Step 4: neither log contains an `Unauthorized` line for `presence:players` or `user` for the whole outage and recovery.
* Step 6: the off-turn tap shows `game_input_hint` reading `Wait for your turn` and logs `[Game] card tap ignored: notYourTurn`; the card tap during the draw shows `Sending your move…` and logs `[Game] card tap ignored: moveInFlight`. Exactly **one** card was drawn: B's hand and A's badge for B grow by one. If the draw reply arrived before the card tap (the card simply gets selected, no `ignored` line), the step is inconclusive; repeat it on B's next turn.
* Step 7 (if run): the selection stays (lifted card with its order badge) and is not reset by the late move reply; `game_play_turn_button` plays exactly that card and the discard pile updates on both devices.

---

## SMK-30 — Ukrainian locale: language picker, persistence and localized UI

Checks the English / Ukrainian language setting, its persistence, and that no screen shows untranslated, clipped, mid-word-wrapped, or glyph-less text. The picker offers only concrete languages (no "System" entry), each with its flag and its name in its own language (`English`, `Українська`). Until the player picks one, the app follows the device: Ukrainian devices start in Ukrainian, every other device language starts in English. Android / iOS open the picker as a bottom sheet; Web / desktop open a dropdown.

**Preconditions**
* B (Android phone AVD) uses Ukrainian for the app (Settings → System → Languages → App languages, or `adb shell cmd locale set-app-locales io.github.dkutko.streetbridge --locales uk-UA`), app data cleared so no language was picked yet, and signed in as an anonymous guest on the Main Menu after a fresh launch.
* A (Chrome) may use the same browser language (`uk`) or stay English; it is needed for steps 7–10.

**Steps**
1. Launch B and read the Main Menu texts (`menu_create_table_button`, `menu_options_button`, `menu_guest_pill`).
2. Tap `menu_options_button`; read the Options title and the Language row (`options_language_selector` label).
3. Tap `options_language_selector`; read the bottom sheet (`options_language_sheet`) options `options_language_option_en` and `options_language_option_uk` and their `selected` state.
4. Tap `options_language_option_en`; read the Options title, `options_sfx_toggle` label, the `options_language_selector` label, and (behind the modal) the Main Menu button texts, without closing the modal or restarting the app.
5. Open the selector again and tap `options_language_option_uk`; read the same texts again.
6. Tap `options_close_button`, force-stop and relaunch B, open `menu_options_button` again, and read the `options_language_selector` label. Then pick English, relaunch, and confirm B starts in English although the app language is Ukrainian; switch back to Ukrainian afterwards.
7. On A (Chrome), open Options and click `options_language_selector`; read the dropdown options, pick `Українська`, and read the Options texts.
8. Read the Ukrainian letters `і`, `ї`, `є`, `ґ` wherever they occur (e.g. Options and Lobby texts) in the visible UI (screenshot).
9. With Ukrainian on both, run SMK-04 up to the lobby (A hosts, invites B, B accepts) and then SMK-06 to a started match; visit the Main Menu, Options, lobby modal (host footer `Закрити стіл` / `Почати гру`), game table HUD with action buttons (`game_clear_draft_button`, `game_draw_card_button`, `game_pass_turn_button`, `game_play_turn_button`), a round result, and the pause overlay (send B to the background past the pause grace period, then bring it back), and check each for clipped, truncated, or mid-word-wrapped text.
10. As host A (lobby open), trigger a backend error such as inviting a player who is already at the table (or any lobby error), and read the snackbar / toast text on A while its language is Ukrainian.
11. On a tablet or Web (A, wide window) with Ukrainian, read the draw deck label on the Flame table at different deck sizes (e.g. 21, 22, and 25 cards left). On B (phone) read the same label.

**Expected Result**
* Step 1: with Ukrainian as the device / app language and no language picked yet, all texts are Ukrainian (e.g. `Створити стіл`); with any other device language the app would start in English.
* Step 2: the title reads `НАЛАШТУВАННЯ` on a single line; the Language row sits between `options_sfx_toggle` and the Account section and shows the Ukrainian flag with `Українська`.
* Step 3: a bottom sheet titled `Мова` lists the UK flag + `English` and the Ukrainian flag + `Українська`; only `options_language_option_uk` is `selected` (check mark); the last option is not covered by the gesture bar.
* Step 4: the sheet closes and all texts switch to English immediately, with no restart and no flicker back; the selector shows the UK flag + `English`.
* Step 5: all texts switch back to Ukrainian immediately.
* Step 6: after relaunch the first frame is already Ukrainian (no English flash); an explicit English choice overrides the device language and persists across relaunches.
* Step 7: Web shows an anchored dropdown (not a bottom sheet) with the same two flagged options; picking `Українська` switches the UI immediately.
* Step 8: the letters render in Science Gothic with no tofu (empty box) glyphs and no fallback-font look.
* Step 9: no text is clipped, truncated with an ellipsis, wrapped mid-word, or overflowing in any of the listed screens; long headings shrink to one line and long button labels shrink to fit; the HUD, the match standings (`ХОСТ` chip, points label), the player score pills ("ви" suffix, stats line), the Jack suit picker, the round result and the pause overlay (disconnected tag, 2-minute auto-abort hint) are fully Ukrainian.
* Step 10: the message is Ukrainian (from `common.errors.codes.<code>`), never the raw English backend message.
* Step 11: on the wide layout the label shows the number with the correct Ukrainian plural form (e.g. `21 КАРТА`, `22 КАРТИ`, `25 КАРТ`); on the phone only the number is shown.

---

## SMK-31 — Solo host with 3 bots: notice, paced bot moves, round end

Bots (`Bot_XXXX`, synthetic `bot:XXXX` ids) are seated by the host through the Add Player picker and played by the server; every human client nudges `POST /game/:matchId/bot-move` while a bot holds the turn (host after `1 s`, other humans after a `3 s` fallback). Cards cannot be played through the UI tree, so the host only drives the Draw/Pass loop.

**Preconditions**
* A is on the Main Menu, not seated; the one-time bots notice has not been shown on A yet (A's site data was cleared in SMK-01 and no bot was added since; otherwise clear A's `localStorage` / IndexedDB again, or skip the notice assertions of steps 3 and 5).
* B is not needed (leave it on the Main Menu).

**Steps**
1. On A, tap `menu_create_table_button`; read `lobby_start_game_button`.
2. On A, tap `lobby_add_player_slot_1`; read `lobby_add_bot_button`.
3. On A, tap `lobby_add_bot_button`; read the screen.
4. On A, tap `bots_notice_ok_button`; read the lobby.
5. On A, tap `lobby_add_player_slot_2`, then `lobby_add_bot_button`; repeat once more for the third bot (`lobby_add_player_slot_3`). Read the lobby.
6. On A, tap `lobby_start_game_button`.
7. On A, watch the table while a bot holds the turn (the opponent pill with the active turn ring) and timestamp consecutive bot moves (e.g. card-count badge or discard pile changes); then take A's own turns with the Draw/Pass loop (`game_draw_card_button`, `game_pass_turn_button`).
8. On A, read the opponent pills.
9. Keep looping until `round_summary_continue_button` appears; read the modal and the table behind it. Stop after **120** turns or **10 min** without a round end and mark this step `Failed`.
10. On A, tap `round_summary_continue_button`; read `round_summary_waiting_label` and `round_summary_countdown`.
11. On A, read the table after the next round is dealt.

**Expected Result**
* Step 1: A opens the host lobby; `lobby_start_game_button` is disabled (1 player).
* Step 2: the picker shows `lobby_add_bot_button` (robot icon, label `Add Bot`) enabled, next to the digit search input.
* Step 3: the picker closes; seat 1 shows `lobby_bot_row_1` with the name `Bot_<XXXX>`, a robot icon and `lobby_kick_player_1` labelled `Remove`; `lobby_start_game_button` becomes enabled (host + 1 bot); the dialog `bots_notice_dialog` appears: `Playing with bots` / `Matches with bots don't count toward rating but are saved in history.`
* Step 4: the dialog closes; adding the next bots (step 5) **never** shows the dialog again.
* Step 5: seats 1–3 show `lobby_bot_row_1..3` (each `Remove`, distinct `Bot_<XXXX>` names); no `lobby_add_player_slot_*` remains and `lobby_add_bot_button` is not offered (all slots taken).
* Step 6: a 4-player match starts (host + 3 bots) with fresh hands; no invites or other devices are involved.
* Step 7: bots move on their own, about `1 s` apart (never all in the same instant); on A's turn the turn controls enable, and the HUD never shows a paused / disconnected state for any bot.
* Step 8: the three opponent pills show a robot icon instead of the status dot, no disconnected / warning state, and the active turn ring follows the bot that is moving.
* Step 9: the round summary modal appears; every bot's remaining cards (or `LAST MOVE`) are listed (`round_result_hand_<seat>` / `round_result_last_move_<seat>`); no new hand is dealt yet.
* Step 10: the button reads `Waiting…` and disabled only briefly: bots auto-confirm, so `round_summary_waiting_label` never lists a bot (it is absent or lists nobody) and the next round is dealt right after A's Continue, without waiting for the `60 s` countdown.
* Step 11: new 5-card hands are dealt, scores keep the round deltas, and bots keep moving about `1 s` apart.

---

## SMK-32 — Mixed table (2 humans + 1 bot): BOT badge, Play Again, Remove bot

**Preconditions**
* A hosts a waiting table with B seated in seat 1 (SMK-04 state) and the bots notice already claimed on A (SMK-31); otherwise the dialog appears once on A and is dismissed with `bots_notice_ok_button`.

**Steps**
1. On A, tap `lobby_add_player_slot_2`, then `lobby_add_bot_button`; read both lobbies.
2. On A, tap `lobby_start_game_button`.
3. Run the Draw/Pass loop on A and B concurrently (as in SMK-11) and, whenever the bot holds the turn, read both devices; keep going until `match_play_again_button` / `match_leave_table_button` appears. A round summary may appear on the way: tap `round_summary_continue_button` on both devices.
4. Optionally, while the bot holds the turn, send B to the background for under `15 s` and bring it back; read A.
5. On both devices, read the Match Finished overlay, in particular the bot's row.
6. On A, tap `match_play_again_button`; read both devices.
7. Finish this second match the same way as in step 3.
8. On A, tap `lobby_kick_player_<botSeat>` (`Remove`) in the standings; read both devices; read `match_play_again_button` on A.

**Expected Result**
* Step 1: on A and on B the lobby shows `lobby_bot_row_2` with `Bot_<XXXX>` and a robot icon; A sees `Remove` (`lobby_kick_player_2`), B sees a read-only `BOT` badge and **no** `Remove` button.
* Step 2: a 3-player match (A, B, bot) starts on both devices.
* Step 3: the bot moves by itself about `1 s` apart on both A and B (A, the host, nudges after `1 s`; B only as a `3 s` fallback, so a bot move never takes much longer than a few seconds); both devices show the bot's robot icon in the opponent pill and no disconnected state; the round summary lists only humans in `round_summary_waiting_label` and the next round starts once A and B confirmed.
* Step 4 (if run): no pause is triggered by the bot; only B's absence counts (SMK-07 behaviour for B).
* Step 5: the standings show the bot with a robot icon and, on A, `lobby_kick_player_<botSeat>` labelled `Remove`; B sees no `Remove`. Cards lines are shown as in SMK-26.
* Step 6: a new match starts with the same bot still seated (fresh hands, scores `0`, table losses kept).
* Step 7: the second match finishes as expected.
* Step 8: the bot disappears from both devices' standings / lobby seats; with host + B left `match_play_again_button` stays enabled (`>= 2` players).

---

## SMK-33 — History "With bots" badge after a finished bot match (manual / optional)

Reaching `±125` against bots through Draw/Pass only can take many rounds; run this case on a table that already finished a match with a bot (SMK-32), or mark it `Skipped (manual)` if no bot match reached `±125`.

**Preconditions**
* At least one match with a bot finished (Match Finished shown in SMK-31 or SMK-32) and the host closed the table.

**Steps**
1. On A, tap `menu_history_button`.
2. Read the card of the bot match and, below it, the cards of earlier human-only matches (SMK-11).
3. On B (if it played SMK-32), repeat steps 1–2.

**Expected Result**
* Step 2: the bot match card shows `history_with_bots_badge` (`With bots`) under the result badge and a robot icon before each `Bot_<XXXX>` name; the human-only match cards show no such badge or icon.
* Step 3: B sees the same badge and robot icon for the match it played with the bot; bots have no history of their own (they never appear as a viewer).

---

## SMK-34 — Declared suit icon under a Jack on the discard pile

After a Jack is played and a suit chosen, the Jack stays on top of the discard pile and a separate suit icon (card-face tile with the suit glyph, no text) shows the suit in play directly under it. Bots finish with a Jack from time to time; a human Jack play (choosing the suit in `suit_picker_<suit>`) is a manual check.

**Preconditions**
* A hosts a match against bots (SMK-31 state, or start one the same way), in English.

**Steps**
1. On A, keep the Draw/Pass loop (`game_draw_card_button`, `game_pass_turn_button`) running and poll the UI tree after every bot move for `game_declared_suit`. Stop after **60** turns or **6 min** without a Jack on top and mark the case `Skipped (no Jack played)`.
2. When `game_declared_suit` appears, read its label and value and take a screenshot of the pile.
3. Switch A to Ukrainian (Options → `options_language_selector` → `Українська`), close Options and read `game_declared_suit` again (before the next move).
4. Continue until a non-Jack card lands on the pile; poll for `game_declared_suit`.
5. *(Manual, optional on B phone)* As a human, play a sequence ending in a Jack, pick a suit in `suit_picker_<suit>`, and look at the pile on both devices.

**Expected Result**
* Step 2: `game_declared_suit` has label `Suit in play: <Suit>` (e.g. `Suit in play: Hearts`); the screenshot shows the Jack on top and directly under it a small light tile with the suit glyph (red for hearts / diamonds, dark navy for spades / clubs) with a cyan border; there is **no** text such as `HEARTS` near the pile.
* Step 3: the label reads `Масть у грі: <Масть>` (e.g. `Масть у грі: Чирви`); the icon itself is unchanged.
* Step 4: `game_declared_suit` disappears once the top card is not a Jack.
* Step 5: both devices show the chosen suit as the icon under the Jack; on the phone the icon is readable and does not overlap the hand or the draw deck.

---

## SMK-35 — Last move panel on tap of the top discard card

Tapping the top discard card opens a small panel above the pile with the player who moved and the cards they put down in play order. It is not modal: everything else stays tappable while it is open.

**Preconditions**
* A hosts a mixed match with B and at least one bot (SMK-32 state, or start one the same way), both in English, with at least one card on the discard pile.

**Steps**
1. Wait until a bot has played cards (its card count drops and the discard pile changes). On A, tap `game_discard_pile`; read `game_last_move_panel` and take a screenshot.
2. On A, with the panel open, tap `game_draw_card_button` if it is A's turn (otherwise tap `game_sfx_toggle_button` twice); read the panel state afterwards.
3. On A, tap `game_discard_pile` to open the panel, then tap `game_discard_pile` again; poll for `game_last_move_panel`.
4. On A, open the panel and wait **6 s** without touching anything; poll for `game_last_move_panel`.
5. On A, open the panel shortly before a bot or B moves; poll for `game_last_move_panel` after the move lands.
6. On B (phone), after A or B played cards, tap `game_discard_pile`; read the panel and take a screenshot.
7. Switch both devices to Ukrainian and repeat step 1 on A and step 6 on B.

**Expected Result**
* Step 1: `game_last_move_panel` appears above the pile with label `Last move by <player>: <cards>` (e.g. `Last move by Bot_1234: Queen of Hearts, Jack of Clubs. Suit in play: Diamonds` — the suit sentence only after a Jack); the screenshot shows `LAST MOVE`, the player name (robot icon for a bot, `(You)` suffix for A's own play), the played cards as mini cards in play order (the last one matches the top discard card), and the declared suit icon after a Jack. The panel does not cover the hand, the draw deck, or the action buttons, and the table is not dimmed.
* Step 2: the button works while the panel is open (draw happens / SFX toggles); a draw is a new move, so the panel closes.
* Step 3: the second tap closes the panel.
* Step 4: the panel closes on its own after about `5 s`.
* Step 5: the panel closes as soon as the new move arrives; tapping again shows the new move.
* Step 6: B sees the same information sized for the phone, fully inside the screen and above the pile; if the move was missed (e.g. right after a reconnect) the panel reads `This move was not received` instead.
* Step 7: the label reads `Останній хід — <гравець>: <карти>` (e.g. `Дама чирв, Валет треф`), the title `ОСТАННІЙ ХІД`; long names shrink to fit without clipping.

---

## SMK-36 — Opponent pills follow the characters at any window size

The pills have no `Semantics` identifier of their own, so this case is checked on screenshots.

**Preconditions**
* A is on the Main Menu, not seated, on Web (Chrome).

**Steps**
1. On A, start a match against 3 bots (SMK-31 steps 1–6).
2. Resize the window to `1920×1080`, `2560×1080`, `1440×900`, `1280×720`, `1280×600`, `1024×768`, `900×500`, `768×1024`, `390×844` and `390×560`, taking a screenshot at each size.
3. Drag the window edge slowly between a wide and a narrow size.
4. Leave the table and repeat step 2 at `1440×900` and `390×844` with 1 bot, then with 2 bots.

**Expected Result**
* Step 2: at every size each pill is right above its own character's head; the left and right pills mirror each other; no pill leaves the window or covers another pill, the own panel, the SFX / exit buttons, a face, an opponent's cards or the discard pile. The top discard card stays centered on the pile.
* Step 3: the pills move together with the characters, without jumping to the window edges.
* Step 4: with 1 bot the only pill is above the top character; with 2 bots the pills are above the left and the top character.

---

## SMK-37 — Release APK downloads, installs and updates (release check)

Manual Android check run once after each release merge `release/vX.Y.Z → main`, on a phone or an emulator. It uses the prod server, not the local dev stack. After a merge into `develop`, run steps 1–3 with the test link to check the test build.

**Preconditions**
* The `Android` and `Publish stable APK` jobs of the deploy workflow have finished successfully.
* The previous stable version from GitHub Releases is installed and has been opened once, so a profile exists. For the first signed release, uninstall any debug or `--profile` build instead: its signature differs.

**Steps**
1. Open the stable link from the README on the device and download the APK.
2. Open the downloaded file and confirm the update.
3. Launch the game, wait for the Main Menu and read `menu_guest_pill` and `menu_app_version`.
4. Open the Releases page of the repository.
5. Sign in with Google from the Account screen (see `SMK-21`).

**Expected Result**
* Step 1: the link downloads `street-bridge.apk` without a 404.
* Step 2: the APK installs over the previous version without a signature conflict.
* Step 3: the same profile as before the update is shown, and `menu_app_version` shows the released `v<X.Y.Z> (<N>)`.
* Step 4: `vX.Y.Z` is marked `Latest` and holds `street-bridge-vX.Y.Z.apk` and `street-bridge.apk`; `test-build` is marked `Pre-release`.
* Step 5: sign-in succeeds. A failure here usually means the SHA-1 of the release key is not registered in Firebase.

---

## SMK-38 — Analytics events: debug delivery, no IDs, silent dev build

Checked on the browser's network requests, not on the UI tree. Event names and parameters are listed in [`docs/analytics.md`](../analytics.md).

**Preconditions**
* A runs the Web build started with the extra flag `--dart-define=ANALYTICS_DEBUG=true`, without an ad blocker, and is a guest on the Main Menu, not seated.

**Steps**
1. On A, list the requests to `google-analytics.com/g/collect`.
2. Create a table, add one bot and start the match.
3. Reload the page during the match and return to the table.
4. Leave the match with the exit button and confirm.
5. Open Options and switch the language, then switch it back.
6. Search all collected request URLs and bodies for the table ID from the address bar and for the guest name.
7. Restart A without the flag, repeat step 2 and list the requests again.

**Expected Result**
* Step 1: `app_open`, `guest_session_started` and `screen_view` with `splash` and `main_menu`, each once.
* Step 2: `table_created`, `screen_view` with `game_table`, `bot_added` and `match_started`, each once.
* Step 3: no second `match_started`.
* Step 4: one `match_aborted` (`reason` is `host_closed` or `host_left`).
* Step 5: `language_changed` twice, with `ep.app_language` `en` and `uk`.
* Step 6: nothing is found.
* Step 7: there are no `g/collect` requests at all.

---

## SMK-39 — Crash reports reach Crashlytics with readable stacks

Manual Android check. Run it only when a change touches `lib/core/crash/`, the Firebase or Crashlytics versions, Gradle, R8 or `scripts/build-release-apk.sh`. The game has no crash button, so the check uses a temporary entry point that must never be committed.

**Preconditions**
* `.env.dev` and `android/app/google-services.json` are present, and the owner agreed to test events in the shared Crashlytics app.
* A temporary `lib/main_crashtest.dart` calls `bootstrap(AppFlavor.dev)` and then, a few seconds apart: passes a `NetworkException` and a `StateError` containing `test@example.com` to `getIt<Talker>().handle(...)`, throws an uncaught `StateError` from an `unawaited` function, and calls `FirebaseCrashlytics.instance.crash()`. It does nothing when `didCrashOnPreviousExecution()` is `true`.

**Steps**
1. Build with `flutter build apk --release -t lib/main_crashtest.dart --dart-define-from-file=.env.dev --dart-define=CRASHLYTICS_ENABLED_IN_DEV=true` and install the APK on B.
2. Launch it and wait until it crashes.
3. Launch it again, so the stored reports are sent, and wait about 5 minutes.
4. Open Crashlytics for the Android app in the Firebase console.
5. Delete `lib/main_crashtest.dart` and close the test issues in the console.

**Expected Result**
* Step 1: the build runs `uploadCrashlyticsMappingFileRelease`.
* Step 4: one non-fatal and two crashes arrived, with the keys `flavor=dev` and `screen`. There is no report for the `NetworkException`, and the e-mail reads `<redacted>`.
* Step 4: Dart frames show file names and lines, and the Java frames of the native test crash show real class names, not one-letter ones.

---

## SMK-40 — GitHub and YouTube buttons in the Web Main Menu

**Preconditions**
* A (Web) and B (Android) are on the Main Menu, not seated, in English.

**Steps**
1. On A, read `menu_github_button` and `menu_youtube_button`; hover each one and take a screenshot.
2. On A, tap `menu_github_button`, then return to the game tab.
3. On A, tap `menu_youtube_button`, then return to the game tab.
4. On A, resize the window to `1440×900`, `1024×768`, `768×1024`, `390×844` and `320×568`, taking a screenshot at each size.
5. On A, switch the language to Ukrainian, read both buttons again, then switch back to English.
6. On B, read the UI tree of the Main Menu.

**Expected Result**
* Step 1: the buttons read `Open the project on GitHub` and `Open YouTube`; they share the look of `menu_exit_button`, light up on hover and show the label as a tooltip.
* Step 2: a new browser tab opens `https://github.com/DmytroKutko/street_bridge`; the game tab stays on the Main Menu.
* Step 3: a new browser tab opens the public `Street Bridge` playlist `https://www.youtube.com/playlist?list=PLGDxsJl_AiSM` with its videos listed; the game tab stays on the Main Menu.
* Step 4: the buttons are horizontally centered in the footer, between the status and the version on wide windows and in a row above them on phone widths; nothing overlaps or is cut off.
* Step 5: the labels read `Відкрити проєкт на GitHub` and `Відкрити YouTube`.
* Step 6: neither `menu_github_button` nor `menu_youtube_button` exists; the footer shows only `menu_online_status` and `menu_app_version`.

---

## SMK-41 — Launcher and browser icons show the four neon aces

Manual visual check, needed only when the icon files change.

**Preconditions**
* The build under test is installed on an Android 8.0+ device, and the web build is open in Chrome.

**Steps**
1. Open the Android app drawer and find `Street Bridge`.
2. If the launcher offers icon shapes, switch between circle and squircle.
3. Look at the browser tab of the web build.
4. Install the web build as an app from the Chrome menu and launch it.

**Expected Result**
* Steps 1–2: four neon aces on dark navy; no card is cut by the mask and no lighter or darker square is visible around them.
* Step 3: the tab shows the four aces, not the Flutter logo.
* Step 4: the installed icon shows the aces, and the title bar and launch screen are dark navy, not blue.

---

## SMK-42 — Game Rules: open, read, table size, close

**Preconditions**
* A (Web) and B (Android) are on the Main Menu, not seated, in English.

**Steps**
1. On both, tap `menu_rules_button` and watch the opening.
2. On B, scroll `rules_scroll_view` by touch to the end; on A do the same with the mouse wheel, then press `Home`, `PgDn`, `Space` and `End`.
3. In the chapter `7: draw 2 and skip`, tap `rules_seven_players_2`, then `rules_seven_players_4`, and read the examples; scroll on to the ace chapter and read which `rules_ace_players_<n>` is selected.
4. Leave and reopen the guide four times: with `rules_close_button`, with `rules_back_to_menu_button` at the end, with Android back on B, and with browser back and `Esc` on A.
5. On A, repeat step 1 at `1440×900`, `768×1024`, `390×844` and `320×568`, taking screenshots.
6. Switch to Ukrainian on both and scroll through the guide again.
7. On B, turn on *Remove animations* in the Android accessibility settings and open the guide.
8. With the guide open on B, invite B from A (SMK-04 steps).

**Expected Result**
* Step 1: a pixel-notched frame grows from the middle to full screen and a hand of nine cards fans out; the top bar reads `Game rules`. On A the URL ends with `#/menu/rules`.
* Step 2: scrolling is smooth, the neon cable lights up along the chapters, cards are put down one by one and none stays missing.
* Step 3: with 2 players one 7 already reads `Everyone skips, so you play again.`; with 4 players three 7s give the neighbour `+6 cards` and return the turn. The ace chapter shows the same table size.
* Step 4: every way returns to the Main Menu; Android back does not close the app.
* Step 5: nothing overflows or is cut off; from `900 px` the text stands beside the figures.
* Step 6: all text is Ukrainian (`Правила гри`), without raw keys.
* Step 7: the guide appears at once, with all cards in place.
* Step 8: B returns to the Main Menu and sees the invite modal.
