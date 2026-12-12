import {
  dealRound,
  dealRoundWithRng,
  MAX_PLAYERS,
  MIN_PLAYERS,
} from "./deck.ts";
import { applyRoundScoring, applyTableLosses } from "./scoring.ts";
import {
  errResult,
  type MatchState,
  okResult,
  type PlayerSeat,
  type Prng,
  type RoundEndReason,
  type RoundState,
  type RuleResult,
  type TableSessionState,
  type TurnEvent,
  type TurnResolution,
} from "./types.ts";

function buildZeroScores(
  seats: readonly PlayerSeat[],
): Readonly<Record<number, number>> {
  const scores: Record<number, number> = {};
  for (const seat of seats) {
    scores[seat.seatIndex] = 0;
  }
  return scores;
}

/** Advances `steps` seats clockwise from `fromSeatIndex`. */
export function advanceSeatClockwise(
  seats: readonly PlayerSeat[],
  fromSeatIndex: number,
  steps: number,
): number {
  const pos = seats.findIndex((seat) => seat.seatIndex === fromSeatIndex);
  const nextPos = (pos + steps) % seats.length;
  return seats[nextPos]?.seatIndex ?? fromSeatIndex;
}

/** Ensures the table is actively playing and `actorSeatIndex` holds the turn. */
export function assertActiveTurn(
  session: TableSessionState,
  actorSeatIndex: number,
): RuleResult<{ readonly match: MatchState; readonly round: RoundState }> {
  if (session.status !== "playing") {
    return errResult(
      "INVALID_SESSION_STATUS",
      `Session status "${session.status}" does not accept gameplay actions.`,
    );
  }
  if (session.match === null || session.match.status !== "in_progress") {
    return errResult("MATCH_NOT_ACTIVE", "No active match is in progress.");
  }
  if (!session.seats.some((seat) => seat.seatIndex === actorSeatIndex)) {
    return errResult(
      "INVALID_SEAT",
      `Seat ${actorSeatIndex} is not seated at this table.`,
    );
  }
  if (session.match.round.activeSeatIndex !== actorSeatIndex) {
    return errResult(
      "NOT_ACTIVE_PLAYER",
      `It is seat ${session.match.round.activeSeatIndex}'s turn, not seat ${actorSeatIndex}.`,
    );
  }
  return okResult({ match: session.match, round: session.match.round });
}

/** Tallies round end scores and either finishes the match or deals next round. */
export function finalizeRound(params: {
  readonly session: TableSessionState;
  readonly match: MatchState;
  readonly endedRound: RoundState;
  readonly reason: RoundEndReason;
  readonly finisherSeatIndex: number | null;
  readonly trailingJackCount: number;
  readonly nextRoundLeadSeat: number;
  readonly events: TurnEvent[];
  readonly rng: Prng;
}): RuleResult<TurnResolution> {
  const {
    session,
    match,
    endedRound,
    reason,
    finisherSeatIndex,
    trailingJackCount,
    nextRoundLeadSeat,
    events,
    rng,
  } = params;

  const scoring = applyRoundScoring({
    matchScores: match.matchScores,
    hands: endedRound.hands,
    finishedBySeatIndex: finisherSeatIndex,
    trailingJackCount,
  });

  events.push({
    type: "round_ended",
    roundNumber: endedRound.roundNumber,
    reason,
    finisherSeatIndex,
    trailingJackCount,
    handPenalties: scoring.handPenalties,
    roundScoreDeltas: scoring.roundScoreDeltas,
    updatedMatchScores: scoring.updatedMatchScores,
    resetToZeroSeatIndices: scoring.resetToZeroSeatIndices,
  });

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
        },
      },
      events,
    });
  }

  // Match continues: previous round winner (or triggering actor) leads next.
  const nextRoundRes = dealRoundWithRng({
    seats: session.seats,
    roundNumber: endedRound.roundNumber + 1,
    startingSeatIndex: nextRoundLeadSeat,
    rng,
  });
  if (!nextRoundRes.ok) {
    return nextRoundRes;
  }

  return okResult({
    session: {
      ...session,
      match: {
        ...match,
        matchScores: scoring.updatedMatchScores,
        round: nextRoundRes.value,
      },
    },
    events,
  });
}

/** Creates an initial waiting table session for 2 to 4 human players. */
export function createTableSession(params: {
  readonly tableId: string;
  readonly hostUserId: string;
  readonly seats: readonly PlayerSeat[];
}): RuleResult<TableSessionState> {
  const { tableId, hostUserId, seats } = params;
  if (seats.length < MIN_PLAYERS || seats.length > MAX_PLAYERS) {
    return errResult(
      "INVALID_PLAYER_COUNT",
      `Street Bridge requires ${MIN_PLAYERS} to ${MAX_PLAYERS} players.`,
    );
  }
  const uniqueSeats = new Set(seats.map((seat) => seat.seatIndex));
  if (uniqueSeats.size !== seats.length) {
    return errResult("INVALID_SEAT", "Duplicate seatIndex values in table.");
  }

  return okResult({
    tableId,
    hostUserId,
    status: "waiting",
    seats: [...seats],
    tableLosses: buildZeroScores(seats),
    match: null,
  });
}

/** Starts Match 1 from a `waiting` table session using a deterministic seed. */
export function startFirstMatch(
  session: TableSessionState,
  seed: number,
  startingSeatIndex?: number,
): RuleResult<TableSessionState> {
  if (session.status !== "waiting") {
    return errResult(
      "INVALID_SESSION_STATUS",
      `Cannot start initial match from status "${session.status}".`,
    );
  }
  const leadSeat = startingSeatIndex ?? session.seats[0]?.seatIndex;
  if (leadSeat === undefined) {
    return errResult("INVALID_PLAYER_COUNT", "Table has no seated players.");
  }
  const dealt = dealRound({
    seats: session.seats,
    roundNumber: 1,
    startingSeatIndex: leadSeat,
    seed,
  });
  if (!dealt.ok) {
    return dealt;
  }

  return okResult({
    ...session,
    status: "playing",
    match: {
      matchNumber: 1,
      status: "in_progress",
      matchScores: buildZeroScores(session.seats),
      winnerSeatIndex: null,
      loserSeatIndices: [],
      round: dealt.value,
    },
  });
}

/**
 * Host "Play Again" transition from `match_finished`:
 * resets `matchScores` to 0, preserves `tableLosses`, increments `matchNumber`.
 */
export function startNextMatch(
  session: TableSessionState,
  seed: number,
  startingSeatIndex?: number,
): RuleResult<TableSessionState> {
  if (session.status !== "match_finished" || session.match === null) {
    return errResult(
      "INVALID_SESSION_STATUS",
      "Next match can only start after the current match finishes.",
    );
  }
  const leadSeat = startingSeatIndex ??
    session.match.winnerSeatIndex ??
    session.seats[0]?.seatIndex;
  if (leadSeat === undefined) {
    return errResult("INVALID_PLAYER_COUNT", "Table has no seated players.");
  }
  const dealt = dealRound({
    seats: session.seats,
    roundNumber: 1,
    startingSeatIndex: leadSeat,
    seed,
  });
  if (!dealt.ok) {
    return dealt;
  }

  return okResult({
    ...session,
    status: "playing",
    match: {
      matchNumber: session.match.matchNumber + 1,
      status: "in_progress",
      matchScores: buildZeroScores(session.seats),
      winnerSeatIndex: null,
      loserSeatIndices: [],
      round: dealt.value,
    },
  });
}
