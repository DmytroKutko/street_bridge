import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_cards.dart';

/// Statements the guide makes in words, checked against the rules engine.
void main() {
  RuleResult<ValidatedTurnSequence> validate(
    String top,
    String move, {
    CardSuit? declaredSuit,
    int sameRankCount = 1,
  }) {
    final topCard = guideCards(top).single;
    final cards = guideCards(move);
    return validateTurnSequenceForView(
      seatCount: 3,
      activeSuit: topCard.suit,
      topRank: topCard.rank,
      consecutiveSameRankCount: sameRankCount,
      hand: cards,
      draftCards: cards,
      declaredSuit: declaredSuit,
    );
  }

  test('should match the "Your turn" figure', () {
    final top = guideCards('9:hearts').single;
    final playable = getSelectableNextCardsForView(
      seatCount: 3,
      activeSuit: top.suit,
      topRank: top.rank,
      consecutiveSameRankCount: 1,
      hand: guideCards('9:clubs K:hearts J:spades 8:spades'),
      draftCards: const [],
    );
    expect(playable, guideCards('9:clubs K:hearts J:spades'));
    expect(validate('9:hearts', 'K:hearts K:spades').isOk, isTrue);
  });

  test('should cover a 6 with a jack of any suit', () {
    expect(
      validate(
        '9:spades',
        '6:spades J:hearts',
        declaredSuit: CardSuit.clubs,
      ).isOk,
      isTrue,
    );
  });

  test('should accept four 6s without cover as a Bridge', () {
    const sixes = '6:spades 6:hearts 6:diamonds 6:clubs';
    final result = validate('9:spades', sixes);
    expect(result.isOk, isTrue);
    expect(
      (result as RuleOk<ValidatedTurnSequence>).value.progress.bridgeTriggered,
      isTrue,
    );
  });

  test('should count the opening card towards a Bridge', () {
    final result = validate('Q:spades', 'Q:hearts Q:diamonds Q:clubs');
    expect(
      (result as RuleOk<ValidatedTurnSequence>).value.progress.bridgeTriggered,
      isTrue,
    );
  });

  group('drawing and finishing', () {
    TableSessionState session(String hand) {
      final started = startFirstMatch(
        (createTableSession(
          tableId: 't',
          hostUserId: '0',
          seats: const [
            PlayerSeat(seatIndex: 0, userId: '0', displayName: '0'),
            PlayerSeat(seatIndex: 1, userId: '1', displayName: '1'),
          ],
        ) as RuleOk<TableSessionState>).value,
        seed: 1,
      );
      final value = (started as RuleOk<TableSessionState>).value;
      final match = value.match!;
      final cards = guideCards(hand);
      return value.copyWith(
        match: match.copyWith(
          round: match.round.copyWith(
            hands: {0: cards, 1: guideCards('6:clubs')},
            drawDeck: guideCards('A:hearts A:clubs K:clubs K:diamonds'),
            activeSuit: cards.first.suit,
            topRank: CardRank.nine,
          ),
        ),
      );
    }

    test('should refuse to pass before one card is drawn', () {
      final result = applyPassTurn(session('7:spades 8:spades'), 0);
      expect(
        (result as RuleErr<TurnResolution>).code,
        RuleErrorCode.mustDrawBeforePass,
      );
    });

    test('should charge the neighbour for a finishing 7', () {
      final result = applyTurn(
        session('7:spades'),
        0,
        PlayTurnCommand(cards: guideCards('7:spades')),
        createSeededPrng(1),
      );
      final match = (result as RuleOk<TurnResolution>).value.session.match!;
      expect(match.lastRoundEnd, isNotNull);
      expect(match.matchScores, {0: 0, 1: 30});
    });
  });

  test('should price the examples and the 125 line as the guide says', () {
    expect(handPoints(guideCards('K:spades A:hearts 7:clubs J:diamonds')), 45);
    RoundScoringResult score(int start, String hand, {int jacks = 0}) =>
        scoreRound(
          matchScores: {0: start, 1: 0},
          hands: {0: hand.isEmpty ? const [] : guideCards(hand), 1: const []},
          finishedBySeatIndex: jacks > 0 ? 0 : 1,
          trailingJackCount: jacks,
        );

    expect(score(0, '', jacks: 2).updatedMatchScores[0], -40);
    expect(score(115, 'K:spades').updatedMatchScores[0], 0);
    expect(score(120, 'K:spades').loserSeatIndices, [0]);
    expect(score(-105, '', jacks: 1).matchEnded, isFalse);
    expect(score(-106, '', jacks: 1).winnerSeatIndex, 0);
    expect(score(-106, '', jacks: 1).loserSeatIndices, [1]);
  });
}
