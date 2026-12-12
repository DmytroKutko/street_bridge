# Street Bridge — MVP Smoke Test Suite

Step-by-step smoke cases for the playable MVP. Each case is written so a human tester **or** an AI agent (see [`skills/project/qa-smoke-runner.md`](../../skills/project/qa-smoke-runner.md)) can run it on Android emulators by driving the UI tree through `Semantics` identifiers (exposed as Android `resource-id`).

> **Source of truth for identifiers:** the code (`Semantics(identifier: ...)` / `PixelButton(semanticsId: ...)`) and [`docs/mvp-client-spec.md` §8](../mvp-client-spec.md#8-ui-tree-semantics--valuekey-catalog-automated-smoke-testing). When a change renames, adds, or removes an identifier, screen, or flow, update the affected cases here in the same PR (see `skills/personal/dev-pipeline.md`, Stage 3).

---

## Conventions

* **Devices:** **A** = host player (Phone AVD `Medium_Phone`), **B** = guest player (Tablet AVD `Medium_Tablet`). Both run the `dev` flavor (`lib/main_dev.dart`, `--profile`) against local Supabase.
* **Locators:** `` `menu_create_table_button` `` = tap/read the node whose `resource-id` equals that identifier. Controls without an identifier are located by visible text (e.g. `"Leave"`) and marked *(text)*.
* **`<code>`** = the 4-digit guest code shown in `menu_guest_pill` (`Guest_<code>`). Record both codes in SMK-01 (`codeA`, `codeB`).
* **Waits:** Realtime-driven UI may take a few seconds. Poll the UI tree for up to **10 s** before failing an expected state, unless the step states a longer window (pause grace = `15 s`, pause timeout = `120 s`).
* **Run order:** Cases are ordered so each leaves the state the next one needs. When run in isolation, satisfy the listed Preconditions first.
* **Flame canvas:** cards, deck, and table felt are rendered by Flame and expose no `Semantics` nodes. Smoke cases therefore drive turns through the HUD (`Draw` / `Pass Turn`) only; selecting and playing cards stays a manual check (SMK-06 step 8).

---

## Case Index

| ID | Title | Devices |
| --- | --- | --- |
| SMK-01 | Cold launch creates a guest profile | A, B |
| SMK-02 | Same `Guest_XXXX` after relaunch and Exit | A |
| SMK-03 | Options modal and SFX toggle persistence | A |
| SMK-04 | Create table, invite, accept (2 players) | A, B |
| SMK-05 | Kick a seated guest and re-invite | A, B |
| SMK-06 | Start match, draw and pass a turn | A, B |
| SMK-07 | Background → pause → return → resume | A, B |
| SMK-08 | Relaunch while paused → Reconnect | A, B |
| SMK-09 | Pause → End Game Now → back to lobby / menu | A, B |
| SMK-10 | Relaunch while seated in lobby → Return to Table | A, B |
| SMK-11 | Match finished → Play Again | A, B |
| SMK-12 | Match history | A, B |

---

## SMK-01 — Cold launch creates a guest profile

**Preconditions**
* Local Supabase running (`./scripts/supabase-dev-up.sh`), `adb reverse tcp:54321 tcp:54321` applied on A and B.
* App installed on A and B with app data cleared (first launch).

**Steps**
1. Launch the app on A.
2. Wait for the Splash screen to finish.
3. Read `menu_guest_pill`, `menu_online_status`.
4. Repeat steps 1–3 on B.

**Expected Result**
* Splash navigates to the Main Menu without showing `splash_retry_button`.
* `menu_guest_pill` shows `Guest_` + 4 digits; A and B have **different** codes (record `codeA`, `codeB`).
* `menu_online_status` reads `Online`.
* `menu_create_table_button`, `menu_options_button`, `menu_history_button`, `menu_exit_button` are present; `menu_reconnect_button` and `menu_return_to_table_button` are absent.

---

## SMK-02 — Same `Guest_XXXX` after relaunch and Exit

**Preconditions**
* SMK-01 passed on A (`codeA` known). A is not seated at a table.

**Steps**
1. Force-stop the app on A, then launch it again (cold relaunch).
2. Read `menu_guest_pill`.
3. Tap `menu_exit_button`; confirm the app closes.
4. Launch the app on A again and read `menu_guest_pill`.

**Expected Result**
* Splash may briefly show `Welcome back, Guest_<codeA>`.
* After step 1 and after step 4, `menu_guest_pill` still shows `Guest_<codeA>` (Exit never signs out).
* `menu_online_status` returns to `Online` each time.

---

## SMK-03 — Options modal and SFX toggle persistence

**Preconditions**
* A on the Main Menu.

**Steps**
1. Tap `menu_options_button`.
2. Read the toggled state of `options_sfx_toggle` (label `Sound Effects On` / `Off`).
3. Tap `options_sfx_toggle`.
4. Tap `options_close_button`.
5. Force-stop and relaunch the app on A; open `menu_options_button` again.
6. Tap `options_sfx_toggle` to restore the original value, then `options_close_button`.

**Expected Result**
* The Options modal opens with exactly one control (`options_sfx_toggle`) and `options_close_button`.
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
3. On A, type the first 1–4 digits of `codeB` into `lobby_search_digits_input`.
4. On A, wait for `lobby_player_row_<codeB>` (status `Online`) and tap it.
5. On B, wait for the Incoming Invite modal and tap `invite_accept_button`.
6. Read both lobbies.

**Expected Result**
* Step 1: A opens `/table/<id>` with the host lobby; `lobby_start_game_button` is disabled (1 player), `lobby_close_table_button` is visible.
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
* Step 3: B's row shows `Online` (not `Busy`) and the invite is sent.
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
* Step 2: after the `15 s` grace window A shows `Game Paused` / `Waiting for Guest_<codeB> to reconnect...` and `pause_end_game_button`.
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
* Step 4: B still shows `Guest_<codeB>`; the contextual Reconnect strip (`Match in progress — paused`) shows `menu_reconnect_button` and `menu_leave_paused_button`; `menu_create_table_button` is disabled or replaced.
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
* Step 3: A returns to the host lobby of the same table; B is no longer seated; `lobby_add_player_slot_1` is visible and `lobby_start_game_button` is disabled.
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
2. Loop until a match result appears: on the device exposing an enabled `game_draw_card_button`, tap it, then tap `game_pass_turn_button`. Whenever a round summary shows, tap `round_summary_continue_button` on each device that displays it.
3. On both devices, read the Match Finished overlay.
4. On A, tap `match_play_again_button`.

**Expected Result**
* Step 2: drawing only (no plays) exhausts the deck; each round ends with `Deck Exhausted` and large penalty totals, so a player crosses `+125` within a few rounds.
* Step 3: both devices show `Match #N Finished` with each player's final score and `L:` losses; the player above `+125` has `L: 1`.
* A (host) sees `match_play_again_button` (enabled) and `match_close_table_button`; B (guest) sees `Waiting for host to start next match...` and `match_leave_table_button`.
* Step 4: a new match starts on both devices with fresh hands and scores reset to `0`; table losses keep their values.

---

## SMK-12 — Match history

**Preconditions**
* SMK-11 finished at least one match. Leave the table first: on A tap `game_leave_button` → *(text)* `Leave` in the confirmation (closes the table for both players), so A and B are on the Main Menu.

**Steps**
1. On A, tap `menu_history_button`.
2. Read the list.
3. Tap `history_refresh_button`.
4. Tap `history_back_button`.
5. Repeat steps 1–2 on B.

**Expected Result**
* The history screen lists the match finished in SMK-11 (date/time, match number, both `Guest_XXXX`, final scores, losses); the matches aborted in SMK-09 and by the leave above are **not** listed.
* Refresh keeps the same rows without errors (`history_retry_button` absent).
* Back returns to the Main Menu.
* B sees the same completed match.
