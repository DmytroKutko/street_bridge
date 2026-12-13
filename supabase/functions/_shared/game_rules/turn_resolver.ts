import { drawCardsWithReshuffle } from "./deck.ts";
import { validateTurnSequence } from "./sequence_validator.ts";
import { finalizeRound } from "./round_end.ts";
import { advanceSeatClockwise, assertActiveTurn } from "./session.ts";
import {
  type Card,
  cardKey,
  errResult,
  okResult,
  type PlayTurnCommand,
  type Prng,
  type RoundState,
  type RuleResult,
  type TableSessionState,
  type TurnEvent,
  type TurnResolution,
} from "./types.ts";

export {
  confirmRoundContinue,
  withBotRoundContinueConfirmations,
  withRoundContinueDeadline,
} from "./round_end.ts";
export {
  createTableSession,
  startFirstMatch,
  startNextMatch,
} from "./session.ts";
export { sanitizeViewForPlayer } from "./view.ts";

/**
 * Authoritatively validates and applies an atomic `PlayTurnCommand`:
 * 1. Updates discard pile & cross-turn `consecutiveSameRankCount`.
 * 2. Immediately ends the round on 4-of-a-kind "Bridge!".
 * 3. Applies `7` (`+2*k`) & `8` (`+1*k`) draws strictly to immediate left seat.
 * 4. Resolves empty-hand / deck-exhausted round end or advances clockwise
 *    without ever self-skipping on overflow skips.
 */
export function applyTurn(
  session: TableSessionState,
  actorSeatIndex: number,
  command: PlayTurnCommand,
  rng: Prng,
): RuleResult<TurnResolution> {
  const active = assertActiveTurn(session, actorSeatIndex);
  if (!active.ok) return active;
  const { match, round } = active.value;
  const actorHand = round.hands[actorSeatIndex] ?? [];

  const validated = validateTurnSequence(
    round,
    session.seats.length,
    actorHand,
    command.cards,
    command.declaredSuit,
  );
  if (!validated.ok) return validated;

  const { progress, lastCard, nextActiveSuit, trailingJackCount } =
    validated.value;
  const playedKeys = new Set(command.cards.map(cardKey));
  const remainingActorHand = actorHand.filter(
    (card) => !playedKeys.has(cardKey(card)),
  );

  let drawDeck = round.drawDeck;
  let discardPile: readonly Card[] = [...round.discardPile, ...command.cards];
  const hands: Record<number, readonly Card[]> = {
    ...round.hands,
    [actorSeatIndex]: remainingActorHand,
  };
  const events: TurnEvent[] = [
    {
      type: "cards_played",
      seatIndex: actorSeatIndex,
      cards: [...command.cards],
      ...(command.declaredSuit !== undefined
        ? { declaredSuit: command.declaredSuit }
        : {}),
      activeSuit: nextActiveSuit,
      consecutiveSameRankCount: progress.consecutiveCount,
    },
  ];

  const buildRound = (activeSeatIndex: number): RoundState => ({
    ...round,
    drawDeck,
    discardPile,
    activeSuit: nextActiveSuit,
    topRank: lastCard.rank,
    consecutiveSameRankCount: progress.consecutiveCount,
    hands,
    activeSeatIndex,
    hasDrawnThisTurn: false,
    uncoveredSixPending: false,
    lastActorSeatIndex: actorSeatIndex,
  });

  // Automatic immediate "Bridge!" round end when 4 consecutive same-rank land.
  if (progress.bridgeTriggered) {
    const actorEmptied = remainingActorHand.length === 0;
    return finalizeRound({
      session,
      match,
      endedRound: buildRound(round.activeSeatIndex),
      reason: "bridge",
      finisherSeatIndex: actorEmptied ? actorSeatIndex : null,
      trailingJackCount: actorEmptied ? trailingJackCount : 0,
      finisherLastMove: null,
      nextRoundLeadSeat: actorSeatIndex,
      events,
    });
  }

  // Apply draw penalties strictly to the immediate clockwise neighbor.
  const leftNeighbor = advanceSeatClockwise(session.seats, actorSeatIndex, 1);
  let drawExhausted = false;
  let actualDrawCount = 0;

  if (progress.drawPenaltyCount > 0) {
    const drawnRes = drawCardsWithReshuffle(
      drawDeck,
      discardPile,
      progress.drawPenaltyCount,
      rng,
    );
    drawDeck = drawnRes.drawDeck;
    discardPile = drawnRes.discardPile;
    drawExhausted = drawnRes.exhausted;
    actualDrawCount = drawnRes.drawn.length;

    for (const deckSize of drawnRes.reshuffledDeckSizes) {
      events.push({ type: "deck_reshuffled", newDrawDeckCount: deckSize });
    }
    if (drawnRes.drawn.length > 0) {
      hands[leftNeighbor] = [
        ...(hands[leftNeighbor] ?? []),
        ...drawnRes.drawn,
      ];
    }
  }
  if (progress.drawPenaltyCount > 0 || progress.segmentSkips > 0) {
    events.push({
      type: "penalty_applied",
      sourceSeatIndex: actorSeatIndex,
      targetSeatIndex: leftNeighbor,
      drawCount: actualDrawCount,
      skipCount: progress.segmentSkips,
    });
  }

  if (remainingActorHand.length === 0 || drawExhausted) {
    const isEmptyHand = remainingActorHand.length === 0;
    return finalizeRound({
      session,
      match,
      endedRound: buildRound(round.activeSeatIndex),
      reason: isEmptyHand ? "empty_hand" : "deck_exhausted",
      finisherSeatIndex: isEmptyHand ? actorSeatIndex : null,
      trailingJackCount: isEmptyHand ? trailingJackCount : 0,
      finisherLastMove: isEmptyHand ? command.cards : null,
      nextRoundLeadSeat: actorSeatIndex,
      events,
    });
  }

  const opponentsCount = session.seats.length - 1;
  // Overflow skips (segmentSkips >= opponentsCount) loop back without self-skip.
  const nextActiveSeat = progress.segmentSkips >= opponentsCount
    ? actorSeatIndex
    : advanceSeatClockwise(
      session.seats,
      actorSeatIndex,
      1 + progress.segmentSkips,
    );

  return okResult({
    session: {
      ...session,
      match: { ...match, round: buildRound(nextActiveSeat) },
    },
    events,
  });
}

/**
 * Draws 1 card for the active player (max 1 voluntary draw per normal turn).
 * Triggers reshuffle or immediate `deck_exhausted` round end if deck runs dry.
 */
export function applyDrawCard(
  session: TableSessionState,
  actorSeatIndex: number,
  rng: Prng,
): RuleResult<TurnResolution> {
  const active = assertActiveTurn(session, actorSeatIndex);
  if (!active.ok) return active;
  const { match, round } = active.value;
  if (!round.uncoveredSixPending && round.hasDrawnThisTurn) {
    return errResult(
      "ALREADY_DRAWN",
      "Only one voluntary draw is allowed per normal turn.",
    );
  }

  const drawnRes = drawCardsWithReshuffle(
    round.drawDeck,
    round.discardPile,
    1,
    rng,
  );
  const events: TurnEvent[] = drawnRes.reshuffledDeckSizes.map((size) => ({
    type: "deck_reshuffled",
    newDrawDeckCount: size,
  }));

  if (drawnRes.exhausted) {
    return finalizeRound({
      session,
      match,
      endedRound: {
        ...round,
        drawDeck: drawnRes.drawDeck,
        discardPile: drawnRes.discardPile,
      },
      reason: "deck_exhausted",
      finisherSeatIndex: null,
      trailingJackCount: 0,
      finisherLastMove: null,
      nextRoundLeadSeat: actorSeatIndex,
      events,
    });
  }

  const nextHands: Record<number, readonly Card[]> = {
    ...round.hands,
    [actorSeatIndex]: [
      ...(round.hands[actorSeatIndex] ?? []),
      ...drawnRes.drawn,
    ],
  };
  events.push({
    type: "card_drawn",
    seatIndex: actorSeatIndex,
    count: drawnRes.drawn.length,
    voluntary: !round.uncoveredSixPending,
  });

  const nextRound: RoundState = {
    ...round,
    drawDeck: drawnRes.drawDeck,
    discardPile: drawnRes.discardPile,
    hands: nextHands,
    hasDrawnThisTurn: true,
  };
  return okResult({
    session: { ...session, match: { ...match, round: nextRound } },
    events,
  });
}

/** Passes the turn clockwise after the player has taken their voluntary draw. */
export function applyPassTurn(
  session: TableSessionState,
  actorSeatIndex: number,
): RuleResult<TurnResolution> {
  const active = assertActiveTurn(session, actorSeatIndex);
  if (!active.ok) return active;
  const { match, round } = active.value;
  if (round.uncoveredSixPending) {
    return errResult(
      "CANNOT_PASS_WITH_UNCOVERED_SIX",
      "Cannot pass turn while an uncovered 6 is pending.",
    );
  }
  if (!round.hasDrawnThisTurn) {
    return errResult(
      "MUST_DRAW_BEFORE_PASS",
      "You must draw 1 card before passing your turn.",
    );
  }

  const nextSeatIndex = advanceSeatClockwise(session.seats, actorSeatIndex, 1);
  const nextRound: RoundState = {
    ...round,
    activeSeatIndex: nextSeatIndex,
    hasDrawnThisTurn: false,
    lastActorSeatIndex: actorSeatIndex,
  };
  return okResult({
    session: { ...session, match: { ...match, round: nextRound } },
    events: [{ type: "turn_passed", seatIndex: actorSeatIndex, nextSeatIndex }],
  });
}
