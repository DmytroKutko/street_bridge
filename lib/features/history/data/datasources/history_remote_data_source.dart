import 'package:street_bridge/core/error/exceptions.dart';
import 'package:street_bridge/features/history/data/dtos/match_history_dto.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Thin PostgREST wrapper reading completed matches from `public.match_history`.
abstract interface class HistoryRemoteDataSource {
  Future<List<MatchHistoryDto>> fetchMatchHistory({int limit = 50});
}

final class HistoryRemoteDataSourceImpl implements HistoryRemoteDataSource {
  const HistoryRemoteDataSourceImpl(this._client);

  final SupabaseClient? _client;

  @override
  Future<List<MatchHistoryDto>> fetchMatchHistory({int limit = 50}) async {
    final client = _client;
    if (client == null) {
      return const <MatchHistoryDto>[];
    }

    try {
      final rows = await client
          .from('match_history')
          .select('id, table_id, match_id, summary, finished_at')
          .order('finished_at', ascending: false)
          .limit(limit);

      return rows.map(MatchHistoryDto.fromJson).toList();
    } on PostgrestException catch (error) {
      throw ServerException(
        error.message,
        statusCode: int.tryParse(error.code ?? '') ?? 500,
        code: error.code ?? 'INTERNAL_ERROR',
        cause: error,
      );
    } on Object catch (error) {
      throw NetworkException(
        'Failed to fetch match history from Supabase.',
        cause: error,
      );
    }
  }
}
