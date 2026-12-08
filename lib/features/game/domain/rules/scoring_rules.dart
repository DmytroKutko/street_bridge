import 'package:equatable/equatable.dart';
import 'package:street_bridge/features/game/domain/rules/rules_types.dart';

const int matchScoreLimit = 125;
const int jackFinishBonusPerCard = 20;

/// End-of-round scoring summary and match termination decision.
final class RoundScoringResult extends Equatable {
  const RoundScoringResult({
    required this.handPenalties,
    required this.roundScoreDeltas,
    required this.updatedMatchScores,
    required this.resetToZeroSeatIndices,
    required this.matchEnded,
    required this.matchEndReason,
    required this.winnerSeatIndex,
    required this.loserSeatIndices,
  });

  final Map<int, int> handPenalties;
  final Map<int, int> roundScoreDeltas;
  final Map<int, int> updatedMatchScores;
  final List<int> resetToZeroSeatIndices;
  final bool matchEnded;
  final MatchEndReason? matchEndReason;
  final int? winnerSeatIndex;
  final List<int> loserSeatIndices;

  @override
  List<Object?> get props => [
    handPenalties,
    roundScoreDeltas,
    updatedMatchScores,
    resetToZeroSeatIndices,
    matchEnded,
    matchEndReason,
    winnerSeatIndex,
    loserSeatIndices,
  ];
}

/// Returns the penalty point value for a single [rank].
int cardPoints(CardRank rank) => rank.penaltyPoints;

/// Sums penalty points for all cards remaining in a player's [hand].
int handPoints(List<PlayingCard> hand) {
  var total = 0;
  for (final card in hand) {
    total += card.rank.penaltyPoints;
  }
  return total;
}

/// Applies end-of-round scoring across all seats:
/// - Adds remaining hand penalties.
/// - Subtracts `20 * trailingJackCount` if [finishedBySeatIndex] ended on Jacks.
/// - Resets cumulative score to `0` when landing on exact `+125`.
/// - Evaluates `< -125` (instant negative win) and `> +125` (match loss).
RoundScoringResult scoreRound({
  required Map<int, int> matchScores,
  required Map<int, List<PlayingCard>> hands,
  required int? finishedBySeatIndex,
  required int trailingJackCount,
}) {
  final seatIndices = <int>{...matchScores.keys, ...hands.keys}.toList()
    ..sort();

  final handPenalties = <int, int>{};
  final roundScoreDeltas = <int, int>{};
  final updatedMatchScores = <int, int>{};
  final resetToZeroSeatIndices = <int>[];

  for (final seatIndex in seatIndices) {
    final hand = hands[seatIndex] ?? const <PlayingCard>[];
    final baseScore = matchScores[seatIndex] ?? 0;
    final penalty = handPoints(hand);
    final jackBonus = finishedBySeatIndex == seatIndex && trailingJackCount > 0
        ? -jackFinishBonusPerCard * trailingJackCount
        : 0;
    final delta = penalty + jackBonus;
    final rawTotal = baseScore + delta;

    handPenalties[seatIndex] = penalty;
    roundScoreDeltas[seatIndex] = delta;

    // Exact +125 resets cumulative match score to 0 (exact -125 does NOT reset).
    if (rawTotal == matchScoreLimit) {
      updatedMatchScores[seatIndex] = 0;
      resetToZeroSeatIndices.add(seatIndex);
    } else {
      updatedMatchScores[seatIndex] = rawTotal;
    }
  }

  final unmodifiablePenalties = Map<int, int>.unmodifiable(handPenalties);
  final unmodifiableDeltas = Map<int, int>.unmodifiable(roundScoreDeltas);
  final unmodifiableScores = Map<int, int>.unmodifiable(updatedMatchScores);
  final unmodifiableResets = List<int>.unmodifiable(resetToZeroSeatIndices);

  // Check instant negative win (< -125) first: winner gets 0 losses, all others +1.
  int? negativeWinner;
  for (final seat in seatIndices) {
    if ((updatedMatchScores[seat] ?? 0) < -matchScoreLimit) {
      negativeWinner = seat;
      break;
    }
  }
  if (negativeWinner != null) {
    return RoundScoringResult(
      handPenalties: unmodifiablePenalties,
      roundScoreDeltas: unmodifiableDeltas,
      updatedMatchScores: unmodifiableScores,
      resetToZeroSeatIndices: unmodifiableResets,
      matchEnded: true,
      matchEndReason: MatchEndReason.instantNegativeWin,
      winnerSeatIndex: negativeWinner,
      loserSeatIndices: List<int>.unmodifiable(
        seatIndices.where((seat) => seat != negativeWinner),
      ),
    );
  }

  final overLimitSeats = [
    for (final seat in seatIndices)
      if ((updatedMatchScores[seat] ?? 0) > matchScoreLimit) seat,
  ];
  if (overLimitSeats.isNotEmpty) {
    final survivingSeats = [
      for (final seat in seatIndices)
        if ((updatedMatchScores[seat] ?? 0) <= matchScoreLimit) seat,
    ];
    final winnerSeatIndex = _findUniqueLowestScoreSeat(
      survivingSeats,
      updatedMatchScores,
    );

    return RoundScoringResult(
      handPenalties: unmodifiablePenalties,
      roundScoreDeltas: unmodifiableDeltas,
      updatedMatchScores: unmodifiableScores,
      resetToZeroSeatIndices: unmodifiableResets,
      matchEnded: true,
      matchEndReason: MatchEndReason.scoreOverLimit,
      winnerSeatIndex: winnerSeatIndex,
      loserSeatIndices: List<int>.unmodifiable(overLimitSeats),
    );
  }

  return RoundScoringResult(
    handPenalties: unmodifiablePenalties,
    roundScoreDeltas: unmodifiableDeltas,
    updatedMatchScores: unmodifiableScores,
    resetToZeroSeatIndices: unmodifiableResets,
    matchEnded: false,
    matchEndReason: null,
    winnerSeatIndex: null,
    loserSeatIndices: const <int>[],
  );
}

/// Increments cumulative `tableLosses` by `+1` for every seat in [loserSeatIndices].
Map<int, int> applyTableLosses(
  Map<int, int> tableLosses,
  List<int> loserSeatIndices,
) {
  final updated = Map<int, int>.of(tableLosses);
  for (final seatIndex in loserSeatIndices) {
    updated[seatIndex] = (updated[seatIndex] ?? 0) + 1;
  }
  return Map<int, int>.unmodifiable(updated);
}

int? _findUniqueLowestScoreSeat(List<int> seats, Map<int, int> scores) {
  int? bestSeat;
  int? bestScore;
  var tied = false;

  for (final seat in seats) {
    final score = scores[seat] ?? 0;
    if (bestScore == null || score < bestScore) {
      bestScore = score;
      bestSeat = seat;
      tied = false;
    } else if (score == bestScore) {
      tied = true;
    }
  }

  return tied ? null : bestSeat;
}
