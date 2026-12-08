import 'package:equatable/equatable.dart';
import 'package:street_bridge/features/game/domain/rules/rules_types.dart';

/// Internal walk state accumulated across a local ordered card draft.
final class DraftProgress extends Equatable {
  const DraftProgress({
    required this.isSegmentStart,
    required this.currentSuit,
    required this.currentRank,
    required this.needsSixCover,
    required this.segmentSkips,
    required this.loopUnlocked,
    required this.consecutiveRank,
    required this.consecutiveCount,
    required this.bridgeTriggered,
    required this.drawPenaltyCount,
  });

  final bool isSegmentStart;
  final CardSuit currentSuit;
  final CardRank currentRank;
  final bool needsSixCover;

  /// Skips (`7` / `A`) accumulated in the current turn segment.
  final int segmentSkips;

  /// True once `segmentSkips >= opponentsCount` loops turn back to actor.
  final bool loopUnlocked;
  final CardRank consecutiveRank;
  final int consecutiveCount;
  final bool bridgeTriggered;

  /// Total draw penalty cards accumulated (`2` per `7`, `1` per `8`).
  final int drawPenaltyCount;

  @override
  List<Object?> get props => [
    isSegmentStart,
    currentSuit,
    currentRank,
    needsSixCover,
    segmentSkips,
    loopUnlocked,
    consecutiveRank,
    consecutiveCount,
    bridgeTriggered,
    drawPenaltyCount,
  ];
}

/// Result of walking a partial or complete card draft via [simulateTurnDraft].
final class DraftSimulationResult extends Equatable {
  const DraftSimulationResult({required this.progress, required this.usedKeys});

  final DraftProgress progress;
  final Set<String> usedKeys;

  @override
  List<Object?> get props => [progress, usedKeys];
}

/// Validated metadata for a committable atomic turn sequence.
final class ValidatedTurnSequence extends Equatable {
  const ValidatedTurnSequence({
    required this.progress,
    required this.lastCard,
    required this.nextActiveSuit,
    required this.trailingJackCount,
  });

  final DraftProgress progress;
  final PlayingCard lastCard;
  final CardSuit nextActiveSuit;
  final int trailingJackCount;

  @override
  List<Object?> get props => [
    progress,
    lastCard,
    nextActiveSuit,
    trailingJackCount,
  ];
}

/// Returns `true` iff [card] can legally follow [progress] in the current draft.
bool isCardLegalNext(DraftProgress progress, PlayingCard card) {
  // Four-of-a-kind "Bridge!" ends the round immediately; no further cards fit.
  if (progress.bridgeTriggered) return false;

  // An uncovered 6 must be covered by another 6, the top 6's suit, or a Jack.
  if (progress.needsSixCover) {
    return card.rank == CardRank.six ||
        card.suit == progress.currentSuit ||
        card.rank == CardRank.jack;
  }

  // First card of the turn OR after an in-turn extra-turn loop unlocked.
  if (progress.isSegmentStart || progress.loopUnlocked) {
    return card.suit == progress.currentSuit ||
        card.rank == progress.currentRank ||
        card.rank == CardRank.jack;
  }

  // Standard mid-turn chaining: same rank only.
  return card.rank == progress.currentRank;
}

DraftProgress _advanceDraftProgress(
  DraftProgress progress,
  PlayingCard card,
  int opponentsCount,
) {
  // Starting a new rank after an extra-turn loop begins a fresh skip segment,
  // whereas continuing the same skip rank (e.g. 3rd 7 vs 2 opponents) keeps
  // accumulating without ever triggering a self-skip.
  final startsFreshSegment =
      progress.isSegmentStart ||
      (progress.loopUnlocked && card.rank != progress.currentRank);
  final baseSkips = startsFreshSegment ? 0 : progress.segmentSkips;
  final skipGain = (card.rank == CardRank.seven || card.rank == CardRank.ace)
      ? 1
      : 0;
  final segmentSkips = baseSkips + skipGain;
  final needsSixCover = card.rank == CardRank.six;
  final consecutiveCount = card.rank == progress.consecutiveRank
      ? progress.consecutiveCount + 1
      : 1;
  final drawGain = card.rank == CardRank.seven
      ? 2
      : (card.rank == CardRank.eight ? 1 : 0);

  return DraftProgress(
    isSegmentStart: false,
    currentSuit: card.suit,
    currentRank: card.rank,
    needsSixCover: needsSixCover,
    segmentSkips: segmentSkips,
    loopUnlocked: !needsSixCover && segmentSkips >= opponentsCount,
    consecutiveRank: card.rank,
    consecutiveCount: consecutiveCount,
    bridgeTriggered: consecutiveCount >= 4,
    drawPenaltyCount: progress.drawPenaltyCount + drawGain,
  );
}

/// Walks an ordered local [draftCards] sequence against table state invariants.
RuleResult<DraftSimulationResult> simulateTurnDraft({
  required int seatCount,
  required CardSuit activeSuit,
  required CardRank topRank,
  required int consecutiveSameRankCount,
  required List<PlayingCard> hand,
  required List<PlayingCard> draftCards,
  bool uncoveredSixPending = false,
}) {
  if (seatCount < 2 || seatCount > 4) {
    return const RuleErr(
      RuleErrorCode.invalidPlayerCount,
      'Seat count must be between 2 and 4.',
    );
  }

  final opponentsCount = seatCount - 1;
  final handKeys = {for (final card in hand) card.cardKey};
  final usedKeys = <String>{};
  var progress = DraftProgress(
    isSegmentStart: true,
    currentSuit: activeSuit,
    currentRank: topRank,
    needsSixCover: uncoveredSixPending,
    segmentSkips: 0,
    loopUnlocked: false,
    consecutiveRank: topRank,
    consecutiveCount: consecutiveSameRankCount,
    bridgeTriggered: false,
    drawPenaltyCount: 0,
  );

  for (final card in draftCards) {
    final key = card.cardKey;
    if (usedKeys.contains(key)) {
      return RuleErr(
        RuleErrorCode.duplicateCardInTurn,
        'Duplicate card $key in turn sequence.',
      );
    }
    if (!handKeys.contains(key)) {
      return RuleErr(
        RuleErrorCode.cardNotInHand,
        "Card $key is not in the active player's hand.",
      );
    }
    if (!isCardLegalNext(progress, card)) {
      return RuleErr(
        RuleErrorCode.illegalSequence,
        'Card $key cannot legally follow the current turn state.',
      );
    }
    usedKeys.add(key);
    progress = _advanceDraftProgress(progress, card, opponentsCount);
  }

  return RuleOk(
    DraftSimulationResult(
      progress: progress,
      usedKeys: Set<String>.unmodifiable(usedKeys),
    ),
  );
}
