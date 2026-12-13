import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/features/game/domain/rules/legal_turn_finder.dart';
import 'package:street_bridge/features/game/domain/rules/rules_types.dart';

PlayingCard _card(CardRank rank, CardSuit suit) =>
    PlayingCard(suit: suit, rank: rank);

bool _hasTurn(
  List<PlayingCard> hand, {
  CardSuit activeSuit = CardSuit.hearts,
  CardRank topRank = CardRank.nine,
  int consecutiveSameRankCount = 1,
  bool uncoveredSixPending = false,
  int seatCount = 2,
}) => hasAnyLegalTurnForView(
  seatCount: seatCount,
  activeSuit: activeSuit,
  topRank: topRank,
  consecutiveSameRankCount: consecutiveSameRankCount,
  hand: hand,
  uncoveredSixPending: uncoveredSixPending,
);

SanitizedPlayerView _view({
  required List<PlayingCard> hand,
  CardSuit? activeSuit = CardSuit.hearts,
  CardRank? topRank = CardRank.nine,
  int seatCount = 2,
}) => SanitizedPlayerView(
  tableId: 't-1',
  hostUserId: 'uid-0',
  status: TableSessionStatus.playing,
  viewerSeatIndex: 0,
  matchNumber: 1,
  matchStatus: MatchStatus.inProgress,
  roundNumber: 1,
  hand: hand,
  players: [
    for (var i = 0; i < seatCount; i += 1)
      SanitizedSeatSummary(
        seatIndex: i,
        userId: 'uid-$i',
        displayName: 'Guest_${1000 + i}',
        cardCount: i == 0 ? hand.length : 5,
      ),
  ],
  drawDeckCount: 10,
  topDiscardCard: topRank != null && activeSuit != null
      ? _card(topRank, activeSuit)
      : null,
  activeSuit: activeSuit,
  topRank: topRank,
  consecutiveSameRankCount: 1,
  matchScores: const {0: 0, 1: 0},
  tableLosses: const {0: 0, 1: 0},
  activeSeatIndex: 0,
  hasDrawnThisTurn: false,
  uncoveredSixPending: false,
  winnerSeatIndex: null,
  loserSeatIndices: const [],
);

void main() {
  group('hasAnyLegalTurnForView', () {
    test('should return true when a single card matches the active suit', () {
      expect(
        _hasTurn([
          _card(CardRank.king, CardSuit.hearts),
          _card(CardRank.ten, CardSuit.spades),
        ]),
        isTrue,
      );
    });

    test('should return true when a single card matches the top rank', () {
      expect(_hasTurn([_card(CardRank.nine, CardSuit.clubs)]), isTrue);
    });

    test('should return true when only a Jack is playable', () {
      expect(_hasTurn([_card(CardRank.jack, CardSuit.clubs)]), isTrue);
    });

    test('should return false when no card matches suit, rank or Jack', () {
      expect(
        _hasTurn([
          _card(CardRank.king, CardSuit.spades),
          _card(CardRank.ten, CardSuit.clubs),
          _card(CardRank.ace, CardSuit.diamonds),
        ]),
        isFalse,
      );
    });

    test('should return false when the hand is empty', () {
      expect(_hasTurn(const []), isFalse);
    });

    test('should return false when only an uncoverable 6 matches', () {
      expect(
        _hasTurn([
          _card(CardRank.six, CardSuit.hearts),
          _card(CardRank.king, CardSuit.spades),
        ]),
        isFalse,
      );
    });

    test('should return false when a chain of 6s cannot be covered', () {
      expect(
        _hasTurn([
          _card(CardRank.six, CardSuit.hearts),
          _card(CardRank.six, CardSuit.spades),
          _card(CardRank.king, CardSuit.clubs),
        ]),
        isFalse,
      );
    });

    test('should return true when a 6 is covered by a same-suit card', () {
      expect(
        _hasTurn(
          [
            _card(CardRank.six, CardSuit.hearts),
            _card(CardRank.king, CardSuit.hearts),
          ],
          activeSuit: CardSuit.spades,
          topRank: CardRank.six,
        ),
        isTrue,
      );
    });

    test('should return true when a 6 is covered by a Jack', () {
      // A Jack is legal on its own as well; either path must yield a turn.
      expect(
        _hasTurn([
          _card(CardRank.six, CardSuit.hearts),
          _card(CardRank.jack, CardSuit.clubs),
        ]),
        isTrue,
      );
    });

    test('should return true when a 6 chain ends on a coverable suit', () {
      expect(
        _hasTurn([
          _card(CardRank.six, CardSuit.hearts),
          _card(CardRank.six, CardSuit.spades),
          _card(CardRank.queen, CardSuit.spades),
        ]),
        isTrue,
      );
    });

    test('should return true when four 6s trigger Bridge', () {
      expect(
        _hasTurn([
          _card(CardRank.six, CardSuit.hearts),
          _card(CardRank.six, CardSuit.spades),
          _card(CardRank.six, CardSuit.clubs),
          _card(CardRank.six, CardSuit.diamonds),
        ]),
        isTrue,
      );
    });

    group('with an uncovered 6 pending', () {
      test('should return true when a same-suit card covers it', () {
        expect(
          _hasTurn(
            [_card(CardRank.ace, CardSuit.diamonds)],
            activeSuit: CardSuit.diamonds,
            topRank: CardRank.six,
            uncoveredSixPending: true,
          ),
          isTrue,
        );
      });

      test('should return true when a Jack covers it', () {
        expect(
          _hasTurn(
            [_card(CardRank.jack, CardSuit.spades)],
            activeSuit: CardSuit.diamonds,
            topRank: CardRank.six,
            uncoveredSixPending: true,
          ),
          isTrue,
        );
      });

      test('should return false when nothing can cover it', () {
        expect(
          _hasTurn(
            [
              _card(CardRank.ace, CardSuit.spades),
              _card(CardRank.king, CardSuit.clubs),
            ],
            activeSuit: CardSuit.diamonds,
            topRank: CardRank.six,
            uncoveredSixPending: true,
          ),
          isFalse,
        );
      });

      test('should return false when only another uncoverable 6 fits', () {
        expect(
          _hasTurn(
            [
              _card(CardRank.six, CardSuit.clubs),
              _card(CardRank.king, CardSuit.hearts),
            ],
            activeSuit: CardSuit.diamonds,
            topRank: CardRank.six,
            uncoveredSixPending: true,
          ),
          isFalse,
        );
      });

      test('should return true when another 6 is then covered', () {
        expect(
          _hasTurn(
            [
              _card(CardRank.six, CardSuit.clubs),
              _card(CardRank.king, CardSuit.clubs),
            ],
            activeSuit: CardSuit.diamonds,
            topRank: CardRank.six,
            uncoveredSixPending: true,
          ),
          isTrue,
        );
      });
    });

    test('should return false for an unsupported seat count', () {
      expect(
        _hasTurn([_card(CardRank.nine, CardSuit.hearts)], seatCount: 5),
        isFalse,
      );
    });
  });

  group('hasAnyLegalTurn', () {
    test('should read hand and table fields from the sanitized view', () {
      expect(
        hasAnyLegalTurn(_view(hand: [_card(CardRank.ace, CardSuit.hearts)])),
        isTrue,
      );
      expect(
        hasAnyLegalTurn(_view(hand: [_card(CardRank.ace, CardSuit.spades)])),
        isFalse,
      );
    });

    test('should return false when no top card has been revealed yet', () {
      expect(
        hasAnyLegalTurn(
          _view(
            hand: [_card(CardRank.ace, CardSuit.hearts)],
            activeSuit: null,
            topRank: null,
          ),
        ),
        isFalse,
      );
    });
  });
}
