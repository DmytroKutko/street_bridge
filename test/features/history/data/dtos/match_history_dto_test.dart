import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/features/history/data/dtos/match_history_dto.dart';
import 'package:street_bridge/features/history/domain/entities/match_history_record.dart';

void main() {
  group('MatchHistoryDto', () {
    final sampleSummary = <String, dynamic>{
      'match_number': 2,
      'end_reason': 'instant_negative_win',
      'with_bots': false,
      'players': [
        <String, dynamic>{
          'seat_index': 0,
          'user_id': 'uid-a',
          'display_name': 'Guest_1111',
          'final_match_score': -140,
          'table_losses_after': 0,
          'is_winner': true,
          'is_loser': false,
          'is_bot': false,
        },
        <String, dynamic>{
          'seat_index': 1,
          'user_id': 'uid-b',
          'display_name': 'Guest_2222',
          'final_match_score': 65,
          'table_losses_after': 1,
          'is_winner': false,
          'is_loser': true,
          'is_bot': false,
        },
      ],
    };

    test('should parse Supabase summary column and round-trip to entity', () {
      final json = <String, dynamic>{
        'id': 'hist-1',
        'table_id': 'table-1',
        'match_id': 'match-1',
        'summary': sampleSummary,
        'finished_at': '2026-12-08T19:30:00.000Z',
      };

      final dto = MatchHistoryDto.fromJson(json);
      final entity = dto.toEntity();

      expect(
        entity,
        MatchHistoryRecord(
          id: 'hist-1',
          tableId: 'table-1',
          matchId: 'match-1',
          matchNumber: 2,
          endReason: 'instant_negative_win',
          finishedAt: DateTime.utc(2026, 12, 8, 19, 30),
          players: const [
            MatchHistoryPlayerSummary(
              seatIndex: 0,
              userId: 'uid-a',
              displayName: 'Guest_1111',
              finalMatchScore: -140,
              tableLossesAfter: 0,
              isWinner: true,
              isLoser: false,
            ),
            MatchHistoryPlayerSummary(
              seatIndex: 1,
              userId: 'uid-b',
              displayName: 'Guest_2222',
              finalMatchScore: 65,
              tableLossesAfter: 1,
              isWinner: false,
              isLoser: true,
            ),
          ],
        ),
      );
      expect(entity.isInstantNegativeWin, isTrue);

      final reEncoded = MatchHistoryDto.fromEntity(entity).toJson();
      expect(reEncoded, json);
    });

    test('should also accept summary_json key and null match_id cleanly', () {
      final json = <String, dynamic>{
        'id': 'hist-2',
        'table_id': 'table-2',
        'match_id': null,
        'summary_json': sampleSummary,
        'finished_at': '2026-12-08T20:00:00.000Z',
      };

      final entity = MatchHistoryDto.fromJson(json).toEntity();

      expect(entity.id, 'hist-2');
      expect(entity.matchId, isEmpty);
      expect(entity.matchNumber, 2);
      expect(entity.players, hasLength(2));
    });
  });
}
