import {
  errResult,
  okResult,
  type RuleResult,
  type SanitizedPlayerView,
  type TableSessionState,
} from "./types.ts";

/** Builds an anti-cheat view exposing only `viewerSeatIndex`'s hand & counts. */
export function sanitizeViewForPlayer(
  session: TableSessionState,
  viewerSeatIndex: number,
): RuleResult<SanitizedPlayerView> {
  if (!session.seats.some((seat) => seat.seatIndex === viewerSeatIndex)) {
    return errResult(
      "INVALID_SEAT",
      `Viewer seat ${viewerSeatIndex} is not seated at this table.`,
    );
  }

  const match = session.match;
  const round = match?.round ?? null;
  const roundContinue = match?.roundContinue ?? null;
  // Remaining hands of every seat are public only once the round has ended.
  const revealRoundEnd = match !== null &&
    (roundContinue !== null || match.status === "finished");
  const topDiscardCard = round !== null && round.discardPile.length > 0
    ? (round.discardPile[round.discardPile.length - 1] ?? null)
    : null;

  return okResult({
    tableId: session.tableId,
    hostUserId: session.hostUserId,
    status: session.status,
    viewerSeatIndex,
    matchNumber: match?.matchNumber ?? null,
    matchStatus: match?.status ?? null,
    roundNumber: round?.roundNumber ?? null,
    hand: round !== null ? [...(round.hands[viewerSeatIndex] ?? [])] : [],
    players: session.seats.map((seat) => ({
      seatIndex: seat.seatIndex,
      userId: seat.userId,
      displayName: seat.displayName,
      cardCount: round !== null
        ? (round.hands[seat.seatIndex]?.length ?? 0)
        : 0,
      isBot: seat.isBot === true,
    })),
    drawDeckCount: round?.drawDeck.length ?? 0,
    topDiscardCard,
    activeSuit: round?.activeSuit ?? null,
    topRank: round?.topRank ?? null,
    consecutiveSameRankCount: round?.consecutiveSameRankCount ?? 0,
    matchScores: match !== null ? { ...match.matchScores } : {},
    tableLosses: { ...session.tableLosses },
    activeSeatIndex: roundContinue !== null
      ? null
      : (round?.activeSeatIndex ?? null),
    hasDrawnThisTurn: round?.hasDrawnThisTurn ?? false,
    uncoveredSixPending: round?.uncoveredSixPending ?? false,
    winnerSeatIndex: match?.winnerSeatIndex ?? null,
    loserSeatIndices: match !== null ? [...match.loserSeatIndices] : [],
    roundEnd: revealRoundEnd ? (match?.lastRoundEnd ?? null) : null,
    roundContinue: roundContinue !== null
      ? {
        ...roundContinue,
        confirmedSeatIndices: [...roundContinue.confirmedSeatIndices],
      }
      : null,
  });
}
