import 'package:street_bridge/features/game/domain/rules/deck_rules.dart';
import 'package:street_bridge/features/game/domain/rules/rules_types.dart';
import 'package:street_bridge/features/game/domain/rules/sequence_validator.dart';
import 'package:street_bridge/features/game/domain/rules/session_rules.dart';

export 'package:street_bridge/features/game/domain/rules/draw_pass_resolver.dart';

/// Authoritatively validates and applies an atomic [PlayTurnCommand]:
/// 1. Updates discard pile & cross-turn `consecutiveSameRankCount`.
/// 2. Immediately ends the round on 4-of-a-kind "Bridge!".
/// 3. Applies `7` (`+2*k`) & `8` (`+1*k`) draws strictly to immediate left seat.
/// 4. Resolves empty-hand / deck-exhausted round end or advances clockwise
///    without ever self-skipping on overflow skips.
RuleResult<TurnResolution> applyTurn(
  TableSessionState session,
  int actorSeatIndex,
  PlayTurnCommand command,
  Prng rng,
) {
  final active = assertActiveTurn(session, actorSeatIndex);
  if (active is RuleErr<({MatchState match, RoundState round})>) {
    return RuleErr(active.code, active.message);
  }
  final (:match, :round) =
      (active as RuleOk<({MatchState match, RoundState round})>).value;
  final actorHand = round.hands[actorSeatIndex] ?? const <PlayingCard>[];

  final validated = validateTurnSequence(
    round,
    session.seats.length,
    actorHand,
    command.cards,
    declaredSuit: command.declaredSuit,
  );
  if (validated is RuleErr<ValidatedTurnSequence>) {
    return RuleErr(validated.code, validated.message);
  }

  final ValidatedTurnSequence(
    :progress,
    :lastCard,
    :nextActiveSuit,
    :trailingJackCount,
  ) = (validated as RuleOk<ValidatedTurnSequence>).value;

  final playedKeys = {for (final card in command.cards) card.cardKey};
  final remainingActorHand = List<PlayingCard>.unmodifiable([
    for (final card in actorHand)
      if (!playedKeys.contains(card.cardKey)) card,
  ]);

  var drawDeck = round.drawDeck;
  var discardPile = List<PlayingCard>.unmodifiable([
    ...round.discardPile,
    ...command.cards,
  ]);
  final hands = Map<int, List<PlayingCard>>.of(round.hands)
    ..[actorSeatIndex] = remainingActorHand;
  final events = <TurnEvent>[
    CardsPlayedEvent(
      seatIndex: actorSeatIndex,
      cards: List<PlayingCard>.unmodifiable(command.cards),
      declaredSuit: command.declaredSuit,
      activeSuit: nextActiveSuit,
      consecutiveSameRankCount: progress.consecutiveCount,
    ),
  ];

  RoundState buildRound(int activeSeatIndex) => round.copyWith(
    drawDeck: drawDeck,
    discardPile: discardPile,
    activeSuit: nextActiveSuit,
    topRank: lastCard.rank,
    consecutiveSameRankCount: progress.consecutiveCount,
    hands: Map<int, List<PlayingCard>>.unmodifiable(hands),
    activeSeatIndex: activeSeatIndex,
    hasDrawnThisTurn: false,
    uncoveredSixPending: false,
    lastActorSeatIndex: actorSeatIndex,
  );

  // Automatic immediate "Bridge!" round end when 4 consecutive same-rank land.
  if (progress.bridgeTriggered) {
    final actorEmptied = remainingActorHand.isEmpty;
    return finalizeRound(
      session: session,
      match: match,
      endedRound: buildRound(round.activeSeatIndex),
      reason: RoundEndReason.bridge,
      finisherSeatIndex: actorEmptied ? actorSeatIndex : null,
      trailingJackCount: actorEmptied ? trailingJackCount : 0,
      finisherLastMove: null,
      nextRoundLeadSeat: actorSeatIndex,
      events: events,
    );
  }

  // Apply draw penalties strictly to the immediate clockwise neighbor.
  final leftNeighbor = advanceSeatClockwise(session.seats, actorSeatIndex, 1);
  var drawExhausted = false;
  var actualDrawCount = 0;

  if (progress.drawPenaltyCount > 0) {
    final drawnRes = drawCardsWithReshuffle(
      drawDeck: drawDeck,
      discardPile: discardPile,
      count: progress.drawPenaltyCount,
      rng: rng,
    );
    drawDeck = drawnRes.drawDeck;
    discardPile = drawnRes.discardPile;
    drawExhausted = drawnRes.exhausted;
    actualDrawCount = drawnRes.drawn.length;

    for (final deckSize in drawnRes.reshuffledDeckSizes) {
      events.add(DeckReshuffledEvent(newDrawDeckCount: deckSize));
    }
    if (drawnRes.drawn.isNotEmpty) {
      hands[leftNeighbor] = List<PlayingCard>.unmodifiable([
        ...?hands[leftNeighbor],
        ...drawnRes.drawn,
      ]);
    }
  }
  if (progress.drawPenaltyCount > 0 || progress.segmentSkips > 0) {
    events.add(
      PenaltyAppliedEvent(
        sourceSeatIndex: actorSeatIndex,
        targetSeatIndex: leftNeighbor,
        drawCount: actualDrawCount,
        skipCount: progress.segmentSkips,
      ),
    );
  }

  if (remainingActorHand.isEmpty || drawExhausted) {
    final isEmptyHand = remainingActorHand.isEmpty;
    return finalizeRound(
      session: session,
      match: match,
      endedRound: buildRound(round.activeSeatIndex),
      reason: isEmptyHand
          ? RoundEndReason.emptyHand
          : RoundEndReason.deckExhausted,
      finisherSeatIndex: isEmptyHand ? actorSeatIndex : null,
      trailingJackCount: isEmptyHand ? trailingJackCount : 0,
      finisherLastMove: isEmptyHand ? command.cards : null,
      nextRoundLeadSeat: actorSeatIndex,
      events: events,
    );
  }

  final opponentsCount = session.seats.length - 1;
  // Overflow skips (segmentSkips >= opponentsCount) loop back without self-skip.
  final nextActiveSeat = progress.segmentSkips >= opponentsCount
      ? actorSeatIndex
      : advanceSeatClockwise(
          session.seats,
          actorSeatIndex,
          1 + progress.segmentSkips,
        );

  return RuleOk(
    TurnResolution(
      session: session.copyWith(
        match: match.copyWith(round: buildRound(nextActiveSeat)),
      ),
      events: List<TurnEvent>.unmodifiable(events),
    ),
  );
}
