import {
  sanitizeViewForPlayer,
  type TableSessionState,
} from "../game_rules/index.ts";
import {
  type MatchPauseState,
  type MultiplayerMatchStatus,
  type MultiplayerPlayerView,
  PAUSE_AUTO_TIMEOUT_SECONDS,
  type PersistedMatchPublicState,
  SHORT_NETWORK_GRACE_SECONDS,
} from "./types.ts";

/** Returns a cryptographically random non-zero uint32 seed for deck shuffling. */
export function generateCryptoSeed(): number {
  const buf = new Uint32Array(1);
  crypto.getRandomValues(buf);
  return (buf[0] ?? 1) || 1;
}

/** Formats the private unguessable Realtime hand topic for a viewer. */
export function buildHandChannelTopic(matchId: string, secret: string): string {
  return `hand:${matchId}:${secret}`;
}

/** Projects a `TableSessionState` into the safe `matches.public_state` JSONB snapshot. */
export function buildPersistedPublicState(
  session: TableSessionState,
): PersistedMatchPublicState {
  if (!session.match) {
    throw new Error("Cannot build public match state without an active match.");
  }
  const match = session.match;
  const round = match.round;
  const topDiscardCard = round.discardPile.length > 0
    ? (round.discardPile[round.discardPile.length - 1] ?? null)
    : null;

  return {
    tableId: session.tableId,
    hostUserId: session.hostUserId,
    matchNumber: match.matchNumber,
    roundNumber: round.roundNumber,
    drawDeckCount: round.drawDeck.length,
    topDiscardCard,
    activeSuit: round.activeSuit,
    topRank: round.topRank,
    consecutiveSameRankCount: round.consecutiveSameRankCount,
    activeSeatIndex: round.activeSeatIndex,
    hasDrawnThisTurn: round.hasDrawnThisTurn,
    uncoveredSixPending: round.uncoveredSixPending,
    matchScores: { ...match.matchScores },
    tableLosses: { ...session.tableLosses },
    winnerSeatIndex: match.winnerSeatIndex,
    loserSeatIndices: [...match.loserSeatIndices],
    players: session.seats.map((seat) => ({
      seatIndex: seat.seatIndex,
      userId: seat.userId,
      displayName: seat.displayName,
      cardCount: round.hands[seat.seatIndex]?.length ?? 0,
      isBot: seat.isBot === true,
    })),
  };
}

/** Builds a `MatchPauseState` from database pause columns and display name map. */
export function buildMatchPauseState(params: {
  readonly disconnectedUserIds: readonly string[];
  readonly pausedAt: string | null;
  readonly pauseExpiresAt: string | null;
  readonly displayNameByUserId: Readonly<Record<string, string>>;
}): MatchPauseState | null {
  if (!params.pausedAt || !params.pauseExpiresAt) {
    return null;
  }
  return {
    disconnectedUserIds: [...params.disconnectedUserIds],
    disconnectedDisplayNames: params.disconnectedUserIds.map(
      (uid) => params.displayNameByUserId[uid] ?? uid,
    ),
    pausedAt: params.pausedAt,
    pauseExpiresAt: params.pauseExpiresAt,
    graceWindowSeconds: SHORT_NETWORK_GRACE_SECONDS,
    timeoutSeconds: PAUSE_AUTO_TIMEOUT_SECONDS,
  };
}

/** Builds a scoped `MultiplayerPlayerView` for a single authenticated viewer. */
export function buildMultiplayerPlayerView(params: {
  readonly matchId: string;
  readonly stateVersion: number;
  readonly matchStatus: MultiplayerMatchStatus;
  readonly pauseState: MatchPauseState | null;
  readonly session: TableSessionState;
  readonly viewerSeatIndex: number;
  readonly handSecret: string;
}): MultiplayerPlayerView {
  const viewRes = sanitizeViewForPlayer(params.session, params.viewerSeatIndex);
  if (!viewRes.ok) {
    throw new Error(viewRes.message);
  }
  return {
    matchId: params.matchId,
    tableId: params.session.tableId,
    stateVersion: params.stateVersion,
    matchStatus: params.matchStatus,
    pauseState: params.pauseState,
    handChannelTopic: buildHandChannelTopic(params.matchId, params.handSecret),
    view: viewRes.value,
  };
}
