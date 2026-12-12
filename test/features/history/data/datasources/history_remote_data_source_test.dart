import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/error/exceptions.dart';
import 'package:street_bridge/core/network/supabase_edge_client.dart';
import 'package:street_bridge/features/history/data/datasources/history_remote_data_source.dart';

class _MockSupabaseEdgeClient extends Mock implements SupabaseEdgeClient;

void main() {
  late _MockSupabaseEdgeClient edgeClient;
  late HistoryRemoteDataSourceImpl dataSource;

  setUp(() {
    edgeClient = _MockSupabaseEdgeClient();
    dataSource = HistoryRemoteDataSourceImpl(edgeClient);
  });

  group('HistoryRemoteDataSourceImpl', () {
    test(
      'should fetch and parse match history items from /profiles/history',
      () async {
        when(
          () => edgeClient.get(
            '/profiles/history',
            queryParameters: const <String, String>{'limit': '25'},
          ),
        ).thenAnswer(
          (_) async => EdgeResponse(
            serverTime: DateTime.utc(2026, 12, 9, 12),
            data: <String, dynamic>{
              'items': <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': 'hist-1',
                  'table_id': 'table-1',
                  'match_id': 'match-1',
                  'finished_at': '2026-12-09T11:00:00.000Z',
                  'summary': <String, dynamic>{
                    'match_number': 2,
                    'end_reason': 'score_over_limit',
                    'players': <Map<String, dynamic>>[
                      <String, dynamic>{
                        'seat_index': 0,
                        'user_id': 'uid-1',
                        'display_name': 'Guest_1111',
                        'final_match_score': 35,
                        'table_losses_after': 0,
                        'is_winner': true,
                        'is_loser': false,
                      },
                      <String, dynamic>{
                        'seat_index': 1,
                        'user_id': 'uid-2',
                        'display_name': 'Guest_2222',
                        'final_match_score': 140,
                        'table_losses_after': 1,
                        'is_winner': false,
                        'is_loser': true,
                      },
                    ],
                  },
                },
              ],
            },
          ),
        );

        final result = await dataSource.fetchMatchHistory(limit: 25);

        expect(result, hasLength(1));
        expect(result.first.id, 'hist-1');
        expect(result.first.summary.matchNumber, 2);
        expect(result.first.summary.players, hasLength(2));
        expect(result.first.summary.players.first.displayName, 'Guest_1111');
      },
    );

    test('should return empty list when items array is empty', () async {
      when(
        () => edgeClient.get(
          '/profiles/history',
          queryParameters: const <String, String>{'limit': '50'},
        ),
      ).thenAnswer(
        (_) async => EdgeResponse(
          serverTime: DateTime.utc(2026, 12, 9, 12),
          data: const <String, dynamic>{'items': <dynamic>[]},
        ),
      );

      final result = await dataSource.fetchMatchHistory();

      expect(result, isEmpty);
    });

    test('should propagate edge client exceptions', () async {
      when(
        () => edgeClient.get(
          '/profiles/history',
          queryParameters: const <String, String>{'limit': '50'},
        ),
      ).thenThrow(const NetworkException('Offline'));

      expect(
        () => dataSource.fetchMatchHistory(),
        throwsA(isA<NetworkException>()),
      );
    });
  });
}
