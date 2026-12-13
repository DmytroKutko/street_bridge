# Skill: Street Bridge Game Rules Engine & Multiplayer Parity

This skill defines the engineering contracts, state-machine invariants, and Dart ↔ TypeScript parity rules for the **Street Bridge** rules engine.

Read [`docs/game-rules.md`](../../docs/game-rules.md) alongside this skill before creating or modifying code in `lib/features/game/domain/rules/`, `GameBloc`, or `supabase/functions/_shared/game_rules/`.

---

## 1. Dual-Runtime Parity (`Dart` ↔ `TypeScript`)

Street Bridge rules run in two pure-logic packages that MUST stay behaviorally identical:
* **Flutter Client (instant local UI hints):** `lib/features/game/domain/rules/`
* **Supabase Backend (Authoritative PvP multiplayer validator):** `supabase/functions/_shared/game_rules/`

### Parity Rules
1. Both modules MUST remain **100% pure** (zero Flutter, Flame, Supabase, Deno HTTP, or database imports).
2. Never use unseeded `Random()` / `Math.random()` inside rule reducers or shufflers — inject a **seeded PRNG** so shuffles and bug reproductions are 100% deterministic.
3. Maintain a single shared JSON test-vector suite (`supabase/functions/_shared/game_rules/test_vectors.json`) executed by **both** `flutter test` and Deno tests whenever any rule changes.
4. Any rule change MUST update Dart, TypeScript, `docs/game-rules.md`, and `test_vectors.json` in the same PR.
5. **Scope:** **2 to 4 seats** — humans plus optional server bots (`PlayerSeat.isBot`, Section 5). The initial flipped discard card is neutral (no opening penalty or uncovered-`6` lock), the **previous round winner leads the next round**, «Bridge!» ends the round automatically, and crossing `±125` transitions the table to `match_finished` awaiting the host's **Play Again** or **Close Table** action.

---

## 2. Atomic Ordered-Sequence Turn Protocol

Turns are NEVER transmitted card-by-card over the network. Instead, the client builds a local ordered draft and submits one atomic command:

```text
PlayTurnCommand {
  cards: Card[],            // Ordered sequence [c1, c2, ...] matching UI badges 1, 2, 3...
  declaredSuit?: Suit       // Required iff the final card in `cards` is a Jack (J)
}
```

### Required Pure Engine Functions (Both Dart & TS)
1. **`getSelectableNextCards(tableState, hand, draftCards)`** → returns the set of cards in `hand` that can legally be appended next to `draftCards` (powers instant 0 ms client highlighting and order badges `1, 2, 3...`).
2. **`canCommitTurn(tableState, hand, draftCards, declaredSuit)`** → returns `true` iff `draftCards` forms a complete legal turn (rejects empty drafts, uncovered trailing `6`, or trailing `J` without `declaredSuit`).
3. **`applyTurn(matchState, playerId, command)`** → validates full sequence, updates discard pile & `consecutiveSameRankCount`, applies draw/skip effects, performs deck reshuffles, checks round/match end conditions (`empty hand`, `Bridge!` 4-of-a-kind, total deck exhaustion, `±125` scoring), and returns the next immutable state + structured domain events.
4. **`confirmRoundContinue(session, seatIndex, rng, {autoConfirmAll})`** → the round-end confirmation gate (idempotent per seat; with `autoConfirmAll` every silent seat is confirmed). Emits `round_continue_updated`, and once every seated player confirmed deals the next round (`round_started`). Fails with `ROUND_NOT_AWAITING_CONTINUE` when no gate is open.

---

## 3. Non-Negotiable Engine Invariants

Every implementation and test suite MUST enforce these invariants:

1. **36-Card Deck (`6`–`A`) & 5-Card Deal:** Never accidentally generate 52 cards (`2`–`5` excluded) or default to Contract Bridge trick-taking logic.
2. **Uncovered `6` Lock:** `canCommitTurn` MUST return `false` while the trailing card is an uncovered `6` — even if the player's hand is now empty (cannot win on an uncovered `6`).
3. **In-Turn Extra-Turn Loop (No Self-Skip):** Track accumulated skips per turn segment against `opponentsCount = playerCount - 1`:
   * Whenever `segmentSkips >= opponentsCount` (via `7`s and/or `A`s), turn control loops back to the active player **inside the same draft sequence**, unlocking legal follow-up cards of any matching suit/rank (or `J`) in `getSelectableNextCards`.
   * Overflowing skips (`segmentSkips > opponentsCount`) MUST NEVER skip the active player.
4. **Penalty Draw Targeting:** All draw penalties from `7` (`+2 × k`) and `8` (`+1 × k`) go **strictly to the immediate left (next clockwise) player**, never distributed across skipped players.
5. **Cross-Turn «Bridge!» Detection:** Persist `consecutiveSameRankCount` (and `lastDiscardRank`) in `RoundState` across turns — not just within a single turn — so 4 consecutive cards of the same rank across different players trigger immediate round end + score tally.
6. **Zero Infinite Loops on Empty Deck:** Before every draw, if `drawDeck.isEmpty` and `discardPile.length > 1`, reshuffle `discardPile[0..length-2]` keeping the top card. If `drawDeck.isEmpty` and `discardPile.length <= 1`, terminate the round immediately and tally scores.
7. **Symmetric `±125` Match Limits & Endless Table Standings:**
   * Values: `6–9 = 0`, `10 = 10`, `Q = 10`, `K = 10`, `A = 15`, `J = 20`.
   * Finishing a round on `n` Jacks subtracts `20 × n` from the finisher's match score.
   * Exact `+125` resets cumulative match score to `0`; `score > 125` ends the match (player(s) `> 125` get `+1` in `tableLosses`); `score < -125` ends the match as an instant win (winner gets `0`, all opponents get `+1` in `tableLosses`).
   * Model **three distinct state scopes**: `TableSessionState` (endless session holding persistent `tableLosses` per player until someone leaves) → `MatchState` (per-match `matchScores` resetting to `0` after each completed match) → `RoundState` (deck, discard pile, `consecutiveSameRankCount`, hands, active turn).

8. **Round-End Continue Gate (No Automatic Deal):** When a round ends but the match does not, `applyTurn` / `applyDrawCard` / `applyPassTurn` MUST NOT deal the next round. They set `MatchState.roundContinue = { nextRoundLeadSeat, confirmedSeatIndices: [], deadlineAt }` and keep `lastRoundEnd` plus the ended round's state (remaining hands). While the gate is open every gameplay action fails with `ROUND_AWAITING_CONTINUE` and the sanitized view reports `activeSeatIndex = null`; only `confirmRoundContinue` (in BOTH Dart and TS) can deal the next round. `round_ended` carries `final_hands` and `finisher_last_move` (play order, only for `empty_hand`; `null` for `bridge` / `deck_exhausted`). The sanitized view exposes `round_end` only while the gate is open or after the match finished, plus `round_continue`. `test_vectors.json` covers `expectedFinisherLastMove`. `match_finished` has no gate.

---

## 4. Server-Authoritative Multiplayer & Hidden Information

* In online matches, the **Supabase backend** holds the full deck and all players' hands.
* Broadcast **sanitized per-player views** only: each client receives its own `hand` plus opponents' `cardCount` (NEVER opponents' hidden cards or draw-deck order).
* The client uses `lib/features/game/domain/rules/` strictly for optimistic UI hints (`getSelectableNextCards`, `canCommitTurn`), while the backend validates and resolves every `PlayTurnCommand` authoritatively.

---

## 5. Server Bots (`_shared/game_rules/bot.ts`, TypeScript only)

* `chooseBotCommand(session, seatIndex, rng) → RuleResult<BotCommand>` returns ONE action (`play_turn` with optional `declaredSuit`, `draw_card` or `pass_turn`) for the active bot seat. It is a **strategy, not a rule**: it builds candidates only through `getSelectableNextCards` / `validateTurnSequence`, and every command is then applied by `applyTurn` / `applyDrawCard` / `applyPassTurn` like a human move.
* **Pure and deterministic:** no I/O, no `Math.random()`; ties break with the injected seeded PRNG (the backend seeds it from `rngSeed` + `state_version`). It may read only public state plus the bot's own hand (never other hands or the deck order).
* **No Dart counterpart:** the client never decides bot moves, so `lib/features/game/domain/rules/` needs no bot and `test_vectors.json` is unaffected. Dart only mirrors the seat flag (`SanitizedSeatSummary.isBot`).
* **Seats:** `PlayerSeat.isBot` / `SanitizedSeatSummary.isBot`; `withBotRoundContinueConfirmations(session)` pre-confirms bot seats when the Continue gate opens (backend-only stamp, like `withRoundContinueDeadline`).
* **Tests (`bot_test.ts`):** targeted heuristics (finish, Jack finish + suit, penalty dump, same-rank chain, covering `6`, Jack keeping, «Bridge!», draw → pass) plus a property test that plays whole bot-only matches for 2–4 seats and asserts every bot command is legal and every match finishes.
