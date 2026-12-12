import 'package:fpdart/fpdart.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/features/history/domain/entities/match_history_record.dart';

/// Provides offline-first access to completed (`±125`) match history records.
abstract interface class HistoryRepository {
  /// Fetches completed match history from Supabase, caches locally, and falls
  /// back to local cache when offline or when remote retrieval fails.
  Future<Either<Failure, List<MatchHistoryRecord>>> getMatchHistory();
}
