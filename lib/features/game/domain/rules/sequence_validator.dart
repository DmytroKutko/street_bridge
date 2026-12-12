import 'package:street_bridge/features/game/domain/rules/draft_models.dart';
import 'package:street_bridge/features/game/domain/rules/rules_types.dart';

export 'package:street_bridge/features/game/domain/rules/draft_models.dart';

/// Returns remaining cards in [hand] that can legally be appended next to
/// [draftCards] directly from sanitized view fields (0 ms local client hints).
List<PlayingCard> getSelectableNextCardsForView({
  required int seatCount,
  required CardSuit activeSuit,
  required CardRank topRank,
  required int consecutiveSameRankCount,
  required List<PlayingCard> hand,
  required List<PlayingCard> draftCards,
  bool uncoveredSixPending = false,
}) {
  final walked = simulateTurnDraft(
    seatCount: seatCount,
    activeSuit: activeSuit,
    topRank: topRank,
    consecutiveSameRankCount: consecutiveSameRankCount,
    uncoveredSixPending: uncoveredSixPending,
    hand: hand,
    draftCards: draftCards,
  );
  if (walked is! RuleOk<DraftSimulationResult>) return const <PlayingCard>[];

  final DraftSimulationResult(:progress, :usedKeys) = walked.value;
  return List<PlayingCard>.unmodifiable([
    for (final card in hand)
      if (!usedKeys.contains(card.cardKey) && isCardLegalNext(progress, card))
        card,
  ]);
}

/// Returns all remaining cards in [hand] (excluding cards already placed in
/// [draftCards]) that can legally be appended next in the atomic turn sequence.
List<PlayingCard> getSelectableNextCards(
  RoundState round,
  List<PlayingCard> hand,
  List<PlayingCard> draftCards, {
  int? seatCount,
}) => getSelectableNextCardsForView(
  seatCount: seatCount ?? round.hands.length,
  activeSuit: round.activeSuit,
  topRank: round.topRank,
  consecutiveSameRankCount: round.consecutiveSameRankCount,
  uncoveredSixPending: round.uncoveredSixPending,
  hand: hand,
  draftCards: draftCards,
);

/// Validates an atomic turn sequence from sanitized view fields.
RuleResult<ValidatedTurnSequence> validateTurnSequenceForView({
  required int seatCount,
  required CardSuit activeSuit,
  required CardRank topRank,
  required int consecutiveSameRankCount,
  required List<PlayingCard> hand,
  required List<PlayingCard> draftCards,
  CardSuit? declaredSuit,
  bool uncoveredSixPending = false,
}) {
  if (draftCards.isEmpty) {
    return const RuleErr(
      RuleErrorCode.emptyTurn,
      'Turn must contain at least one card.',
    );
  }

  final walked = simulateTurnDraft(
    seatCount: seatCount,
    activeSuit: activeSuit,
    topRank: topRank,
    consecutiveSameRankCount: consecutiveSameRankCount,
    uncoveredSixPending: uncoveredSixPending,
    hand: hand,
    draftCards: draftCards,
  );
  if (walked is RuleErr<DraftSimulationResult>) {
    return RuleErr(walked.code, walked.message);
  }

  final progress = (walked as RuleOk<DraftSimulationResult>).value.progress;
  final lastCard = draftCards.last;

  // Cannot commit or win on an uncovered 6 (unless 4 sixes triggered Bridge!).
  if (progress.needsSixCover && !progress.bridgeTriggered) {
    return const RuleErr(
      RuleErrorCode.uncoveredSix,
      'A played 6 must be covered within the same turn before committing.',
    );
  }

  if (lastCard.rank == CardRank.jack) {
    if (declaredSuit == null) {
      return const RuleErr(
        RuleErrorCode.declaredSuitRequired,
        'Ending a turn on a Jack requires declaring the new active suit.',
      );
    }
  } else if (declaredSuit != null) {
    return const RuleErr(
      RuleErrorCode.unexpectedDeclaredSuit,
      'declaredSuit may only be provided when the final card is a Jack.',
    );
  }

  var trailingJackCount = 0;
  for (var i = draftCards.length - 1; i >= 0; i -= 1) {
    if (draftCards[i].rank == CardRank.jack) {
      trailingJackCount += 1;
    } else {
      break;
    }
  }

  final nextActiveSuit = lastCard.rank == CardRank.jack
      ? declaredSuit!
      : lastCard.suit;

  return RuleOk(
    ValidatedTurnSequence(
      progress: progress,
      lastCard: lastCard,
      nextActiveSuit: nextActiveSuit,
      trailingJackCount: trailingJackCount,
    ),
  );
}

/// Validates an atomic turn sequence against [round].
RuleResult<ValidatedTurnSequence> validateTurnSequence(
  RoundState round,
  int seatCount,
  List<PlayingCard> hand,
  List<PlayingCard> draftCards, {
  CardSuit? declaredSuit,
}) => validateTurnSequenceForView(
  seatCount: seatCount,
  activeSuit: round.activeSuit,
  topRank: round.topRank,
  consecutiveSameRankCount: round.consecutiveSameRankCount,
  uncoveredSixPending: round.uncoveredSixPending,
  hand: hand,
  draftCards: draftCards,
  declaredSuit: declaredSuit,
);

/// Returns `true` iff [draftCards] (+ optional [declaredSuit]) is committable
/// against sanitized view fields.
bool canCommitTurnForView({
  required int seatCount,
  required CardSuit activeSuit,
  required CardRank topRank,
  required int consecutiveSameRankCount,
  required List<PlayingCard> hand,
  required List<PlayingCard> draftCards,
  CardSuit? declaredSuit,
  bool uncoveredSixPending = false,
}) => validateTurnSequenceForView(
  seatCount: seatCount,
  activeSuit: activeSuit,
  topRank: topRank,
  consecutiveSameRankCount: consecutiveSameRankCount,
  uncoveredSixPending: uncoveredSixPending,
  hand: hand,
  draftCards: draftCards,
  declaredSuit: declaredSuit,
).isOk;

/// Returns `true` iff [draftCards] (+ optional [declaredSuit]) is committable.
bool canCommitTurn(
  RoundState round,
  int seatCount,
  List<PlayingCard> hand,
  List<PlayingCard> draftCards, {
  CardSuit? declaredSuit,
}) => validateTurnSequence(
  round,
  seatCount,
  hand,
  draftCards,
  declaredSuit: declaredSuit,
).isOk;
