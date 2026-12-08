import {
  type Card,
  cardKey,
  errResult,
  okResult,
  type Rank,
  type RoundState,
  type RuleResult,
  type Suit,
} from "./types.ts";

/** Internal walk state accumulated across a local ordered card draft. */
export interface DraftProgress {
  readonly isSegmentStart: boolean;
  readonly currentSuit: Suit;
  readonly currentRank: Rank;
  readonly needsSixCover: boolean;
  /** Skips (`7` / `A`) accumulated in the current turn segment. */
  readonly segmentSkips: number;
  /** True once `segmentSkips >= opponentsCount` loops turn back to actor. */
  readonly loopUnlocked: boolean;
  readonly consecutiveRank: Rank;
  readonly consecutiveCount: number;
  readonly bridgeTriggered: boolean;
  /** Total draw penalty cards accumulated (`2` per `7`, `1` per `8`). */
  readonly drawPenaltyCount: number;
}

export interface ValidatedTurnSequence {
  readonly progress: DraftProgress;
  readonly lastCard: Card;
  readonly nextActiveSuit: Suit;
  readonly trailingJackCount: number;
}

function initialDraftProgress(round: RoundState): DraftProgress {
  return {
    isSegmentStart: true,
    currentSuit: round.activeSuit,
    currentRank: round.topRank,
    needsSixCover: round.uncoveredSixPending,
    segmentSkips: 0,
    loopUnlocked: false,
    consecutiveRank: round.topRank,
    consecutiveCount: round.consecutiveSameRankCount,
    bridgeTriggered: false,
    drawPenaltyCount: 0,
  };
}

function isCardLegalNext(progress: DraftProgress, card: Card): boolean {
  // Four-of-a-kind "Bridge!" ends the round immediately; no further cards fit.
  if (progress.bridgeTriggered) {
    return false;
  }

  // An uncovered 6 must be covered by another 6, the top 6's suit, or a Jack.
  if (progress.needsSixCover) {
    return (
      card.rank === "6" ||
      card.suit === progress.currentSuit ||
      card.rank === "J"
    );
  }

  // First card of the turn OR after an in-turn extra-turn loop unlocked.
  if (progress.isSegmentStart || progress.loopUnlocked) {
    return (
      card.suit === progress.currentSuit ||
      card.rank === progress.currentRank ||
      card.rank === "J"
    );
  }

  // Standard mid-turn chaining: same rank only.
  return card.rank === progress.currentRank;
}

function advanceDraftProgress(
  progress: DraftProgress,
  card: Card,
  opponentsCount: number,
): DraftProgress {
  // Starting a new rank after an extra-turn loop begins a fresh skip segment,
  // whereas continuing the same skip rank (e.g. 3rd 7 vs 2 opponents) keeps
  // accumulating without ever triggering a self-skip.
  const startsFreshSegment = progress.isSegmentStart ||
    (progress.loopUnlocked && card.rank !== progress.currentRank);
  const baseSkips = startsFreshSegment ? 0 : progress.segmentSkips;
  const skipGain = card.rank === "7" || card.rank === "A" ? 1 : 0;
  const segmentSkips = baseSkips + skipGain;

  const needsSixCover = card.rank === "6";
  const loopUnlocked = !needsSixCover && segmentSkips >= opponentsCount;

  const consecutiveCount = card.rank === progress.consecutiveRank
    ? progress.consecutiveCount + 1
    : 1;
  const bridgeTriggered = consecutiveCount >= 4;

  const drawGain = card.rank === "7" ? 2 : card.rank === "8" ? 1 : 0;

  return {
    isSegmentStart: false,
    currentSuit: card.suit,
    currentRank: card.rank,
    needsSixCover,
    segmentSkips,
    loopUnlocked,
    consecutiveRank: card.rank,
    consecutiveCount,
    bridgeTriggered,
    drawPenaltyCount: progress.drawPenaltyCount + drawGain,
  };
}

function walkDraft(
  round: RoundState,
  seatCount: number,
  hand: readonly Card[],
  draftCards: readonly Card[],
): RuleResult<{
  readonly progress: DraftProgress;
  readonly usedKeys: ReadonlySet<string>;
}> {
  if (seatCount < 2 || seatCount > 4) {
    return errResult(
      "INVALID_PLAYER_COUNT",
      "Seat count must be between 2 and 4.",
    );
  }

  const opponentsCount = seatCount - 1;
  const handKeys = new Set(hand.map(cardKey));
  const usedKeys = new Set<string>();
  let progress = initialDraftProgress(round);

  for (const card of draftCards) {
    const key = cardKey(card);
    if (usedKeys.has(key)) {
      return errResult(
        "DUPLICATE_CARD_IN_TURN",
        `Duplicate card ${key} in turn sequence.`,
      );
    }
    if (!handKeys.has(key)) {
      return errResult(
        "CARD_NOT_IN_HAND",
        `Card ${key} is not in the active player's hand.`,
      );
    }
    if (!isCardLegalNext(progress, card)) {
      return errResult(
        "ILLEGAL_SEQUENCE",
        `Card ${key} cannot legally follow the current turn state.`,
      );
    }
    usedKeys.add(key);
    progress = advanceDraftProgress(progress, card, opponentsCount);
  }

  return okResult({ progress, usedKeys });
}

/**
 * Returns all remaining cards in `hand` (excluding cards already placed in
 * `draftCards`) that can legally be appended next in the atomic turn sequence.
 */
export function getSelectableNextCards(
  round: RoundState,
  hand: readonly Card[],
  draftCards: readonly Card[],
  seatCount?: number,
): readonly Card[] {
  const resolvedSeatCount = seatCount ?? Object.keys(round.hands).length;
  const walked = walkDraft(round, resolvedSeatCount, hand, draftCards);
  if (!walked.ok) {
    return [];
  }

  const { progress, usedKeys } = walked.value;
  return hand.filter(
    (card) => !usedKeys.has(cardKey(card)) && isCardLegalNext(progress, card),
  );
}

/**
 * Validates an atomic turn sequence and returns structured metadata or the
 * specific `RuleErrorCode` explaining why the turn cannot be committed.
 */
export function validateTurnSequence(
  round: RoundState,
  seatCount: number,
  hand: readonly Card[],
  draftCards: readonly Card[],
  declaredSuit?: Suit,
): RuleResult<ValidatedTurnSequence> {
  if (draftCards.length === 0) {
    return errResult("EMPTY_TURN", "Turn must contain at least one card.");
  }

  const walked = walkDraft(round, seatCount, hand, draftCards);
  if (!walked.ok) {
    return walked;
  }

  const { progress } = walked.value;
  const lastCard = draftCards[draftCards.length - 1];
  if (lastCard === undefined) {
    return errResult("EMPTY_TURN", "Turn must contain at least one card.");
  }

  // Cannot commit or win on an uncovered 6 (unless 4 sixes triggered Bridge!).
  if (progress.needsSixCover && !progress.bridgeTriggered) {
    return errResult(
      "UNCOVERED_SIX",
      "A played 6 must be covered within the same turn before committing.",
    );
  }

  if (lastCard.rank === "J") {
    if (declaredSuit === undefined) {
      return errResult(
        "DECLARED_SUIT_REQUIRED",
        "Ending a turn on a Jack requires declaring the new active suit.",
      );
    }
  } else if (declaredSuit !== undefined) {
    return errResult(
      "UNEXPECTED_DECLARED_SUIT",
      "declaredSuit may only be provided when the final card is a Jack.",
    );
  }

  let trailingJackCount = 0;
  for (let i = draftCards.length - 1; i >= 0; i -= 1) {
    if (draftCards[i]?.rank === "J") {
      trailingJackCount += 1;
    } else {
      break;
    }
  }

  const nextActiveSuit = lastCard.rank === "J"
    ? declaredSuit as Suit
    : lastCard.suit;

  return okResult({
    progress,
    lastCard,
    nextActiveSuit,
    trailingJackCount,
  });
}

/** Returns `true` iff `draftCards` (+ optional `declaredSuit`) is committable. */
export function canCommitTurn(
  round: RoundState,
  seatCount: number,
  hand: readonly Card[],
  draftCards: readonly Card[],
  declaredSuit?: Suit,
): boolean {
  return validateTurnSequence(
    round,
    seatCount,
    hand,
    draftCards,
    declaredSuit,
  ).ok;
}
