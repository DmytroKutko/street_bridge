import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/error/exceptions.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/features/history/data/datasources/history_local_data_source.dart';
import 'package:street_bridge/features/history/data/datasources/history_remote_data_source.dart';
import 'package:street_bridge/features/history/data/dtos/match_history_dto.dart';
import 'package:street_bridge/features/history/data/repositories/history_repository_impl.dart';
import 'package:street_bridge/features/history/domain/entities/match_history_record.dart';
import 'package:talker_flutter/talker_flutter.dart';

class _MockHistoryRemoteDataSource extends Mock
    implements HistoryRemoteDataSource;

class _MockHistoryLocalDataSource extends Mock
    implements HistoryLocalDataSource;

void main() {
  late _MockHistoryRemoteDataSource remoteDataSource;
  late _MockHistoryLocalDataSource localDataSource;
  late Talker talker;
  late HistoryRepositoryImpl repository;

  final record = MatchHistoryRecord(
    id: 'hist-1',
    tableId: 'table-1',
    matchId: 'match-1',
    matchNumber: 1,
    endReason: 'score_over_limit',
    finishedAt: DateTime.utc(2026, 12, 8, 18),
    players: const [
      MatchHistoryPlayerSummary(
        seatIndex: 0,
        userId: 'uid-1',
        displayName: 'Guest_1111',
        finalMatchScore: 55,
        tableLossesAfter: 0,
        isWinner: true,
        isLoser: false,
      ),
    ],
  );

  setUp(() {
    remoteDataSource = _MockHistoryRemoteDataSource();
    localDataSource = _MockHistoryLocalDataSource();
    talker = Talker(settings: TalkerSettings(useConsoleLogs: false));
    repository = HistoryRepositoryImpl(
      remoteDataSource,
      localDataSource,
      talker,
    );
  });

  group('HistoryRepositoryImpl', () {
    test('should fetch remote history, replace local cache, and return remote records', () async {
      when(() => remoteDataSource.fetchMatchHistory())
          .thenAnswer((_) async => [MatchHistoryDto.fromEntity(record)]);
      when(() => localDataSource.replaceHistory(any()))
          .thenAnswer((_) async {});

      final result = await repository.getMatchHistory();

      expect(result.isRight(), isTrue);
      expect(result.getOrElse((_) => const []), [record]);
      verify(() => localDataSource.replaceHistory([record])).called(1);
      verifyNever(() => localDataSource.getCachedHistory());
    });

    test('should clear stale local cache and return empty list when remote history is empty', () async {
      when(() => remoteDataSource.fetchMatchHistory())
          .thenAnswer((_) async => const <MatchHistoryDto>[]);
      when(() => localDataSource.replaceHistory(any()))
          .thenAnswer((_) async {});

      final result = await repository.getMatchHistory();

      expect(result.isRight(), isTrue);
      expect(result.getOrElse((_) => [record]), isEmpty);
      verify(() => localDataSource.replaceHistory(const [])).called(1);
    });

    test('should fall back to local cache when remote fetch throws NetworkException', () async {
      when(() => remoteDataSource.fetchMatchHistory())
          .thenThrow(const NetworkException('Offline'));
      when(() => localDataSource.getCachedHistory())
          .thenAnswer((_) async => [record]);

      final result = await repository.getMatchHistory();

      expect(result.isRight(), isTrue);
      expect(result.getOrElse((_) => const []), [record]);
    });

    test(
      'should return NetworkFailure when remote fails and local cache is empty',
      () async {
        when(() => remoteDataSource.fetchMatchHistory())
            .thenThrow(const NetworkException('Offline'));
        when(() => localDataSource.getCachedHistory())
            .thenAnswer((_) async => const <MatchHistoryRecord>[]);

        final result = await repository.getMatchHistory();

        expect(
          result,
          const Left<Failure, List<MatchHistoryRecord>>(
            NetworkFailure('Offline'),
          ),
        );
      },
    );
  });
}
