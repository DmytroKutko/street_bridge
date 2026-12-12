import { type Card, type MatchEndReason, type Rank } from "./types.ts";

export const MATCH_SCORE_LIMIT = 125;
export const JACK_FINISH_BONUS_PER_CARD = 20;

export const CARD_PENALTY_POINTS: Readonly<Record<Rank, number>> = {
  "6": 0,
  "7": 0,
  "8": 0,
  "9": 0,
  "10": 10,
  J: 20,
  Q: 10,
  K: 10,
  A: 15,
};

export interface ApplyRoundScoringParams {
  readonly matchScores: Readonly<Record<number, number>>;
  readonly hands: Readonly<Record<number, readonly Card[]>>;
  /** Seat that emptied their hand, or `null` for Bridge! / deck exhaustion. */
  readonly finishedBySeatIndex: number | null;
  /** Number of consecutive trailing Jacks in the finishing move (0 if none). */
  readonly trailingJackCount: number;
}

export interface RoundScoringResult {
  readonly handPenalties: Readonly<Record<number, number>>;
  readonly roundScoreDeltas: Readonly<Record<number, number>>;
  readonly updatedMatchScores: Readonly<Record<number, number>>;
  readonly resetToZeroSeatIndices: readonly number[];
  readonly matchEnded: boolean;
  readonly matchEndReason: MatchEndReason | null;
  readonly winnerSeatIndex: number | null;
  readonly loserSeatIndices: readonly number[];
}

/** Returns the penalty points for a single card rank. */
export function getCardPenalty(rank: Rank): number {
  return CARD_PENALTY_POINTS[rank];
}

/** Sums penalty points for all cards remaining in a player's hand. */
export function calculateHandPenalty(hand: readonly Card[]): number {
  let total = 0;
  for (const card of hand) {
    total += CARD_PENALTY_POINTS[card.rank];
  }
  return total;
}

/**
 * Applies end-of-round scoring across all seats:
 * - Adds remaining hand penalties.
 * - Subtracts `20 * trailingJackCount` if `finishedBySeatIndex` ended on Jacks.
 * - Resets cumulative score to `0` when landing on exact `+125`.
 * - Evaluates `< -125` (instant negative win) and `> +125` (match loss).
 */
export function applyRoundScoring(
  params: ApplyRoundScoringParams,
): RoundScoringResult {
  const { matchScores, hands, finishedBySeatIndex, trailingJackCount } = params;

  const seatSet = new Set<number>();
  for (const key of Object.keys(matchScores)) {
    seatSet.add(Number(key));
  }
  for (const key of Object.keys(hands)) {
    seatSet.add(Number(key));
  }
  const seatIndices = [...seatSet].sort((a, b) => a - b);

  const handPenalties: Record<number, number> = {};
  const roundScoreDeltas: Record<number, number> = {};
  const updatedMatchScores: Record<number, number> = {};
  const resetToZeroSeatIndices: number[] = [];

  for (const seatIndex of seatIndices) {
    const hand = hands[seatIndex] ?? [];
    const baseScore = matchScores[seatIndex] ?? 0;
    const penalty = calculateHandPenalty(hand);
    const jackBonus = finishedBySeatIndex === seatIndex && trailingJackCount > 0
      ? -JACK_FINISH_BONUS_PER_CARD * trailingJackCount
      : 0;
    const delta = penalty + jackBonus;
    const rawTotal = baseScore + delta;

    handPenalties[seatIndex] = penalty;
    roundScoreDeltas[seatIndex] = delta;

    // Exact +125 resets cumulative match score to 0 (exact -125 does NOT reset).
    if (rawTotal === MATCH_SCORE_LIMIT) {
      updatedMatchScores[seatIndex] = 0;
      resetToZeroSeatIndices.push(seatIndex);
    } else {
      updatedMatchScores[seatIndex] = rawTotal;
    }
  }

  // Check instant negative win (< -125) first: winner gets 0 losses, all others +1.
  const negativeWinner = seatIndices.find(
    (seat) => (updatedMatchScores[seat] ?? 0) < -MATCH_SCORE_LIMIT,
  );
  if (negativeWinner !== undefined) {
    return {
      handPenalties,
      roundScoreDeltas,
      updatedMatchScores,
      resetToZeroSeatIndices,
      matchEnded: true,
      matchEndReason: "instant_negative_win",
      winnerSeatIndex: negativeWinner,
      loserSeatIndices: seatIndices.filter((seat) => seat !== negativeWinner),
    };
  }

  const overLimitSeats = seatIndices.filter(
    (seat) => (updatedMatchScores[seat] ?? 0) > MATCH_SCORE_LIMIT,
  );
  if (overLimitSeats.length > 0) {
    const survivingSeats = seatIndices.filter(
      (seat) => (updatedMatchScores[seat] ?? 0) <= MATCH_SCORE_LIMIT,
    );
    const winnerSeatIndex = findUniqueLowestScoreSeat(
      survivingSeats,
      updatedMatchScores,
    );

    return {
      handPenalties,
      roundScoreDeltas,
      updatedMatchScores,
      resetToZeroSeatIndices,
      matchEnded: true,
      matchEndReason: "score_over_limit",
      winnerSeatIndex,
      loserSeatIndices: overLimitSeats,
    };
  }

  return {
    handPenalties,
    roundScoreDeltas,
    updatedMatchScores,
    resetToZeroSeatIndices,
    matchEnded: false,
    matchEndReason: null,
    winnerSeatIndex: null,
    loserSeatIndices: [],
  };
}

/** Increments cumulative `tableLosses` by `+1` for every seat in `loserSeatIndices`. */
export function applyTableLosses(
  tableLosses: Readonly<Record<number, number>>,
  loserSeatIndices: readonly number[],
): Readonly<Record<number, number>> {
  const updated: Record<number, number> = { ...tableLosses };
  for (const seatIndex of loserSeatIndices) {
    updated[seatIndex] = (updated[seatIndex] ?? 0) + 1;
  }
  return updated;
}

function findUniqueLowestScoreSeat(
  seats: readonly number[],
  scores: Readonly<Record<number, number>>,
): number | null {
  let bestSeat: number | null = null;
  let bestScore = Infinity;
  let tied = false;

  for (const seat of seats) {
    const score = scores[seat] ?? 0;
    if (score < bestScore) {
      bestScore = score;
      bestSeat = seat;
      tied = false;
    } else if (score === bestScore) {
      tied = true;
    }
  }

  return tied ? null : bestSeat;
}
