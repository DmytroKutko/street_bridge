import 'package:street_bridge/features/game/domain/rules/deck_rules.dart';
import 'package:street_bridge/features/game/domain/rules/rules_types.dart';
import 'package:street_bridge/features/game/domain/rules/scoring_rules.dart';

/// Tallies round end scores and either finishes the match or deals next round.
RuleResult<TurnResolution> finalizeRound({
  required TableSessionState session,
  required MatchState match,
  required RoundState endedRound,
  required RoundEndReason reason,
  required int? finisherSeatIndex,
  required int trailingJackCount,
  required int nextRoundLeadSeat,
  required List<TurnEvent> events,
  required Prng rng,
}) {
  final scoring = scoreRound(
    matchScores: match.matchScores,
    hands: endedRound.hands,
    finishedBySeatIndex: finisherSeatIndex,
    trailingJackCount: trailingJackCount,
  );

  final outEvents = List<TurnEvent>.of(events)
    ..add(
      RoundEndedEvent(
        roundNumber: endedRound.roundNumber,
        reason: reason,
        finisherSeatIndex: finisherSeatIndex,
        trailingJackCount: trailingJackCount,
        handPenalties: scoring.handPenalties,
        roundScoreDeltas: scoring.roundScoreDeltas,
        updatedMatchScores: scoring.updatedMatchScores,
        resetToZeroSeatIndices: scoring.resetToZeroSeatIndices,
      ),
    );

  if (scoring.matchEnded && scoring.matchEndReason != null) {
    final updatedTableLosses = applyTableLosses(
      session.tableLosses,
      scoring.loserSeatIndices,
    );
    outEvents.add(
      MatchEndedEvent(
        matchNumber: match.matchNumber,
        reason: scoring.matchEndReason!,
        winnerSeatIndex: scoring.winnerSeatIndex,
        loserSeatIndices: scoring.loserSeatIndices,
        finalMatchScores: scoring.updatedMatchScores,
        updatedTableLosses: updatedTableLosses,
      ),
    );
    return RuleOk(
      TurnResolution(
        session: session.copyWith(
          status: TableSessionStatus.matchFinished,
          tableLosses: updatedTableLosses,
          match: match.copyWith(
            status: MatchStatus.finished,
            matchScores: scoring.updatedMatchScores,
            winnerSeatIndex: scoring.winnerSeatIndex,
            loserSeatIndices: scoring.loserSeatIndices,
            round: endedRound,
          ),
        ),
        events: List<TurnEvent>.unmodifiable(outEvents),
      ),
    );
  }

  // Match continues: previous round winner (or triggering actor) leads next.
  final nextRoundRes = dealInitialRoundWithRng(
    seats: session.seats,
    roundNumber: endedRound.roundNumber + 1,
    startingSeatIndex: nextRoundLeadSeat,
    rng: rng,
  );
  if (nextRoundRes is RuleErr<RoundState>) {
    return RuleErr(nextRoundRes.code, nextRoundRes.message);
  }

  return RuleOk(
    TurnResolution(
      session: session.copyWith(
        match: match.copyWith(
          matchScores: scoring.updatedMatchScores,
          round: (nextRoundRes as RuleOk<RoundState>).value,
        ),
      ),
      events: List<TurnEvent>.unmodifiable(outEvents),
    ),
  );
}
