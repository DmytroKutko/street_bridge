import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';

PlayingCard _card(CardRank rank, CardSuit suit) =>
    PlayingCard(suit: suit, rank: rank);

/// Seat 0 holds only `9♦` on a `10♦` top card: playing it empties the hand.
TableSessionState _sessionAboutToEnd() {
  final seats = [
    for (var i = 0; i < 3; i++)
      PlayerSeat(seatIndex: i, userId: 'uid-$i', displayName: 'Guest_000$i'),
  ];
  return TableSessionState(
    tableId: 'table-test',
    hostUserId: 'uid-0',
    status: TableSessionStatus.playing,
    seats: seats,
    tableLosses: const {0: 0, 1: 0, 2: 0},
    match: MatchState(
      matchNumber: 1,
      status: MatchStatus.inProgress,
      matchScores: const {0: 0, 1: 0, 2: 0},
      winnerSeatIndex: null,
      loserSeatIndices: const [],
      round: RoundState(
        roundNumber: 3,
        drawDeck: [
          _card(CardRank.six, CardSuit.spades),
          _card(CardRank.seven, CardSuit.spades),
        ],
        discardPile: [_card(CardRank.ten, CardSuit.diamonds)],
        activeSuit: CardSuit.diamonds,
        topRank: CardRank.ten,
        consecutiveSameRankCount: 1,
        hands: {
          0: [_card(CardRank.nine, CardSuit.diamonds)],
          1: [
            _card(CardRank.ace, CardSuit.hearts),
            _card(CardRank.king, CardSuit.spades),
          ],
          2: [_card(CardRank.ten, CardSuit.clubs)],
        },
        activeSeatIndex: 0,
        hasDrawnThisTurn: false,
        uncoveredSixPending: false,
        lastActorSeatIndex: null,
      ),
    ),
  );
}

TableSessionState _endRound() {
  final res = applyTurn(
    _sessionAboutToEnd(),
    0,
    PlayTurnCommand(cards: [_card(CardRank.nine, CardSuit.diamonds)]),
    createSeededPrng(1),
  );
  return (res as RuleOk<TurnResolution>).value.session;
}

void main() {
  group('round continue gate (parity with round_continue_test.ts)', () {
    test('round end waits for confirmations and reveals remaining hands', () {
      final ended = _endRound();
      final match = ended.match!;
      expect(match.round.roundNumber, 3);
      expect(match.roundContinue?.nextRoundLeadSeat, 0);
      expect(match.lastRoundEnd?.finisherLastMove, [
        _card(CardRank.nine, CardSuit.diamonds),
      ]);
      expect(match.lastRoundEnd?.finalHands[1], hasLength(2));

      final view =
          (sanitizeViewForPlayer(ended, 2) as RuleOk).value
              as SanitizedPlayerView;
      expect(view.activeSeatIndex, isNull);
      expect(view.isAwaitingRoundContinue, isTrue);
      expect(view.roundEnd?.finalHands[1], hasLength(2));

      final blocked = applyDrawCard(ended, 0, createSeededPrng(2));
      expect((blocked as RuleErr).code, RuleErrorCode.roundAwaitingContinue);
    });

    test('confirmations are idempotent and deal once all seats confirm', () {
      var session = _endRound();
      final first = confirmRoundContinue(session, 1, createSeededPrng(3));
      final firstValue = (first as RuleOk<TurnResolution>).value;
      expect(firstValue.events, [
        const RoundContinueUpdatedEvent(
          roundNumber: 3,
          confirmedSeatIndices: [1],
          pendingSeatIndices: [0, 2],
          autoConfirmedSeatIndices: [],
        ),
      ]);
      session = firstValue.session;

      final again = confirmRoundContinue(session, 1, createSeededPrng(3));
      expect((again as RuleOk<TurnResolution>).value.events, isEmpty);

      for (final seat in [0, 2]) {
        session = (confirmRoundContinue(
          session,
          seat,
          createSeededPrng(3),
        ) as RuleOk<TurnResolution>).value.session;
      }
      final dealt = session.match!;
      expect(dealt.round.roundNumber, 4);
      expect(dealt.round.activeSeatIndex, 0);
      expect(dealt.roundContinue, isNull);
      for (final seat in session.seats) {
        expect(dealt.round.hands[seat.seatIndex], hasLength(5));
      }
    });

    test('AFK auto-confirm deals immediately', () {
      final res = confirmRoundContinue(
        _endRound(),
        2,
        createSeededPrng(4),
        autoConfirmAll: true,
      );
      final value = (res as RuleOk<TurnResolution>).value;
      final update = value.events.first as RoundContinueUpdatedEvent;
      expect(update.autoConfirmedSeatIndices, [0, 1]);
      expect(value.session.match!.round.roundNumber, 4);
    });

    test('continue is rejected when no round is waiting', () {
      final res = confirmRoundContinue(
        _sessionAboutToEnd(),
        0,
        createSeededPrng(6),
      );
      expect((res as RuleErr).code, RuleErrorCode.roundNotAwaitingContinue);
    });
  });
}
