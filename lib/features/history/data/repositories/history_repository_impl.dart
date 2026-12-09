import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/error_mapper.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/features/history/data/datasources/history_local_data_source.dart';
import 'package:street_bridge/features/history/data/datasources/history_remote_data_source.dart';
import 'package:street_bridge/features/history/domain/entities/match_history_record.dart';
import 'package:street_bridge/features/history/domain/repositories/history_repository.dart';
import 'package:talker_flutter/talker_flutter.dart';

/// Offline-first [HistoryRepository] coordinating authoritative Edge Function
/// history reads with native Drift / Web preferences caching.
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
      final remoteRecords = remoteDtos.map((dto) => dto.toEntity()).toList()
        ..sort((a, b) => b.finishedAt.compareTo(a.finishedAt));

      try {
        await _localDataSource.replaceHistory(remoteRecords);
      } on Object catch (cacheError, stackTrace) {
        _talker.handle(
          cacheError,
          stackTrace,
          '[HistoryRepository] Failed to sync local match history cache',
        );
      }

      return Right(List.unmodifiable(remoteRecords));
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
}
