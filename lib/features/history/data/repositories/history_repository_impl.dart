import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/error_mapper.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/features/history/data/datasources/history_local_data_source.dart';
import 'package:street_bridge/features/history/data/datasources/history_remote_data_source.dart';
import 'package:street_bridge/features/history/domain/entities/match_history_record.dart';
import 'package:street_bridge/features/history/domain/repositories/history_repository.dart';
import 'package:talker_flutter/talker_flutter.dart';

/// Offline-first [HistoryRepository] coordinating remote Supabase reads with
/// native Drift / Web preferences caching.
@LazySingleton(as: HistoryRepository)
final class HistoryRepositoryImpl implements HistoryRepository {
  const HistoryRepositoryImpl(
    this._remoteDataSource,
    this._localDataSource,
    this._talker,
  );

  final HistoryRemoteDataSource _remoteDataSource;
  final HistoryLocalDataSource _localDataSource;
  final Talker _talker;

  @override
  Future<Either<Failure, List<MatchHistoryRecord>>> getMatchHistory() async {
    try {
      final remoteDtos = await _remoteDataSource.fetchMatchHistory();
      final remoteRecords = remoteDtos.map((dto) => dto.toEntity()).toList();
      if (remoteRecords.isNotEmpty) {
        try {
          await _localDataSource.cacheHistory(remoteRecords);
        } on Object catch (cacheError, stackTrace) {
          _talker.handle(
            cacheError,
            stackTrace,
            '[HistoryRepository] Failed to persist match history cache',
          );
        }
      }
      final merged = await _mergeWithLocalCache(remoteRecords);
      return Right(merged);
    } on Object catch (remoteError, stackTrace) {
      _talker.handle(
        remoteError,
        stackTrace,
        '[HistoryRepository] Remote history fetch failed; trying local cache',
      );
      try {
        final cached = await _localDataSource.getCachedHistory();
        if (cached.isNotEmpty) {
          return Right(cached);
        }
      } on Object catch (cacheError, cacheStack) {
        _talker.handle(
          cacheError,
          cacheStack,
          '[HistoryRepository] Local cache fallback failed',
        );
      }
      return Left(mapExceptionToFailure(remoteError));
    }
  }

  Future<List<MatchHistoryRecord>> _mergeWithLocalCache(
    List<MatchHistoryRecord> remoteRecords,
  ) async {
    var localRecords = const <MatchHistoryRecord>[];
    try {
      localRecords = await _localDataSource.getCachedHistory();
    } on Object catch (cacheError, stackTrace) {
      _talker.handle(
        cacheError,
        stackTrace,
        '[HistoryRepository] Failed reading local cache during merge',
      );
    }

    final byId = <String, MatchHistoryRecord>{};
    for (final local in localRecords) {
      byId[local.id] = local;
    }
    for (final remote in remoteRecords) {
      byId[remote.id] = remote;
    }

    final merged = byId.values.toList()
      ..sort((a, b) => b.finishedAt.compareTo(a.finishedAt));
    return List.unmodifiable(merged);
  }
}
