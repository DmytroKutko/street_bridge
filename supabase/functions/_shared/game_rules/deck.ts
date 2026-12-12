import {
  type Card,
  errResult,
  okResult,
  type PlayerSeat,
  type Prng,
  RANKS,
  type RoundState,
  type RuleResult,
  SUITS,
} from "./types.ts";

export const CARDS_PER_HAND = 5;
export const MIN_PLAYERS = 2;
export const MAX_PLAYERS = 4;

export interface DealRoundParams {
  readonly seats: readonly PlayerSeat[];
  readonly roundNumber: number;
  readonly startingSeatIndex: number;
  readonly seed: number;
}

export interface DealRoundWithRngParams {
  readonly seats: readonly PlayerSeat[];
  readonly roundNumber: number;
  readonly startingSeatIndex: number;
  readonly rng: Prng;
}

export interface DrawWithReshuffleResult {
  readonly drawn: readonly Card[];
  readonly drawDeck: readonly Card[];
  readonly discardPile: readonly Card[];
  /** New draw-deck size after each reshuffle triggered during this draw. */
  readonly reshuffledDeckSizes: readonly number[];
  /** True iff deck & recyclable discard ran completely dry before finishing. */
  readonly exhausted: boolean;
}

/**
 * Deterministic Mulberry32 PRNG producing floats in `[0, 1)`.
 * Pure 32-bit math for exact Dart <-> TypeScript cross-runtime parity.
 */
export function createSeededPrng(seed: number): Prng {
  let state = seed >>> 0;
  return () => {
    state = (state + 0x6d2b79f5) >>> 0;
    let t = Math.imul(state ^ (state >>> 15), 1 | state);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

/** Creates the canonical 36-card Street Bridge deck (ranks 6..A x 4 suits). */
export function createDeck36(): readonly Card[] {
  const deck: Card[] = [];
  for (const suit of SUITS) {
    for (const rank of RANKS) {
      deck.push({ suit, rank });
    }
  }
  return deck;
}

/** Pure immutable Fisher-Yates shuffle using an injected deterministic PRNG. */
export function shuffleCards<T>(
  cards: readonly T[],
  rng: Prng,
): readonly T[] {
  const result = [...cards];
  for (let i = result.length - 1; i > 0; i -= 1) {
    const j = Math.floor(rng() * (i + 1));
    const current = result[i];
    const swap = result[j];
    if (current !== undefined && swap !== undefined) {
      result[i] = swap;
      result[j] = current;
    }
  }
  return result;
}

/** Deals a fresh Street Bridge round from a deterministic integer seed. */
export function dealRound(params: DealRoundParams): RuleResult<RoundState> {
  return dealRoundWithRng({
    seats: params.seats,
    roundNumber: params.roundNumber,
    startingSeatIndex: params.startingSeatIndex,
    rng: createSeededPrng(params.seed),
  });
}

/**
 * Deals 5 cards to each of 2-4 seats and flips 1 starting discard card.
 * The opening flipped card sets initial `activeSuit` and `topRank` with
 * `consecutiveSameRankCount: 1` and NEVER triggers penalties or a 6-cover lock.
 */
export function dealRoundWithRng(
  params: DealRoundWithRngParams,
): RuleResult<RoundState> {
  const { seats, roundNumber, startingSeatIndex, rng } = params;
  if (seats.length < MIN_PLAYERS || seats.length > MAX_PLAYERS) {
    return errResult(
      "INVALID_PLAYER_COUNT",
      `Street Bridge requires ${MIN_PLAYERS} to ${MAX_PLAYERS} players.`,
    );
  }
  if (!seats.some((seat) => seat.seatIndex === startingSeatIndex)) {
    return errResult(
      "INVALID_SEAT",
      `Starting seat ${startingSeatIndex} does not exist at this table.`,
    );
  }

  const deck = shuffleCards(createDeck36(), rng);
  const hands: Record<number, readonly Card[]> = {};
  let cursor = 0;

  for (const seat of seats) {
    hands[seat.seatIndex] = deck.slice(cursor, cursor + CARDS_PER_HAND);
    cursor += CARDS_PER_HAND;
  }

  const openingCard = deck[cursor];
  if (openingCard === undefined) {
    return errResult("INVALID_PLAYER_COUNT", "Unable to flip opening card.");
  }
  cursor += 1;

  return okResult({
    roundNumber,
    drawDeck: deck.slice(cursor),
    discardPile: [openingCard],
    activeSuit: openingCard.suit,
    topRank: openingCard.rank,
    consecutiveSameRankCount: 1,
    hands,
    activeSeatIndex: startingSeatIndex,
    hasDrawnThisTurn: false,
    uncoveredSixPending: false,
    lastActorSeatIndex: null,
  });
}

/**
 * Draws up to `count` cards from `drawDeck`, reshuffling buried discard cards
 * (everything below the top visible card) whenever `drawDeck` runs empty.
 * Terminates immediately with `exhausted: true` if no cards can be recycled.
 */
export function drawCardsWithReshuffle(
  drawDeck: readonly Card[],
  discardPile: readonly Card[],
  count: number,
  rng: Prng,
): DrawWithReshuffleResult {
  let currentDraw = [...drawDeck];
  let currentDiscard = [...discardPile];
  const drawn: Card[] = [];
  const reshuffledDeckSizes: number[] = [];
  let exhausted = false;

  for (let i = 0; i < count; i += 1) {
    if (currentDraw.length === 0) {
      if (currentDiscard.length > 1) {
        const topDiscard = currentDiscard[currentDiscard.length - 1];
        if (topDiscard === undefined) {
          exhausted = true;
          break;
        }
        const recyclable = currentDiscard.slice(0, currentDiscard.length - 1);
        currentDraw = [...shuffleCards(recyclable, rng)];
        currentDiscard = [topDiscard];
        reshuffledDeckSizes.push(currentDraw.length);
      } else {
        exhausted = true;
        break;
      }
    }

    const nextCard = currentDraw.shift();
    if (nextCard === undefined) {
      exhausted = true;
      break;
    }
    drawn.push(nextCard);
  }

  return {
    drawn,
    drawDeck: currentDraw,
    discardPile: currentDiscard,
    reshuffledDeckSizes,
    exhausted,
  };
}
