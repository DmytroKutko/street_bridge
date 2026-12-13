# Street Bridge — Official Game Rules Specification

This document is the authoritative rules specification for **Street Bridge** (classic 36-card Street Bridge / "Bridge"), shared by the Flutter client (`lib/features/game/domain/rules/`) and the Supabase backend (`supabase/functions/_shared/game_rules/`).

---

## 1. Deck, Players & Setup

* **Deck:** **36 cards** — ranks `6, 7, 8, 9, 10, J, Q, K, A` across 4 suits (`♠` Spades, `♥` Hearts, `♦` Diamonds, `♣` Clubs).
* **Players:** **2 to 4 seats**, seated in **clockwise** order (the next player is always the immediate neighbor to the **left**). A minimum of **2 seats** is required to start; seats are humans and optional server bots (`Bot_XXXX`, see Section 9), so a host may also play solo against 1–3 bots.
* **Initial Deal:** Each player receives **5 cards** at the start of every round.
* **Starting Discard Card:** Flip 1 card face-up from the draw deck to start the discard pile. Its suit and rank establish the initial `activeSuit` and `topRank`. The initial flipped card is strictly neutral — it does **not** trigger an opening penalty (`7`/`8`/`A`), does **not** require covering if it is a `6`, and does **not** trigger suit selection if it is a `J`.
* **Who Leads First:** In Round 1 of a match, the host (seat `0`) leads. In every subsequent round of the same match, the **winner of the previous round leads first** (if a round ended automatically via «Bridge!» or deck exhaustion without an empty-hand winner, the player who made the triggering move leads).

---

## 2. Turn Flow & Atomic Ordered-Sequence Moves

A player's turn is constructed locally as an **ordered sequence of cards** (`cards: [c1, c2, ...]`) with optional `declaredSuit` (when ending on a Jack) and submitted **atomically** in a single move command.

* On the UI, each selected card lifts and displays its sequence badge (`1`, `2`, `3`, ...), while all legal next cards in the player's hand highlight immediately.

### 2.1 Base Legal Move Rules
1. **First card of a turn** must satisfy at least one condition:
   * Matches the current **`activeSuit`**, OR
   * Matches the **`topRank`** of the discard pile, OR
   * Is a **Jack (`J`)** (wild — playable on any card regardless of suit or rank).
2. **Same-rank chaining:** After playing any non-`6` card, the player may chain additional cards of the **same rank** in the same turn (e.g., `9♠ → 9♥ → 9♦`).
3. **Covering a `6`:**
   * A `6` **MUST be covered** within the same turn before ending the turn (or winning the round).
   * Valid covering cards on top of a `6`: another `6` (chaining, leaving the final `6` to be covered), any card of the **same suit** as the top `6`, or a **Jack (`J`)**.
   * After covering a `6` with another rank (e.g., `6♠ → 9♠`), normal chaining rules apply to the covering card (`9♥`, etc.).
   * If a player has an uncovered `6` and no valid covering card in hand, they **must draw from the deck** until they can cover it (or until deck exhaustion ends the round; see Section 5).
   * A player **cannot finish/win a round** by playing an uncovered `6` as their last card — they must draw and cover it first.
4. **In-Turn Extra-Turn Chaining (Multi-`7` / Multi-`A` Loop):**
   * Let `opponentsCount = playerCount - 1`.
   * Whenever a player accumulates **`skips >= opponentsCount`** from `7`s and/or `A`s in the current turn segment (for example: `2` Sevens or `2` Aces against `2` opponents, or `1` Seven / `1` Ace in a 2-player game), all opponents skip and **the turn loops back to the active player within the same atomic turn**.
   * Looping back unlocks playing any legal card matching the current top card's suit/rank (or a Jack) right inside the same move array (for example: `[7♠, 7♥, A♥, A♦, 9♦]`).
   * **No self-skip:** Playing more skips than opponents (e.g., `3` Sevens against `2` opponents) NEVER skips the active player — turn control still returns to the active player.

---

## 3. Card Effects

| Rank | Special Effect | Multi-Card / Stacking Behavior |
| --- | --- | --- |
| **`6`** | Must be covered (same suit, another `6`, or `J`) before ending turn or winning | Multiple `6`s may chain; final `6` must be covered |
| **`7`** | Does not need to be covered. Next clockwise player (immediate left) **draws 2 cards** AND skips turn | For `k` Sevens: immediate left neighbor receives **all `2 × k` penalty cards** (draws are NOT split across players); `k` players skip clockwise. If `k >= opponentsCount`, turn loops back to active player (no self-skip) |
| **`8`** | Immediate left neighbor **draws 1 card** and **still takes their turn** (does not skip) | For `k` Eights: immediate left neighbor draws **`k` cards** and plays their turn |
| **`9`** | Neutral | Same-rank chaining allowed |
| **`10`** | Neutral | Same-rank chaining allowed |
| **`J`** | **Wild / Suit Change:** playable on any card; player selects the new `activeSuit` | Single or multiple Jacks allowed; player declares `activeSuit` once for the final Jack |
| **`Q`** | Neutral | Same-rank chaining allowed |
| **`K`** | Neutral | Same-rank chaining allowed |
| **`A`** | Next clockwise player **skips turn** (no draw) | For `k` Aces: `k` players skip clockwise. If `k >= opponentsCount`, turn loops back to active player (no self-skip) |

> **Important:** All draw penalties from `7` (`+2 × k`) and `8` (`+1 × k`) apply **strictly to the immediate neighbor to the left** of the active player.

---

## 4. Drawing & Passing on a Normal Turn

When the active player does not have an uncovered `6` and cannot (or chooses not to) play a card:
* The player draws **1 card** from the draw deck (at most 1 voluntary draw per normal turn).
* If the drawn card enables a legal play, the player may play it; otherwise, the player presses **Pass Turn** to end their turn without drawing any additional cards.
* If the player chooses to pass immediately without playing, they are not required to keep drawing until finding a match.

---

## 5. Deck Exhaustion & Reshuffle

1. **Standard Reshuffle:** Whenever a draw is required and the draw deck is empty, keep the **top card** on the discard pile, shuffle all remaining discard-pile cards to form a new draw deck, and continue drawing.
2. **Total Exhaustion (Stalemate Corner Case):** If a draw is required, the draw deck is empty, and the discard pile contains `<= 1` card (all other cards are held in players' hands, so reshuffling yields `0` cards), **immediately end the current round** and tally penalty points for all players' remaining hands.

---

## 6. Round End Conditions

A round ends immediately when **any** of the following occurs:

1. **Empty Hand:** A player legally plays their last card (cannot be an uncovered `6`).
2. **«Bridge!» (Four of a Kind in a Row — Automatic):** **4 cards of the same rank** land **consecutively** on top of the discard pile — whether played by one player in a single turn or accumulated across consecutive turns by multiple players (e.g., Player A plays `[Q♠, Q♥]` and Player B follows with `[Q♦, Q♣]`). The round ends **automatically and immediately** (no opt-out prompt) and **all** players tally points for cards remaining in hand.
3. **Total Deck Exhaustion:** No cards remain to draw or reshuffle when a draw is required (Section 5.2).

### 6.1 Round Results & Continue Confirmation Gate

* **Revealed results:** When a round ends, the results reveal every player's **remaining hand** (the basis of the penalty points). Only when the round ended by **Empty Hand** the finisher also shows their **last move** (the final played cards in play order); a «Bridge!» or Deck Exhaustion end has no last move. Hands are never visible to other players before the round ends.
* **Confirmation gate:** If the round ends **without** ending the match, the next round is **not dealt automatically**. The table waits until **every seated player confirms Continue** (confirming twice is harmless). Bots confirm immediately, so only humans are waited for. Until then every gameplay action is rejected with `ROUND_AWAITING_CONTINUE` and no seat is active.
* **AFK timeout:** If someone does not confirm within **60 seconds** of the round end, all silent players are confirmed automatically (multiplayer backend; see [`docs/mvp-backend-spec.md`](mvp-backend-spec.md)).
* **Next round:** Once all players are confirmed, the next round is dealt and the previous round winner (or the triggering actor) leads, unchanged from the "Who Leads First" rule in Section 1.
* **Match end:** When the round also ends the match (`> +125` / `< -125`) there is no gate; the results (remaining hands and last move) are shown on the Match Finished standings.
* **Client hint (Draw / Pass):** On the local player's turn, if there is **no legal complete turn** (no card sequence that passes the `canCommitTurn` check; a `6` that cannot be covered does not count as a legal turn), the **Draw** button (before drawing) or **Pass** button (after drawing) pulses with a slow breathing highlight. It is purely a UI hint and never changes the rules.

---

## 7. Scoring & Match Win / Loss Conditions (`±125`)

At the end of every round, each player adds penalty points for cards still remaining in their hand:

| Card Rank | Penalty Points |
| --- | --- |
| `6`, `7`, `8`, `9` | **0** |
| `10` | **10** |
| `Q` (Queen) | **10** |
| `K` (King) | **10** |
| `A` (Ace) | **15** |
| `J` (Jack) | **20** |

### Special Scoring Rules
* **Jack Finish Bonus:** If a player ends the round by emptying their hand with **1 or more Jacks (`J`)** as their final played card(s), subtract **`20` points per final Jack** from that player's cumulative score (`-20` for 1 Jack, `-40` for 2 Jacks, etc.).
* **Exact `+125` Reset:** If a player's cumulative score lands on **exact `+125`**, their score resets to **`0`**.

### Match End Thresholds (`±125`)
* **Loss (`> +125`):** As soon as any player's cumulative match score **exceeds `+125`** (`score > 125`), the current match ends. Each player who exceeded `+125` receives **`+1` loss point** in the table's overall standings; players who stayed `<= 125` receive `0`.
* **Instant Negative Win (`< -125`):** If a player repeatedly finishes rounds with Jacks and their cumulative match score **exceeds `-125` into negative territory** (`score < -125`), that player **automatically wins the match immediately** (`0` loss points added to the winner; every other player at the table receives **`+1` loss point**).

---

## 8. Endless Table Session & Overall Table Standings

A **Street Bridge** table runs as a **continuous (endless) session** organized into three nested levels:

```text
Table Session (endless until a player leaves)
 └── Match / Game (plays until someone crosses +125 or -125)
      └── Round (plays until empty hand, "Bridge!", or deck exhaustion)
```

* **Table Loss Counter (`tableLosses`):** Across matches at the same table, each player tracks a cumulative **loss counter** (not a win counter). For example, a scoreboard of `Player A: 7 | Player B: 11` means Player A has lost 7 matches and Player B has lost 11 matches (lower is better).
* **Host Match-End Decision (`match_finished`):** When a match finishes (`> +125` or `< -125`), the table enters `match_finished`, displays the match summary and updated `tableLosses` standings, and prompts the **table host** to choose:
  * **Play Again:** Resets every player's `matchScores` to `0` (preserving cumulative `tableLosses`) and immediately deals the next match at the same table.
  * **Close Table:** Ends the table session, records final standings in match history, and returns players to the Main Menu.
* **Private Invite Lobby (MVP):** Players do not browse a public table directory. The host creates a private table, invites 1 to 3 online players (searching by the 4-digit `Guest_XXXX` code), can kick seated guests in the lobby, and starts once at least 1 invited player has accepted or a bot has been added (minimum 2 seated players).
* **Disconnects, Leaves & Match History:** Only **completed matches** that cross `+125` or `-125` are recorded in match history; aborted matches are never recorded. If a guest leaves mid-match (or stays disconnected past the pause decision / 2-minute timeout), the active match aborts, only that guest is removed, and the host plus all other remaining guests return to the table lobby (`waiting`) so the host can invite replacements or start with remaining seats. If the host closes/leaves the table (or stays disconnected when a guest ends the paused match), the table closes (`closed`) and all players return to the Main Menu. See [`docs/mvp-backend-spec.md`](mvp-backend-spec.md) for the full reconnect protocol.

---

## 9. Bots (`Bot_XXXX`)

* **Who:** The host can seat server-driven bots (one difficulty level, **"Normal"**) in free seats of the lobby, including a solo game (host + 1–3 bots). A bot is shown as `Bot_XXXX` (4 digits, unique per table) with a robot icon, can be removed by the host between matches, and stays seated on **Play Again**.
* **Same rules:** Bots play by exactly the rules above; the multiplayer backend validates their moves like any other. The bot only sees public table state and its own hand.
* **Strategy ("Normal"):** empty the hand when possible (preferably finishing on Jacks for the bonus), land «Bridge!» when its own leftover is cheap, otherwise dump the highest-penalty cards (`J`, `A`, then `10`/`Q`/`K`), chain same ranks and pass draw penalties to the neighbor. It keeps Jacks as wild cards (drawing first) unless a Jack finishes the round or nothing else fits, and declares the suit it holds most of. With no legal turn it draws once and then passes.
* **Pacing:** Each bot action (play, draw or pass) is a separate move shown about **1 second** apart.
* **Connection & Continue:** Bots never disconnect (pause and abort concern humans only) and confirm the round-end Continue gate immediately.
* **History & rating:** Matches with bots are **casual**: they are saved in the humans' match history (marked "With bots") but never count toward a rating. Bots have no history of their own.
