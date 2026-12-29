import 'package:equatable/equatable.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';

/// What one played turn did to a single seat.
final class SeatOutcome extends Equatable {
  const SeatOutcome({
    required this.seatIndex,
    required this.drawnCards,
    required this.isSkipped,
    required this.playsNext,
  });

  /// `0` is the player who made the move; the rest follow clockwise.
  final int seatIndex;
  final int drawnCards;
  final bool isSkipped;
  final bool playsNext;

  @override
  List<Object?> get props => [seatIndex, drawnCards, isSkipped, playsNext];
}

/// Plays [cards] through the real rules engine and returns what happened to
/// every seat, so the examples in the player guide cannot drift from the game.
///
/// Throws an [ArgumentError] when the engine rejects the move: guide examples
/// are fixed content, so that is a mistake in the guide.
List<SeatOutcome> playTurnExample({
  required int seatCount,
  required List<PlayingCard> cards,
}) {
  final session = _exampleSession(seatCount: seatCount, cards: cards);
  final result = applyTurn(
    session,
    0,
    PlayTurnCommand(cards: cards),
    createSeededPrng(1),
  );
  if (result is! RuleOk<TurnResolution>) {
    throw ArgumentError.value(cards, 'cards', 'Rejected by the rules: $result');
  }

  final before = session.match!.round.hands;
  final round = result.value.session.match!.round;
  final nextSeat = round.activeSeatIndex;
  // Seats between the player and the next active one were passed over; when
  // the turn comes back to the player that is every opponent.
  final firstPlaying = nextSeat == 0 ? seatCount : nextSeat;
  return [
    for (var seat = 0; seat < seatCount; seat += 1)
      SeatOutcome(
        seatIndex: seat,
        drawnCards: seat == 0
            ? 0
            : round.hands[seat]!.length - before[seat]!.length,
        isSkipped: seat > 0 && seat < firstPlaying,
        playsNext: seat == nextSeat,
      ),
  ];
}

/// A running match in which seat `0` holds [cards] plus one spare card and the
/// discard pile accepts the first of them.
TableSessionState _exampleSession({
  required int seatCount,
  required List<PlayingCard> cards,
}) {
  final spare = [
    for (final card in createStandard36Deck())
      if (!cards.contains(card)) card,
  ];
  // Another rank, so the opening card never counts towards a Bridge.
  final opening = spare.firstWhere(
    (card) => card.suit == cards.first.suit && card.rank != cards.first.rank,
  );
  spare.remove(opening);

  final hands = <int, List<PlayingCard>>{
    0: [...cards, spare.removeLast()],
    for (var seat = 1; seat < seatCount; seat += 1)
      seat: [for (var i = 0; i < cardsPerHand; i += 1) spare.removeLast()],
  };
  final seats = [
    for (var seat = 0; seat < seatCount; seat += 1)
      PlayerSeat(seatIndex: seat, userId: '$seat', displayName: '$seat'),
  ];
  final scores = {for (var seat = 0; seat < seatCount; seat += 1) seat: 0};

  return TableSessionState(
    tableId: 'guide',
    hostUserId: '0',
    status: TableSessionStatus.playing,
    seats: seats,
    tableLosses: scores,
    match: MatchState(
      matchNumber: 1,
      status: MatchStatus.inProgress,
      matchScores: scores,
      winnerSeatIndex: null,
      loserSeatIndices: const [],
      round: RoundState(
        roundNumber: 1,
        drawDeck: spare,
        discardPile: [opening],
        activeSuit: opening.suit,
        topRank: opening.rank,
        consecutiveSameRankCount: 1,
        hands: hands,
        activeSeatIndex: 0,
        hasDrawnThisTurn: false,
        uncoveredSixPending: false,
        lastActorSeatIndex: null,
      ),
    ),
  );
}
