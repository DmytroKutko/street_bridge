/**
 * Pure domain types for the authoritative Street Bridge (36-card) rules engine.
 *
 * Three distinct immutable state scopes:
 * TableSessionState (endless table & tableLosses)
 *   -> MatchState (per-match ±125 matchScores)
 *     -> RoundState (deck, discard pile, hands, active turn)
 */

export const SUITS = ["spades", "hearts", "diamonds", "clubs"] as const;
export type Suit = (typeof SUITS)[number];

export const RANKS = [
  "6",
  "7",
  "8",
  "9",
  "10",
  "J",
  "Q",
  "K",
  "A",
] as const;
export type Rank = (typeof RANKS)[number];

export interface Card {
  readonly suit: Suit;
  readonly rank: Rank;
}

/** Atomic ordered-sequence move command submitted by the active player. */
export interface PlayTurnCommand {
  readonly cards: readonly Card[];
  /** Required iff the final card in `cards` is a Jack (`J`). */
  readonly declaredSuit?: Suit;
}

export interface PlayerSeat {
  readonly seatIndex: number;
  /** Firebase UID for humans; synthetic `bot:XXXX` id for server bots. */
  readonly userId: string;
  readonly displayName: string;
  /** Server-driven bot seat (never disconnects, auto-confirms Continue). */
  readonly isBot?: boolean;
}

/** Deterministic PRNG returning a float in `[0, 1)`. */
export type Prng = () => number;

/**
 * Per-round state.
 * Convention: `drawDeck[0]` is the next card to draw;
 * `discardPile[discardPile.length - 1]` is the top visible discard card.
 */
export interface RoundState {
  readonly roundNumber: number;
  readonly drawDeck: readonly Card[];
  readonly discardPile: readonly Card[];
  readonly activeSuit: Suit;
  readonly topRank: Rank;
  /** Persisted across turns to detect cross-turn "Bridge!" (4-of-a-kind). */
  readonly consecutiveSameRankCount: number;
  readonly hands: Readonly<Record<number, readonly Card[]>>;
  readonly activeSeatIndex: number;
  readonly hasDrawnThisTurn: boolean;
  readonly uncoveredSixPending: boolean;
  readonly lastActorSeatIndex: number | null;
}

export type MatchStatus = "in_progress" | "finished";

/** Final tally of a finished round, revealed to every seat once the round ends. */
export interface RoundEndSummary {
  readonly roundNumber: number;
  readonly reason: RoundEndReason;
  readonly finisherSeatIndex: number | null;
  readonly trailingJackCount: number;
  readonly handPenalties: Readonly<Record<number, number>>;
  readonly roundScoreDeltas: Readonly<Record<number, number>>;
  readonly updatedMatchScores: Readonly<Record<number, number>>;
  readonly resetToZeroSeatIndices: readonly number[];
  /** Cards left in every seat's hand when the round ended (penalty basis). */
  readonly finalHands: Readonly<Record<number, readonly Card[]>>;
  /** Finisher's final move in play order; only for `empty_hand` round ends. */
  readonly finisherLastMove: readonly Card[] | null;
}

/**
 * Gate between rounds: the next round is dealt only after every seat confirms
 * the results (or the backend AFK deadline auto-confirms the silent seats).
 */
export interface RoundContinueState {
  readonly nextRoundLeadSeat: number;
  readonly confirmedSeatIndices: readonly number[];
  /** Opaque ISO timestamp stamped by the backend; `null` in local/bot play. */
  readonly deadlineAt: string | null;
}

export interface MatchState {
  readonly matchNumber: number;
  readonly status: MatchStatus;
  readonly matchScores: Readonly<Record<number, number>>;
  readonly winnerSeatIndex: number | null;
  readonly loserSeatIndices: readonly number[];
  readonly round: RoundState;
  /** Summary of the most recently ended round (kept for match results). */
  readonly lastRoundEnd?: RoundEndSummary | null;
  /** Non-null while the match waits for round-end confirmations. */
  readonly roundContinue?: RoundContinueState | null;
}

export type TableSessionStatus =
  | "waiting"
  | "playing"
  | "match_finished"
  | "closed";

export interface TableSessionState {
  readonly tableId: string;
  readonly hostUserId: string;
  readonly status: TableSessionStatus;
  /** 2 to 4 seats in clockwise order: humans plus optional server bots. */
  readonly seats: readonly PlayerSeat[];
  /** Cumulative match losses per seat across the endless table session. */
  readonly tableLosses: Readonly<Record<number, number>>;
  readonly match: MatchState | null;
}

export interface SanitizedSeatSummary {
  readonly seatIndex: number;
  readonly userId: string;
  readonly displayName: string;
  readonly cardCount: number;
  readonly isBot: boolean;
}

/** Anti-cheat view for a specific seat: own hand + opponents' cardCount only. */
export interface SanitizedPlayerView {
  readonly tableId: string;
  readonly hostUserId: string;
  readonly status: TableSessionStatus;
  readonly viewerSeatIndex: number;
  readonly matchNumber: number | null;
  readonly matchStatus: MatchStatus | null;
  readonly roundNumber: number | null;
  readonly hand: readonly Card[];
  readonly players: readonly SanitizedSeatSummary[];
  readonly drawDeckCount: number;
  readonly topDiscardCard: Card | null;
  readonly activeSuit: Suit | null;
  readonly topRank: Rank | null;
  readonly consecutiveSameRankCount: number;
  readonly matchScores: Readonly<Record<number, number>>;
  readonly tableLosses: Readonly<Record<number, number>>;
  readonly activeSeatIndex: number | null;
  readonly hasDrawnThisTurn: boolean;
  readonly uncoveredSixPending: boolean;
  readonly winnerSeatIndex: number | null;
  readonly loserSeatIndices: readonly number[];
  /**
   * Last round summary (with every seat's remaining hand) — exposed only while
   * awaiting round-end confirmations or after the match finished.
   */
  readonly roundEnd: RoundEndSummary | null;
  readonly roundContinue: RoundContinueState | null;
}

export type RuleErrorCode =
  | "INVALID_PLAYER_COUNT"
  | "INVALID_SEAT"
  | "INVALID_SESSION_STATUS"
  | "MATCH_NOT_ACTIVE"
  | "NOT_ACTIVE_PLAYER"
  | "EMPTY_TURN"
  | "CARD_NOT_IN_HAND"
  | "DUPLICATE_CARD_IN_TURN"
  | "ILLEGAL_SEQUENCE"
  | "UNCOVERED_SIX"
  | "DECLARED_SUIT_REQUIRED"
  | "UNEXPECTED_DECLARED_SUIT"
  | "ALREADY_DRAWN"
  | "MUST_DRAW_BEFORE_PASS"
  | "CANNOT_PASS_WITH_UNCOVERED_SIX"
  | "ROUND_AWAITING_CONTINUE"
  | "ROUND_NOT_AWAITING_CONTINUE";

export type RuleResult<T> =
  | { readonly ok: true; readonly value: T }
  | {
    readonly ok: false;
    readonly code: RuleErrorCode;
    readonly message: string;
  };

export type RoundEndReason = "empty_hand" | "bridge" | "deck_exhausted";
export type MatchEndReason = "score_over_limit" | "instant_negative_win";

export type TurnEvent =
  | {
    readonly type: "cards_played";
    readonly seatIndex: number;
    readonly cards: readonly Card[];
    readonly declaredSuit?: Suit;
    readonly activeSuit: Suit;
    readonly consecutiveSameRankCount: number;
  }
  | {
    readonly type: "card_drawn";
    readonly seatIndex: number;
    readonly count: number;
    readonly voluntary: boolean;
  }
  | {
    readonly type: "turn_passed";
    readonly seatIndex: number;
    readonly nextSeatIndex: number;
  }
  | {
    readonly type: "penalty_applied";
    readonly sourceSeatIndex: number;
    readonly targetSeatIndex: number;
    readonly drawCount: number;
    readonly skipCount: number;
  }
  | {
    readonly type: "deck_reshuffled";
    readonly newDrawDeckCount: number;
  }
  | {
    readonly type: "round_ended";
    readonly roundNumber: number;
    readonly reason: RoundEndReason;
    readonly finisherSeatIndex: number | null;
    readonly trailingJackCount: number;
    readonly handPenalties: Readonly<Record<number, number>>;
    readonly roundScoreDeltas: Readonly<Record<number, number>>;
    readonly updatedMatchScores: Readonly<Record<number, number>>;
    readonly resetToZeroSeatIndices: readonly number[];
    readonly finalHands: Readonly<Record<number, readonly Card[]>>;
    readonly finisherLastMove: readonly Card[] | null;
  }
  | {
    readonly type: "round_continue_updated";
    readonly roundNumber: number;
    readonly confirmedSeatIndices: readonly number[];
    readonly pendingSeatIndices: readonly number[];
    readonly autoConfirmedSeatIndices: readonly number[];
  }
  | {
    readonly type: "round_started";
    readonly roundNumber: number;
    readonly startingSeatIndex: number;
  }
  | {
    readonly type: "match_ended";
    readonly matchNumber: number;
    readonly reason: MatchEndReason;
    readonly winnerSeatIndex: number | null;
    readonly loserSeatIndices: readonly number[];
    readonly finalMatchScores: Readonly<Record<number, number>>;
    readonly updatedTableLosses: Readonly<Record<number, number>>;
  };

export interface TurnResolution {
  readonly session: TableSessionState;
  readonly events: readonly TurnEvent[];
}

export function okResult<T>(value: T): RuleResult<T> {
  return { ok: true, value };
}

export function errResult<T>(
  code: RuleErrorCode,
  message: string,
): RuleResult<T> {
  return { ok: false, code, message };
}

export function cardsEqual(a: Card, b: Card): boolean {
  return a.suit === b.suit && a.rank === b.rank;
}

export function cardKey(card: Card): string {
  return `${card.rank}:${card.suit}`;
}
