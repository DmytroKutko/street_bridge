import 'package:street_bridge/features/game/domain/rules/deck_rules.dart';
import 'package:street_bridge/features/game/domain/rules/rules_types.dart';
import 'package:street_bridge/features/game/domain/rules/scoring_rules.dart';

/// Tallies round end scores and either finishes the match or parks it in the
/// round-continue gate (the next round is dealt by [confirmRoundContinue]).
RuleResult<TurnResolution> finalizeRound({
  required TableSessionState session,
  required MatchState match,
  required RoundState endedRound,
  required RoundEndReason reason,
  required int? finisherSeatIndex,
  required int trailingJackCount,
  required List<PlayingCard>? finisherLastMove,
  required int nextRoundLeadSeat,
  required List<TurnEvent> events,
}) {
  final scoring = scoreRound(
    matchScores: match.matchScores,
    hands: endedRound.hands,
    finishedBySeatIndex: finisherSeatIndex,
    trailingJackCount: trailingJackCount,
  );

  final summary = RoundEndedEvent(
    roundNumber: endedRound.roundNumber,
    reason: reason,
    finisherSeatIndex: finisherSeatIndex,
    trailingJackCount: trailingJackCount,
    handPenalties: scoring.handPenalties,
    roundScoreDeltas: scoring.roundScoreDeltas,
    updatedMatchScores: scoring.updatedMatchScores,
    resetToZeroSeatIndices: scoring.resetToZeroSeatIndices,
    finalHands: Map<int, List<PlayingCard>>.unmodifiable({
      for (final seat in session.seats)
        seat.seatIndex: List<PlayingCard>.unmodifiable(
          endedRound.hands[seat.seatIndex] ?? const <PlayingCard>[],
        ),
    }),
    // Only an emptied hand shows the winning move; «Bridge!» and deck
    // exhaustion reveal remaining hands only.
    finisherLastMove:
        reason == RoundEndReason.emptyHand && finisherLastMove != null
        ? List<PlayingCard>.unmodifiable(finisherLastMove)
        : null,
  );
  final outEvents = List<TurnEvent>.of(events)..add(summary);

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
            lastRoundEnd: summary,
            roundContinue: null,
          ),
        ),
        events: List<TurnEvent>.unmodifiable(outEvents),
      ),
    );
  }

  // Match continues: previous round winner (or triggering actor) leads next,
  // once every seat confirmed the results.
  return RuleOk(
    TurnResolution(
      session: session.copyWith(
        match: match.copyWith(
          matchScores: scoring.updatedMatchScores,
          round: endedRound,
          lastRoundEnd: summary,
          roundContinue: RoundContinueState(
            nextRoundLeadSeat: nextRoundLeadSeat,
            confirmedSeatIndices: const <int>[],
          ),
        ),
      ),
      events: List<TurnEvent>.unmodifiable(outEvents),
    ),
  );
}

/// Records [seatIndex]'s round-end confirmation (Continue). With
/// [autoConfirmAll] (AFK deadline passed) every silent seat is confirmed too.
/// Deals the next round once every seated player confirmed. Returns no events
/// when the seat had already confirmed (idempotent no-op).
RuleResult<TurnResolution> confirmRoundContinue(
  TableSessionState session,
  int seatIndex,
  Prng rng, {
  bool autoConfirmAll = false,
}) {
  if (session.status != TableSessionStatus.playing) {
    return RuleErr(
      RuleErrorCode.invalidSessionStatus,
      'Session status "${session.status.wireValue}" does not accept round '
      'confirmations.',
    );
  }
  final match = session.match;
  if (match == null || match.status != MatchStatus.inProgress) {
    return const RuleErr(
      RuleErrorCode.matchNotActive,
      'No active match is in progress.',
    );
  }
  if (!session.seats.any((seat) => seat.seatIndex == seatIndex)) {
    return RuleErr(
      RuleErrorCode.invalidSeat,
      'Seat $seatIndex is not seated at this table.',
    );
  }
  final gate = match.roundContinue;
  if (gate == null) {
    return const RuleErr(
      RuleErrorCode.roundNotAwaitingContinue,
      'The current round is not waiting for confirmations.',
    );
  }

  final confirmed = {...gate.confirmedSeatIndices};
  final wasConfirmed = !confirmed.add(seatIndex);
  final autoConfirmed = <int>[];
  if (autoConfirmAll) {
    for (final seat in session.seats) {
      if (confirmed.add(seat.seatIndex)) autoConfirmed.add(seat.seatIndex);
    }
  }
  if (wasConfirmed && autoConfirmed.isEmpty) {
    return RuleOk(TurnResolution(session: session, events: const []));
  }

  final seatOrder = [for (final seat in session.seats) seat.seatIndex];
  final orderedConfirmed = List<int>.unmodifiable(
    seatOrder.where(confirmed.contains),
  );
  final pending = List<int>.unmodifiable(
    seatOrder.where((index) => !confirmed.contains(index)),
  );
  final events = <TurnEvent>[
    RoundContinueUpdatedEvent(
      roundNumber: match.round.roundNumber,
      confirmedSeatIndices: orderedConfirmed,
      pendingSeatIndices: pending,
      autoConfirmedSeatIndices: List<int>.unmodifiable(autoConfirmed),
    ),
  ];

  if (pending.isNotEmpty) {
    return RuleOk(
      TurnResolution(
        session: session.copyWith(
          match: match.copyWith(
            roundContinue: gate.copyWith(
              confirmedSeatIndices: orderedConfirmed,
            ),
          ),
        ),
        events: List<TurnEvent>.unmodifiable(events),
      ),
    );
  }

  final nextRoundRes = dealInitialRoundWithRng(
    seats: session.seats,
    roundNumber: match.round.roundNumber + 1,
    startingSeatIndex: gate.nextRoundLeadSeat,
    rng: rng,
  );
  if (nextRoundRes is RuleErr<RoundState>) {
    return RuleErr(nextRoundRes.code, nextRoundRes.message);
  }
  final nextRound = (nextRoundRes as RuleOk<RoundState>).value;
  events.add(
    RoundStartedEvent(
      roundNumber: nextRound.roundNumber,
      startingSeatIndex: nextRound.activeSeatIndex,
    ),
  );
  return RuleOk(
    TurnResolution(
      session: session.copyWith(
        match: match.copyWith(round: nextRound, roundContinue: null),
      ),
      events: List<TurnEvent>.unmodifiable(events),
    ),
  );
}
