import 'package:equatable/equatable.dart';
import 'package:street_bridge/features/game/domain/rules/rules_types.dart';

/// Public per-seat metadata without hidden hand cards.
final class SanitizedSeatSummary extends Equatable {
  const SanitizedSeatSummary({
    required this.seatIndex,
    required this.userId,
    required this.displayName,
    required this.cardCount,
    this.isBot = false,
  });

  final int seatIndex;
  final String userId;
  final String displayName;
  final int cardCount;

  /// Server-driven bot seat: always connected, never in Realtime Presence.
  final bool isBot;

  @override
  List<Object?> get props => [seatIndex, userId, displayName, cardCount, isBot];
}

/// Anti-cheat view for a specific seat: own hand + opponents' card counts only.
final class SanitizedPlayerView extends Equatable {
  const SanitizedPlayerView({
    required this.tableId,
    required this.hostUserId,
    required this.status,
    required this.viewerSeatIndex,
    required this.matchNumber,
    required this.matchStatus,
    required this.roundNumber,
    required this.hand,
    required this.players,
    required this.drawDeckCount,
    required this.topDiscardCard,
    required this.activeSuit,
    required this.topRank,
    required this.consecutiveSameRankCount,
    required this.matchScores,
    required this.tableLosses,
    required this.activeSeatIndex,
    required this.hasDrawnThisTurn,
    required this.uncoveredSixPending,
    required this.winnerSeatIndex,
    required this.loserSeatIndices,
    this.roundEnd,
    this.roundContinue,
  });

  final String tableId;
  final String hostUserId;
  final TableSessionStatus status;
  final int viewerSeatIndex;
  final int? matchNumber;
  final MatchStatus? matchStatus;
  final int? roundNumber;
  final List<PlayingCard> hand;
  final List<SanitizedSeatSummary> players;
  final int drawDeckCount;
  final PlayingCard? topDiscardCard;
  final CardSuit? activeSuit;
  final CardRank? topRank;
  final int consecutiveSameRankCount;
  final Map<int, int> matchScores;
  final Map<int, int> tableLosses;
  final int? activeSeatIndex;
  final bool hasDrawnThisTurn;
  final bool uncoveredSixPending;
  final int? winnerSeatIndex;
  final List<int> loserSeatIndices;

  /// Last round summary with every seat's remaining hand — exposed only while
  /// awaiting round-end confirmations or after the match finished.
  final RoundEndedEvent? roundEnd;

  /// Non-null while the match waits for every seat to press Continue.
  final RoundContinueState? roundContinue;

  /// True while the round results gate is open (no seat holds the turn).
  bool get isAwaitingRoundContinue => roundContinue != null;

  @override
  List<Object?> get props => [
    tableId,
    hostUserId,
    status,
    viewerSeatIndex,
    matchNumber,
    matchStatus,
    roundNumber,
    hand,
    players,
    drawDeckCount,
    topDiscardCard,
    activeSuit,
    topRank,
    consecutiveSameRankCount,
    matchScores,
    tableLosses,
    activeSeatIndex,
    hasDrawnThisTurn,
    uncoveredSixPending,
    winnerSeatIndex,
    loserSeatIndices,
    roundEnd,
    roundContinue,
  ];
}

/// Builds an anti-cheat view exposing only [viewerSeatIndex]'s hand & counts.
RuleResult<SanitizedPlayerView> sanitizeViewForPlayer(
  TableSessionState session,
  int viewerSeatIndex,
) {
  if (!session.seats.any((seat) => seat.seatIndex == viewerSeatIndex)) {
    return RuleErr(
      RuleErrorCode.invalidSeat,
      'Viewer seat $viewerSeatIndex is not seated at this table.',
    );
  }

  final match = session.match;
  final round = match?.round;
  final roundContinue = match?.roundContinue;
  // Remaining hands of every seat are public only once the round has ended.
  final revealRoundEnd =
      match != null &&
      (roundContinue != null || match.status == MatchStatus.finished);
  final topDiscardCard = round != null && round.discardPile.isNotEmpty
      ? round.discardPile.last
      : null;

  return RuleOk(
    SanitizedPlayerView(
      tableId: session.tableId,
      hostUserId: session.hostUserId,
      status: session.status,
      viewerSeatIndex: viewerSeatIndex,
      matchNumber: match?.matchNumber,
      matchStatus: match?.status,
      roundNumber: round?.roundNumber,
      hand: round != null
          ? List<PlayingCard>.unmodifiable(
              round.hands[viewerSeatIndex] ?? const <PlayingCard>[],
            )
          : const <PlayingCard>[],
      players: List<SanitizedSeatSummary>.unmodifiable([
        for (final seat in session.seats)
          SanitizedSeatSummary(
            seatIndex: seat.seatIndex,
            userId: seat.userId,
            displayName: seat.displayName,
            cardCount: round != null
                ? (round.hands[seat.seatIndex]?.length ?? 0)
                : 0,
            isBot: seat.isBot,
          ),
      ]),
      drawDeckCount: round?.drawDeck.length ?? 0,
      topDiscardCard: topDiscardCard,
      activeSuit: round?.activeSuit,
      topRank: round?.topRank,
      consecutiveSameRankCount: round?.consecutiveSameRankCount ?? 0,
      matchScores: match != null
          ? Map<int, int>.unmodifiable(match.matchScores)
          : const <int, int>{},
      tableLosses: Map<int, int>.unmodifiable(session.tableLosses),
      activeSeatIndex: roundContinue != null ? null : round?.activeSeatIndex,
      hasDrawnThisTurn: round?.hasDrawnThisTurn ?? false,
      uncoveredSixPending: round?.uncoveredSixPending ?? false,
      winnerSeatIndex: match?.winnerSeatIndex,
      loserSeatIndices: match != null
          ? List<int>.unmodifiable(match.loserSeatIndices)
          : const <int>[],
      roundEnd: revealRoundEnd ? match.lastRoundEnd : null,
      roundContinue: roundContinue,
    ),
  );
}
