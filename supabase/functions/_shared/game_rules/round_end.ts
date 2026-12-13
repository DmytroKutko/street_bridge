import { dealRoundWithRng } from "./deck.ts";
import { applyRoundScoring, applyTableLosses } from "./scoring.ts";
import {
  type Card,
  errResult,
  type MatchState,
  okResult,
  type Prng,
  type RoundContinueState,
  type RoundEndReason,
  type RoundEndSummary,
  type RoundState,
  type RuleResult,
  type TableSessionState,
  type TurnEvent,
  type TurnResolution,
} from "./types.ts";

/**
 * Tallies round end scores and either finishes the match or parks it in the
 * round-continue gate (the next round is dealt by [confirmRoundContinue]).
 */
export function finalizeRound(params: {
  readonly session: TableSessionState;
  readonly match: MatchState;
  readonly endedRound: RoundState;
  readonly reason: RoundEndReason;
  readonly finisherSeatIndex: number | null;
  readonly trailingJackCount: number;
  readonly finisherLastMove: readonly Card[] | null;
  readonly nextRoundLeadSeat: number;
  readonly events: TurnEvent[];
}): RuleResult<TurnResolution> {
  const {
    session,
    match,
    endedRound,
    reason,
    finisherSeatIndex,
    trailingJackCount,
    finisherLastMove,
    nextRoundLeadSeat,
    events,
  } = params;

  const scoring = applyRoundScoring({
    matchScores: match.matchScores,
    hands: endedRound.hands,
    finishedBySeatIndex: finisherSeatIndex,
    trailingJackCount,
  });

  const finalHands: Record<number, readonly Card[]> = {};
  for (const seat of session.seats) {
    finalHands[seat.seatIndex] = [...(endedRound.hands[seat.seatIndex] ?? [])];
  }
  const summary: RoundEndSummary = {
    roundNumber: endedRound.roundNumber,
    reason,
    finisherSeatIndex,
    trailingJackCount,
    handPenalties: scoring.handPenalties,
    roundScoreDeltas: scoring.roundScoreDeltas,
    updatedMatchScores: scoring.updatedMatchScores,
    resetToZeroSeatIndices: scoring.resetToZeroSeatIndices,
    finalHands,
    // Only an emptied hand shows the winning move; «Bridge!» and deck
    // exhaustion reveal remaining hands only.
    finisherLastMove: reason === "empty_hand" && finisherLastMove !== null
      ? [...finisherLastMove]
      : null,
  };

  events.push({ type: "round_ended", ...summary });

  if (scoring.matchEnded && scoring.matchEndReason !== null) {
    const updatedTableLosses = applyTableLosses(
      session.tableLosses,
      scoring.loserSeatIndices,
    );
    events.push({
      type: "match_ended",
      matchNumber: match.matchNumber,
      reason: scoring.matchEndReason,
      winnerSeatIndex: scoring.winnerSeatIndex,
      loserSeatIndices: scoring.loserSeatIndices,
      finalMatchScores: scoring.updatedMatchScores,
      updatedTableLosses,
    });
    return okResult({
      session: {
        ...session,
        status: "match_finished",
        tableLosses: updatedTableLosses,
        match: {
          ...match,
          status: "finished",
          matchScores: scoring.updatedMatchScores,
          winnerSeatIndex: scoring.winnerSeatIndex,
          loserSeatIndices: scoring.loserSeatIndices,
          round: endedRound,
          lastRoundEnd: summary,
          roundContinue: null,
        },
      },
      events,
    });
  }

  // Match continues: previous round winner (or triggering actor) leads next,
  // once every seat confirmed the results.
  const roundContinue: RoundContinueState = {
    nextRoundLeadSeat,
    confirmedSeatIndices: [],
    deadlineAt: null,
  };
  return okResult({
    session: {
      ...session,
      match: {
        ...match,
        matchScores: scoring.updatedMatchScores,
        round: endedRound,
        lastRoundEnd: summary,
        roundContinue,
      },
    },
    events,
  });
}

/** Stamps the backend AFK deadline onto a pending round-continue gate. */
export function withRoundContinueDeadline(
  session: TableSessionState,
  deadlineAt: string,
): TableSessionState {
  const match = session.match;
  if (!match?.roundContinue) return session;
  return {
    ...session,
    match: { ...match, roundContinue: { ...match.roundContinue, deadlineAt } },
  };
}

/**
 * Pre-confirms every bot seat on a freshly opened round-continue gate so the
 * next round deals as soon as the humans confirm (bots never wait on results).
 */
export function withBotRoundContinueConfirmations(
  session: TableSessionState,
): TableSessionState {
  const match = session.match;
  if (!match?.roundContinue) return session;
  const confirmed = new Set(match.roundContinue.confirmedSeatIndices);
  for (const seat of session.seats) {
    if (seat.isBot === true) confirmed.add(seat.seatIndex);
  }
  const ordered = session.seats
    .map((seat) => seat.seatIndex)
    .filter((index) => confirmed.has(index));
  return {
    ...session,
    match: {
      ...match,
      roundContinue: { ...match.roundContinue, confirmedSeatIndices: ordered },
    },
  };
}

/**
 * Records `seatIndex`'s round-end confirmation (Continue). With
 * `autoConfirmAll` (AFK deadline passed) every silent seat is confirmed too.
 * Deals the next round once every seated player confirmed. Returns no events
 * when the seat had already confirmed (idempotent no-op).
 */
export function confirmRoundContinue(
  session: TableSessionState,
  seatIndex: number,
  rng: Prng,
  options: { readonly autoConfirmAll?: boolean } = {},
): RuleResult<TurnResolution> {
  if (session.status !== "playing") {
    return errResult(
      "INVALID_SESSION_STATUS",
      `Session status "${session.status}" does not accept round confirmations.`,
    );
  }
  const match = session.match;
  if (match === null || match.status !== "in_progress") {
    return errResult("MATCH_NOT_ACTIVE", "No active match is in progress.");
  }
  if (!session.seats.some((seat) => seat.seatIndex === seatIndex)) {
    return errResult(
      "INVALID_SEAT",
      `Seat ${seatIndex} is not seated at this table.`,
    );
  }
  const gate = match.roundContinue;
  if (!gate) {
    return errResult(
      "ROUND_NOT_AWAITING_CONTINUE",
      "The current round is not waiting for confirmations.",
    );
  }

  const confirmed = new Set(gate.confirmedSeatIndices);
  const autoConfirmed: number[] = [];
  const wasConfirmed = confirmed.has(seatIndex);
  confirmed.add(seatIndex);
  if (options.autoConfirmAll === true) {
    for (const seat of session.seats) {
      if (!confirmed.has(seat.seatIndex)) {
        confirmed.add(seat.seatIndex);
        autoConfirmed.push(seat.seatIndex);
      }
    }
  }
  if (wasConfirmed && autoConfirmed.length === 0) {
    return okResult({ session, events: [] });
  }

  const orderedConfirmed = session.seats
    .map((seat) => seat.seatIndex)
    .filter((index) => confirmed.has(index));
  const pending = session.seats
    .map((seat) => seat.seatIndex)
    .filter((index) => !confirmed.has(index));
  const events: TurnEvent[] = [{
    type: "round_continue_updated",
    roundNumber: match.round.roundNumber,
    confirmedSeatIndices: orderedConfirmed,
    pendingSeatIndices: pending,
    autoConfirmedSeatIndices: autoConfirmed,
  }];

  if (pending.length > 0) {
    return okResult({
      session: {
        ...session,
        match: {
          ...match,
          roundContinue: { ...gate, confirmedSeatIndices: orderedConfirmed },
        },
      },
      events,
    });
  }

  const nextRoundRes = dealRoundWithRng({
    seats: session.seats,
    roundNumber: match.round.roundNumber + 1,
    startingSeatIndex: gate.nextRoundLeadSeat,
    rng,
  });
  if (!nextRoundRes.ok) return nextRoundRes;
  events.push({
    type: "round_started",
    roundNumber: nextRoundRes.value.roundNumber,
    startingSeatIndex: nextRoundRes.value.activeSeatIndex,
  });
  return okResult({
    session: {
      ...session,
      match: { ...match, round: nextRoundRes.value, roundContinue: null },
    },
    events,
  });
}
