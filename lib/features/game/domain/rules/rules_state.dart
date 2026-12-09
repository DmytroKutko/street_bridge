import 'package:equatable/equatable.dart';
import 'package:street_bridge/features/game/domain/rules/rules_types.dart';

const Object _sentinel = Object();

enum MatchStatus {
  inProgress('in_progress'),
  finished('finished');

  MatchStatus(this.wireValue);

  final String wireValue;

  static MatchStatus fromWire(String value) {
    for (final status in MatchStatus.values) {
      if (status.wireValue == value) return status;
    }
    throw ArgumentError.value(value, 'value', 'Unknown MatchStatus wire value');
  }
}

enum TableSessionStatus {
  waiting('waiting'),
  playing('playing'),
  matchFinished('match_finished'),
  closed('closed');

  TableSessionStatus(this.wireValue);

  final String wireValue;

  static TableSessionStatus fromWire(String value) {
    for (final status in TableSessionStatus.values) {
      if (status.wireValue == value) return status;
    }
    throw ArgumentError.value(
      value,
      'value',
      'Unknown TableSessionStatus wire value',
    );
  }
}

/// Per-round immutable state.
///
/// Convention: `drawDeck[0]` is the next card to draw; `discardPile.last` is
/// the top visible discard card.
final class RoundState extends Equatable {
  const RoundState({
    required this.roundNumber,
    required this.drawDeck,
    required this.discardPile,
    required this.activeSuit,
    required this.topRank,
    required this.consecutiveSameRankCount,
    required this.hands,
    required this.activeSeatIndex,
    required this.hasDrawnThisTurn,
    required this.uncoveredSixPending,
    required this.lastActorSeatIndex,
  });

  final int roundNumber;
  final List<PlayingCard> drawDeck;
  final List<PlayingCard> discardPile;
  final CardSuit activeSuit;
  final CardRank topRank;

  /// Persisted across turns to detect cross-turn "Bridge!" (4-of-a-kind).
  final int consecutiveSameRankCount;
  final Map<int, List<PlayingCard>> hands;
  final int activeSeatIndex;
  final bool hasDrawnThisTurn;
  final bool uncoveredSixPending;
  final int? lastActorSeatIndex;

  RoundState copyWith({
    int? roundNumber,
    List<PlayingCard>? drawDeck,
    List<PlayingCard>? discardPile,
    CardSuit? activeSuit,
    CardRank? topRank,
    int? consecutiveSameRankCount,
    Map<int, List<PlayingCard>>? hands,
    int? activeSeatIndex,
    bool? hasDrawnThisTurn,
    bool? uncoveredSixPending,
    Object? lastActorSeatIndex = _sentinel,
  }) {
    return RoundState(
      roundNumber: roundNumber ?? this.roundNumber,
      drawDeck: drawDeck ?? this.drawDeck,
      discardPile: discardPile ?? this.discardPile,
      activeSuit: activeSuit ?? this.activeSuit,
      topRank: topRank ?? this.topRank,
      consecutiveSameRankCount:
          consecutiveSameRankCount ?? this.consecutiveSameRankCount,
      hands: hands ?? this.hands,
      activeSeatIndex: activeSeatIndex ?? this.activeSeatIndex,
      hasDrawnThisTurn: hasDrawnThisTurn ?? this.hasDrawnThisTurn,
      uncoveredSixPending: uncoveredSixPending ?? this.uncoveredSixPending,
      lastActorSeatIndex: identical(lastActorSeatIndex, _sentinel)
          ? this.lastActorSeatIndex
          : lastActorSeatIndex as int?,
    );
  }

  @override
  List<Object?> get props => [
    roundNumber,
    drawDeck,
    discardPile,
    activeSuit,
    topRank,
    consecutiveSameRankCount,
    hands,
    activeSeatIndex,
    hasDrawnThisTurn,
    uncoveredSixPending,
    lastActorSeatIndex,
  ];
}

/// Per-match state tracking `±125` cumulative scores across rounds.
final class MatchState extends Equatable {
  const MatchState({
    required this.matchNumber,
    required this.status,
    required this.matchScores,
    required this.winnerSeatIndex,
    required this.loserSeatIndices,
    required this.round,
  });

  final int matchNumber;
  final MatchStatus status;
  final Map<int, int> matchScores;
  final int? winnerSeatIndex;
  final List<int> loserSeatIndices;
  final RoundState round;

  MatchState copyWith({
    int? matchNumber,
    MatchStatus? status,
    Map<int, int>? matchScores,
    Object? winnerSeatIndex = _sentinel,
    List<int>? loserSeatIndices,
    RoundState? round,
  }) {
    return MatchState(
      matchNumber: matchNumber ?? this.matchNumber,
      status: status ?? this.status,
      matchScores: matchScores ?? this.matchScores,
      winnerSeatIndex: identical(winnerSeatIndex, _sentinel)
          ? this.winnerSeatIndex
          : winnerSeatIndex as int?,
      loserSeatIndices: loserSeatIndices ?? this.loserSeatIndices,
      round: round ?? this.round,
    );
  }

  @override
  List<Object?> get props => [
    matchNumber,
    status,
    matchScores,
    winnerSeatIndex,
    loserSeatIndices,
    round,
  ];
}

/// Endless table session state holding persistent `tableLosses` across matches.
final class TableSessionState extends Equatable {
  const TableSessionState({
    required this.tableId,
    required this.hostUserId,
    required this.status,
    required this.seats,
    required this.tableLosses,
    required this.match,
  });

  final String tableId;
  final String hostUserId;
  final TableSessionStatus status;
  final List<PlayerSeat> seats;
  final Map<int, int> tableLosses;
  final MatchState? match;

  TableSessionState copyWith({
    String? tableId,
    String? hostUserId,
    TableSessionStatus? status,
    List<PlayerSeat>? seats,
    Map<int, int>? tableLosses,
    Object? match = _sentinel,
  }) {
    return TableSessionState(
      tableId: tableId ?? this.tableId,
      hostUserId: hostUserId ?? this.hostUserId,
      status: status ?? this.status,
      seats: seats ?? this.seats,
      tableLosses: tableLosses ?? this.tableLosses,
      match: identical(match, _sentinel) ? this.match : match as MatchState?,
    );
  }

  @override
  List<Object?> get props => [
    tableId,
    hostUserId,
    status,
    seats,
    tableLosses,
    match,
  ];
}
