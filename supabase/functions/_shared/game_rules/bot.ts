import { calculateHandPenalty, getCardPenalty } from "./scoring.ts";
import {
  getSelectableNextCards,
  validateTurnSequence,
} from "./sequence_validator.ts";
import { assertActiveTurn } from "./session.ts";
import {
  type Card,
  cardKey,
  okResult,
  type Prng,
  type RoundState,
  type RuleResult,
  type Suit,
  SUITS,
  type TableSessionState,
} from "./types.ts";

/** The single bot difficulty level offered to hosts. */
export const BOT_LEVEL = "normal" as const;

/** One authoritative bot action; the backend commits each as its own move. */
export type BotCommand =
  | {
    readonly type: "play_turn";
    readonly cards: readonly Card[];
    readonly declaredSuit?: Suit;
  }
  | { readonly type: "draw_card" }
  | { readonly type: "pass_turn" };

/**
 * Upper bound on explored draft prefixes. Same-rank chains and `7`/`A` loops
 * can branch heavily on big penalty hands; the cap keeps a decision well under
 * a millisecond while the DFS order still reaches every short legal turn.
 */
const MAX_EXPLORED_DRAFTS = 4000;

/** A non-finishing Jack is worth more as a wild card later than as 20 points now. */
const JACK_KEEP_COST = 260;
const WIN_SCORE = 1_000_000;
const BRIDGE_BONUS = 300;
/** Bridge only pays off when the bot itself is left with little to tally. */
const BRIDGE_SAFE_PENALTY = 20;

interface Candidate {
  readonly cards: readonly Card[];
  readonly declaredSuit?: Suit;
  readonly score: number;
}

/**
 * Picks the "Normal" bot's next action for `seatIndex`.
 *
 * Heuristic, in priority order: empty the hand (ideally on Jacks for the
 * finish bonus) → land «Bridge!» when the bot's own leftover is cheap → dump
 * the highest-penalty cards → play more cards → hand draw penalties to the
 * neighbour. Jacks are kept as wild cards unless they finish the round or no
 * other play exists after drawing. Without a legal turn the bot draws once,
 * then passes. Ties are broken by `rng`, so a seeded PRNG makes the bot fully
 * deterministic. Only public information plus the bot's own hand is used.
 */
export function chooseBotCommand(
  session: TableSessionState,
  seatIndex: number,
  rng: Prng,
): RuleResult<BotCommand> {
  const active = assertActiveTurn(session, seatIndex);
  if (!active.ok) return active;
  const { round } = active.value;
  const hand = round.hands[seatIndex] ?? [];
  const seatCount = session.seats.length;

  const candidates = enumerateLegalTurns(round, seatCount, hand, rng);
  const canDraw = round.uncoveredSixPending || !round.hasDrawnThisTurn;
  if (candidates.length === 0) {
    return okResult(canDraw ? { type: "draw_card" } : { type: "pass_turn" });
  }

  // Save the wild card: with only Jack plays available and a big hand, try the
  // free draw first and keep the Jack for a later suit switch or finish.
  const onlyJackPlays = candidates.every((c) =>
    c.cards.some((card) => card.rank === "J") &&
    c.cards.length < hand.length
  );
  if (onlyJackPlays && canDraw && hand.length > 2) {
    return okResult({ type: "draw_card" });
  }

  const best = pickBest(candidates, rng);
  return okResult({
    type: "play_turn",
    cards: best.cards,
    ...(best.declaredSuit !== undefined
      ? { declaredSuit: best.declaredSuit }
      : {}),
  });
}

/** Depth-first enumeration of every committable turn reachable within the cap. */
function enumerateLegalTurns(
  round: RoundState,
  seatCount: number,
  hand: readonly Card[],
  rng: Prng,
): readonly Candidate[] {
  const candidates: Candidate[] = [];
  const seen = new Set<string>();
  let explored = 0;

  const visit = (draft: readonly Card[]): void => {
    if (explored >= MAX_EXPLORED_DRAFTS) return;
    explored += 1;
    if (draft.length > 0) {
      const candidate = evaluateDraft(round, seatCount, hand, draft, rng);
      if (candidate) {
        // Different orders of the same cards ending on the same card resolve
        // identically; keep the first to bound the candidate list.
        const key = `${[...draft].map(cardKey).sort().join(",")}|${
          cardKey(draft[draft.length - 1] as Card)
        }`;
        if (!seen.has(key)) {
          seen.add(key);
          candidates.push(candidate);
        }
      }
    }
    for (const next of getSelectableNextCards(round, hand, draft, seatCount)) {
      visit([...draft, next]);
    }
  };

  visit([]);
  return candidates;
}

function evaluateDraft(
  round: RoundState,
  seatCount: number,
  hand: readonly Card[],
  draft: readonly Card[],
  rng: Prng,
): Candidate | null {
  const last = draft[draft.length - 1];
  if (last === undefined) return null;
  const playedKeys = new Set(draft.map(cardKey));
  const remaining = hand.filter((card) => !playedKeys.has(cardKey(card)));
  const declaredSuit = last.rank === "J"
    ? chooseDeclaredSuit(remaining, rng)
    : undefined;

  const validated = validateTurnSequence(
    round,
    seatCount,
    hand,
    draft,
    declaredSuit,
  );
  if (!validated.ok) return null;
  const { progress, trailingJackCount, nextActiveSuit } = validated.value;

  let score: number;
  if (remaining.length === 0) {
    score = WIN_SCORE + trailingJackCount * 1000;
  } else {
    const dumped = draft.reduce((sum, c) => sum + getCardPenalty(c.rank), 0);
    const jacksSpent = draft.filter((c) => c.rank === "J").length;
    const followUps = remaining.filter((c) =>
      c.suit === nextActiveSuit || c.rank === "J"
    ).length;
    score = dumped * 10 +
      draft.length * 3 +
      progress.drawPenaltyCount * 4 +
      followUps * 2 -
      jacksSpent * JACK_KEEP_COST;
    if (progress.bridgeTriggered) {
      score += calculateHandPenalty(remaining) <= BRIDGE_SAFE_PENALTY
        ? BRIDGE_BONUS
        : BRIDGE_BONUS / 3;
    }
  }

  return {
    cards: [...draft],
    ...(declaredSuit !== undefined ? { declaredSuit } : {}),
    score,
  };
}

/** Declares the suit the bot holds most of, weighted by penalty to unload. */
function chooseDeclaredSuit(remaining: readonly Card[], rng: Prng): Suit {
  let bestSuits: Suit[] = [];
  let bestWeight = -1;
  for (const suit of SUITS) {
    const weight = remaining
      .filter((card) => card.suit === suit && card.rank !== "J")
      .reduce((sum, card) => sum + 10 + getCardPenalty(card.rank), 0);
    if (weight > bestWeight) {
      bestWeight = weight;
      bestSuits = [suit];
    } else if (weight === bestWeight) {
      bestSuits.push(suit);
    }
  }
  return pickRandom(bestSuits, rng) ?? SUITS[0];
}

function pickBest(candidates: readonly Candidate[], rng: Prng): Candidate {
  let top = -Infinity;
  for (const c of candidates) top = Math.max(top, c.score);
  const tied = candidates.filter((c) => c.score === top);
  return pickRandom(tied, rng) ?? (candidates[0] as Candidate);
}

function pickRandom<T>(items: readonly T[], rng: Prng): T | undefined {
  if (items.length <= 1) return items[0];
  return items[Math.floor(rng() * items.length) % items.length];
}
