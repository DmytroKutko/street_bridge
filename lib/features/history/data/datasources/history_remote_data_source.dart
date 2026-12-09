import 'package:street_bridge/core/network/supabase_edge_client.dart';
import 'package:street_bridge/features/history/data/dtos/match_history_dto.dart';

/// Authenticated Edge Function wrapper reading completed (`±125`) matches from
/// `GET /functions/v1/profiles/history`.
abstract interface class HistoryRemoteDataSource {
  Future<List<MatchHistoryDto>> fetchMatchHistory({int limit = 50});
}

final class HistoryRemoteDataSourceImpl implements HistoryRemoteDataSource {
  const HistoryRemoteDataSourceImpl(this._edgeClient);

  final SupabaseEdgeClient _edgeClient;

  @override
  Future<List<MatchHistoryDto>> fetchMatchHistory({int limit = 50}) async {
    final response = await _edgeClient.get(
      '/profiles/history',
      queryParameters: <String, String>{'limit': '$limit'},
    );

    final rawItems = response.data['items'];
    if (rawItems is! List<dynamic>) {
      return const <MatchHistoryDto>[];
    }

    return rawItems
        .whereType<Map<dynamic, dynamic>>()
        .map(
          (item) => MatchHistoryDto.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }
}
