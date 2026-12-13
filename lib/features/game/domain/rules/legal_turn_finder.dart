import 'package:street_bridge/features/game/domain/rules/rules_types.dart';
import 'package:street_bridge/features/game/domain/rules/sequence_validator.dart';

/// Returns `true` iff the viewer of [view] can submit at least one legal,
/// committable turn from their current hand.
///
/// Returns `false` when the view has no active suit / top rank yet or an
/// unsupported seat count. Turn ownership is NOT checked here; callers gate
/// on `isMyTurn` / `canDraw` / `canPass` themselves.
bool hasAnyLegalTurn(SanitizedPlayerView view) {
  final activeSuit = view.activeSuit;
  final topRank = view.topRank;
  if (activeSuit == null || topRank == null) return false;

  return hasAnyLegalTurnForView(
    seatCount: view.players.length,
    activeSuit: activeSuit,
    topRank: topRank,
    consecutiveSameRankCount: view.consecutiveSameRankCount,
    hand: view.hand,
    uncoveredSixPending: view.uncoveredSixPending,
  );
}

/// Field-level variant of [hasAnyLegalTurn] mirroring the
/// [getSelectableNextCardsForView] / [canCommitTurnForView] signatures.
///
/// Runs a bounded depth-first search over ordered drafts. Only drafts that
/// still owe a six cover can fail to commit, so the search only ever descends
/// through chains of 6s (at most 4 deep) and exits on the first committable
/// draft.
bool hasAnyLegalTurnForView({
  required int seatCount,
  required CardSuit activeSuit,
  required CardRank topRank,
  required int consecutiveSameRankCount,
  required List<PlayingCard> hand,
  bool uncoveredSixPending = false,
}) {
  if (hand.isEmpty || seatCount < 2 || seatCount > 4) return false;

  bool canCommit(List<PlayingCard> draft) => canCommitTurnForView(
    seatCount: seatCount,
    activeSuit: activeSuit,
    topRank: topRank,
    consecutiveSameRankCount: consecutiveSameRankCount,
    hand: hand,
    draftCards: draft,
    // Any suit works as a placeholder: the declared suit never affects
    // legality, it is only required to be present when ending on a Jack.
    declaredSuit: draft.last.rank == CardRank.jack ? activeSuit : null,
    uncoveredSixPending: uncoveredSixPending,
  );

  bool search(List<PlayingCard> draft) {
    if (draft.length >= hand.length) return false;

    final candidates = getSelectableNextCardsForView(
      seatCount: seatCount,
      activeSuit: activeSuit,
      topRank: topRank,
      consecutiveSameRankCount: consecutiveSameRankCount,
      hand: hand,
      draftCards: draft,
      uncoveredSixPending: uncoveredSixPending,
    );
    if (candidates.isEmpty) return false;

    // Breadth first at each node: a single committable extension ends the
    // search before any deeper (six-chain) branch is explored.
    final pending = <List<PlayingCard>>[];
    final seenKeys = <String>{};
    for (final card in candidates) {
      if (!seenKeys.add(card.cardKey)) continue;
      final next = List<PlayingCard>.unmodifiable([...draft, card]);
      if (canCommit(next)) return true;
      pending.add(next);
    }
    for (final next in pending) {
      if (search(next)) return true;
    }
    return false;
  }

  return search(const <PlayingCard>[]);
}
