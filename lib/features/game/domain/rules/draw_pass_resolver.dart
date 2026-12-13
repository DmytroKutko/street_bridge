import 'package:street_bridge/features/game/domain/rules/deck_rules.dart';
import 'package:street_bridge/features/game/domain/rules/rules_types.dart';
import 'package:street_bridge/features/game/domain/rules/session_rules.dart';

/// Draws 1 card for the active player (max 1 voluntary draw per normal turn).
///
/// Triggers reshuffle or immediate `deck_exhausted` round end if deck runs dry.
RuleResult<TurnResolution> applyDrawCard(
  TableSessionState session,
  int actorSeatIndex,
  Prng rng,
) {
  final active = assertActiveTurn(session, actorSeatIndex);
  if (active is RuleErr<({MatchState match, RoundState round})>) {
    return RuleErr(active.code, active.message);
  }
  final (:match, :round) =
      (active as RuleOk<({MatchState match, RoundState round})>).value;
  if (!round.uncoveredSixPending && round.hasDrawnThisTurn) {
    return const RuleErr(
      RuleErrorCode.alreadyDrawn,
      'Only one voluntary draw is allowed per normal turn.',
    );
  }

  final drawnRes = drawCardsWithReshuffle(
    drawDeck: round.drawDeck,
    discardPile: round.discardPile,
    count: 1,
    rng: rng,
  );
  final events = <TurnEvent>[
    for (final size in drawnRes.reshuffledDeckSizes)
      DeckReshuffledEvent(newDrawDeckCount: size),
  ];

  if (drawnRes.exhausted) {
    return finalizeRound(
      session: session,
      match: match,
      endedRound: round.copyWith(
        drawDeck: drawnRes.drawDeck,
        discardPile: drawnRes.discardPile,
      ),
      reason: RoundEndReason.deckExhausted,
      finisherSeatIndex: null,
      trailingJackCount: 0,
      finisherLastMove: null,
      nextRoundLeadSeat: actorSeatIndex,
      events: events,
    );
  }

  final nextHands = Map<int, List<PlayingCard>>.of(round.hands)
    ..[actorSeatIndex] = List<PlayingCard>.unmodifiable([
      ...?round.hands[actorSeatIndex],
      ...drawnRes.drawn,
    ]);
  events.add(
    CardDrawnEvent(
      seatIndex: actorSeatIndex,
      count: drawnRes.drawn.length,
      voluntary: !round.uncoveredSixPending,
    ),
  );

  final nextRound = round.copyWith(
    drawDeck: drawnRes.drawDeck,
    discardPile: drawnRes.discardPile,
    hands: Map<int, List<PlayingCard>>.unmodifiable(nextHands),
    hasDrawnThisTurn: true,
  );
  return RuleOk(
    TurnResolution(
      session: session.copyWith(match: match.copyWith(round: nextRound)),
      events: List<TurnEvent>.unmodifiable(events),
    ),
  );
}

/// Passes the turn clockwise after the player has taken their voluntary draw.
RuleResult<TurnResolution> applyPassTurn(
  TableSessionState session,
  int actorSeatIndex,
) {
  final active = assertActiveTurn(session, actorSeatIndex);
  if (active is RuleErr<({MatchState match, RoundState round})>) {
    return RuleErr(active.code, active.message);
  }
  final (:match, :round) =
      (active as RuleOk<({MatchState match, RoundState round})>).value;
  if (round.uncoveredSixPending) {
    return const RuleErr(
      RuleErrorCode.cannotPassWithUncoveredSix,
      'Cannot pass turn while an uncovered 6 is pending.',
    );
  }
  if (!round.hasDrawnThisTurn) {
    return const RuleErr(
      RuleErrorCode.mustDrawBeforePass,
      'You must draw 1 card before passing your turn.',
    );
  }

  final nextSeatIndex = advanceSeatClockwise(session.seats, actorSeatIndex, 1);
  final nextRound = round.copyWith(
    activeSeatIndex: nextSeatIndex,
    hasDrawnThisTurn: false,
    lastActorSeatIndex: actorSeatIndex,
  );
  return RuleOk(
    TurnResolution(
      session: session.copyWith(match: match.copyWith(round: nextRound)),
      events: List<TurnEvent>.unmodifiable([
        TurnPassedEvent(
          seatIndex: actorSeatIndex,
          nextSeatIndex: nextSeatIndex,
        ),
      ]),
    ),
  );
}
