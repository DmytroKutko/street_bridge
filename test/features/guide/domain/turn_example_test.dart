import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/features/guide/domain/turn_example.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_cards.dart';

void main() {
  /// `seat: +cards, s = skipped, > = plays next`, e.g. `0> 1:+4s`.
  String play(int seatCount, String cards) =>
      playTurnExample(seatCount: seatCount, cards: guideCards(cards))
          .map((seat) {
            final drawn = seat.drawnCards > 0 ? '+${seat.drawnCards}' : '';
            return '${seat.seatIndex}$drawn${seat.isSkipped ? 's' : ''}'
                '${seat.playsNext ? '>' : ''}';
          })
          .join(' ');

  group('playTurnExample', () {
    const one = '7:spades';
    const two = '7:spades 7:hearts';
    const three = '7:spades 7:hearts 7:clubs';

    test('should give every penalty card of the 7s to the neighbour', () {
      expect(play(2, one), '0> 1+2s');
      expect(play(3, one), '0 1+2s 2>');
      expect(play(4, one), '0 1+2s 2> 3');
      expect(play(3, two), '0> 1+4s 2s');
      expect(play(4, two), '0 1+4s 2s 3>');
      expect(play(4, three), '0> 1+6s 2s 3s');
    });

    test('should never skip the player who made the move', () {
      expect(play(2, two), '0> 1+4s');
      expect(play(2, three), '0> 1+6s');
      expect(play(3, three), '0> 1+6s 2s');
    });

    test('should skip one player per ace without any draw', () {
      expect(play(2, 'A:hearts'), '0> 1s');
      expect(play(4, 'A:hearts'), '0 1s 2> 3');
      expect(play(4, 'A:hearts A:clubs'), '0 1s 2s 3>');
      expect(play(4, 'A:hearts A:clubs A:spades'), '0> 1s 2s 3s');
    });

    test('should let the neighbour play after drawing for 8s', () {
      expect(play(3, '8:diamonds'), '0 1+1> 2');
      expect(play(3, '8:diamonds 8:spades 8:hearts'), '0 1+3> 2');
    });

    test('should hand the turn on after the in-turn loop of the guide', () {
      expect(
        play(3, '7:spades 7:hearts A:hearts A:diamonds 9:diamonds'),
        '0 1+4> 2',
      );
    });

    test('should accept every cover shown for a 6 and reject a bare one', () {
      for (final cards in [
        '6:spades K:spades',
        '6:spades 6:diamonds 10:diamonds',
        '6:spades 9:spades 9:hearts',
      ]) {
        expect(play(3, cards), '0 1> 2', reason: cards);
      }
      expect(() => play(3, '6:spades'), throwsArgumentError);
    });
  });
}
