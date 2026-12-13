import 'package:equatable/equatable.dart';
import 'package:street_bridge/features/game/domain/rules/rules_types.dart';

enum RoundEndReason {
  emptyHand('empty_hand'),
  bridge('bridge'),
  deckExhausted('deck_exhausted');

  RoundEndReason(this.wireValue);

  final String wireValue;

  static RoundEndReason fromWire(String value) {
    for (final reason in RoundEndReason.values) {
      if (reason.wireValue == value) return reason;
    }
    throw ArgumentError.value(
      value,
      'value',
      'Unknown RoundEndReason wire value',
    );
  }
}

enum MatchEndReason {
  scoreOverLimit('score_over_limit'),
  instantNegativeWin('instant_negative_win');

  MatchEndReason(this.wireValue);

  final String wireValue;

  static MatchEndReason fromWire(String value) {
    for (final reason in MatchEndReason.values) {
      if (reason.wireValue == value) return reason;
    }
    throw ArgumentError.value(
      value,
      'value',
      'Unknown MatchEndReason wire value',
    );
  }
}

/// Structured domain events emitted by rules transitions.
sealed class TurnEvent extends Equatable {
  const TurnEvent();
}

final class CardsPlayedEvent extends TurnEvent {
  const CardsPlayedEvent({
    required this.seatIndex,
    required this.cards,
    required this.activeSuit,
    required this.consecutiveSameRankCount,
    this.declaredSuit,
  });

  final int seatIndex;
  final List<PlayingCard> cards;
  final CardSuit? declaredSuit;
  final CardSuit activeSuit;
  final int consecutiveSameRankCount;

  @override
  List<Object?> get props => [
    seatIndex,
    cards,
    declaredSuit,
    activeSuit,
    consecutiveSameRankCount,
  ];
}

final class CardDrawnEvent extends TurnEvent {
  const CardDrawnEvent({
    required this.seatIndex,
    required this.count,
    required this.voluntary,
  });

  final int seatIndex;
  final int count;
  final bool voluntary;

  @override
  List<Object?> get props => [seatIndex, count, voluntary];
}

final class TurnPassedEvent extends TurnEvent {
  const TurnPassedEvent({required this.seatIndex, required this.nextSeatIndex});

  final int seatIndex;
  final int nextSeatIndex;

  @override
  List<Object?> get props => [seatIndex, nextSeatIndex];
}

final class PenaltyAppliedEvent extends TurnEvent {
  const PenaltyAppliedEvent({
    required this.sourceSeatIndex,
    required this.targetSeatIndex,
    required this.drawCount,
    required this.skipCount,
  });

  final int sourceSeatIndex;
  final int targetSeatIndex;
  final int drawCount;
  final int skipCount;

  @override
  List<Object?> get props => [
    sourceSeatIndex,
    targetSeatIndex,
    drawCount,
    skipCount,
  ];
}

final class DeckReshuffledEvent extends TurnEvent {
  const DeckReshuffledEvent({required this.newDrawDeckCount});

  final int newDrawDeckCount;

  @override
  List<Object?> get props => [newDrawDeckCount];
}

final class RoundEndedEvent extends TurnEvent {
  const RoundEndedEvent({
    required this.roundNumber,
    required this.reason,
    required this.finisherSeatIndex,
    required this.trailingJackCount,
    required this.handPenalties,
    required this.roundScoreDeltas,
    required this.updatedMatchScores,
    required this.resetToZeroSeatIndices,
    this.finalHands = const <int, List<PlayingCard>>{},
    this.finisherLastMove,
  });

  final int roundNumber;
  final RoundEndReason reason;
  final int? finisherSeatIndex;
  final int trailingJackCount;
  final Map<int, int> handPenalties;
  final Map<int, int> roundScoreDeltas;
  final Map<int, int> updatedMatchScores;
  final List<int> resetToZeroSeatIndices;

  /// Cards left in every seat's hand when the round ended (penalty basis).
  final Map<int, List<PlayingCard>> finalHands;

  /// Finisher's final move in play order; only for `empty_hand` round ends.
  final List<PlayingCard>? finisherLastMove;

  @override
  List<Object?> get props => [
    roundNumber,
    reason,
    finisherSeatIndex,
    trailingJackCount,
    handPenalties,
    roundScoreDeltas,
    updatedMatchScores,
    resetToZeroSeatIndices,
    finalHands,
    finisherLastMove,
  ];
}

/// Round-end confirmation set changed (a seat pressed Continue or AFK timeout).
final class RoundContinueUpdatedEvent extends TurnEvent {
  const RoundContinueUpdatedEvent({
    required this.roundNumber,
    required this.confirmedSeatIndices,
    required this.pendingSeatIndices,
    required this.autoConfirmedSeatIndices,
  });

  final int roundNumber;
  final List<int> confirmedSeatIndices;
  final List<int> pendingSeatIndices;
  final List<int> autoConfirmedSeatIndices;

  @override
  List<Object?> get props => [
    roundNumber,
    confirmedSeatIndices,
    pendingSeatIndices,
    autoConfirmedSeatIndices,
  ];
}

/// Every seat confirmed the results: the next round was dealt.
final class RoundStartedEvent extends TurnEvent {
  const RoundStartedEvent({
    required this.roundNumber,
    required this.startingSeatIndex,
  });

  final int roundNumber;
  final int startingSeatIndex;

  @override
  List<Object?> get props => [roundNumber, startingSeatIndex];
}

final class MatchEndedEvent extends TurnEvent {
  const MatchEndedEvent({
    required this.matchNumber,
    required this.reason,
    required this.winnerSeatIndex,
    required this.loserSeatIndices,
    required this.finalMatchScores,
    required this.updatedTableLosses,
  });

  final int matchNumber;
  final MatchEndReason reason;
  final int? winnerSeatIndex;
  final List<int> loserSeatIndices;
  final Map<int, int> finalMatchScores;
  final Map<int, int> updatedTableLosses;

  @override
  List<Object?> get props => [
    matchNumber,
    reason,
    winnerSeatIndex,
    loserSeatIndices,
    finalMatchScores,
    updatedTableLosses,
  ];
}

/// Next immutable table session plus domain events produced by an action.
final class TurnResolution extends Equatable {
  const TurnResolution({required this.session, required this.events});

  final TableSessionState session;
  final List<TurnEvent> events;

  @override
  List<Object?> get props => [session, events];
}
