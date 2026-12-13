import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/features/history/data/dtos/match_history_dto.dart';

Map<String, dynamic> _row(Map<String, dynamic> summary) => <String, dynamic>{
  'id': 'hist-1',
  'table_id': 'table-1',
  'match_id': 'match-1',
  'summary': summary,
  'finished_at': '2026-12-08T19:30:00.000Z',
};

Map<String, dynamic> _player(int seat, String userId, {bool? isBot}) =>
    <String, dynamic>{
      'seat_index': seat,
      'user_id': userId,
      'display_name': userId.startsWith('bot:') ? 'Bot_1234' : 'Guest_1111',
      'final_match_score': 130,
      'table_losses_after': 0,
      'is_winner': false,
      'is_loser': false,
      'is_bot': ?isBot,
    };

void main() {
  group('MatchHistoryDto bots', () {
    test('should default with_bots and is_bot to false on legacy rows', () {
      final record = MatchHistoryDto.fromJson(
        _row(<String, dynamic>{
          'match_number': 1,
          'end_reason': 'score_over_limit',
          'players': [_player(0, 'uid-a')],
        }),
      ).toEntity();

      expect(record.withBots, isFalse);
      expect(record.players.single.isBot, isFalse);
    });

    test('should parse with_bots and bot rows, and round-trip them', () {
      final record = MatchHistoryDto.fromJson(
        _row(<String, dynamic>{
          'match_number': 1,
          'end_reason': 'score_over_limit',
          'with_bots': true,
          'players': [
            _player(0, 'uid-a', isBot: false),
            _player(1, 'bot:1234', isBot: true),
          ],
        }),
      ).toEntity();

      expect(record.withBots, isTrue);
      expect(record.players[1].isBot, isTrue);
      expect(record.players[1].userId, 'bot:1234');

      final json = MatchHistoryDto.fromEntity(record).toJson();
      final summary = json['summary'] as Map<String, dynamic>;
      expect(summary['with_bots'], isTrue);
      expect(MatchHistoryDto.fromJson(json).toEntity(), record);
    });
  });
}
