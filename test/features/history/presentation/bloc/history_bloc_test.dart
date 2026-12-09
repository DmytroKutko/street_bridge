import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/history/domain/entities/match_history_record.dart';
import 'package:street_bridge/features/history/domain/usecases/get_match_history_use_case.dart';
import 'package:street_bridge/features/history/presentation/bloc/history_bloc.dart';
import 'package:street_bridge/features/history/presentation/bloc/history_event.dart';
import 'package:street_bridge/features/history/presentation/bloc/history_state.dart';

class _MockGetMatchHistoryUseCase extends Mock
    implements GetMatchHistoryUseCase;

void main() {
  late _MockGetMatchHistoryUseCase getMatchHistory;

  final firstRecord = MatchHistoryRecord(
    id: 'hist-1',
    tableId: 'table-1',
    matchId: 'match-1',
    matchNumber: 1,
    endReason: 'score_over_limit',
    finishedAt: DateTime.utc(2026, 12, 8, 17),
    players: const [],
  );

  final secondRecord = MatchHistoryRecord(
    id: 'hist-2',
    tableId: 'table-1',
    matchId: 'match-2',
    matchNumber: 2,
    endReason: 'instant_negative_win',
    finishedAt: DateTime.utc(2026, 12, 8, 19),
    players: const [],
  );

  setUpAll(() {
    registerFallbackValue(const NoParams());
  });

  setUp(() {
    getMatchHistory = _MockGetMatchHistoryUseCase();
  });

  group('HistoryBloc', () {
    blocTest<HistoryBloc, HistoryState>(
      'should emit loading then success when HistoryLoaded succeeds',
      build: () {
        when(() => getMatchHistory(any()))
            .thenAnswer((_) async => Right([firstRecord]));
        return HistoryBloc(getMatchHistory);
      },
      act: (bloc) => bloc.add(const HistoryLoaded()),
      expect: () => [
        const HistoryState(status: HistoryStatus.loading),
        HistoryState(status: HistoryStatus.success, records: [firstRecord]),
      ],
    );

    blocTest<HistoryBloc, HistoryState>(
      'should clear stale failure before loading on HistoryRefreshed',
      build: () {
        when(() => getMatchHistory(any()))
            .thenAnswer((_) async => Right([secondRecord]));
        return HistoryBloc(getMatchHistory);
      },
      seed: () => const HistoryState(
        status: HistoryStatus.failure,
        failure: NetworkFailure('Offline'),
      ),
      act: (bloc) => bloc.add(const HistoryRefreshed()),
      expect: () => [
        const HistoryState(status: HistoryStatus.loading),
        HistoryState(status: HistoryStatus.success, records: [secondRecord]),
      ],
    );

    blocTest<HistoryBloc, HistoryState>(
      'should emit only latest refresh result when superseded (restartable)',
      build: () {
        final slowFirst =
            Completer<Either<Failure, List<MatchHistoryRecord>>>();
        var calls = 0;
        when(() => getMatchHistory(any())).thenAnswer((_) {
          calls += 1;
          if (calls == 1) {
            return slowFirst.future;
          }
          return Future<Either<Failure, List<MatchHistoryRecord>>>.delayed(
            const Duration(milliseconds: 10),
            () {
              if (!slowFirst.isCompleted) {
                slowFirst.complete(Right([firstRecord]));
              }
              return Right([secondRecord]);
            },
          );
        });
        return HistoryBloc(getMatchHistory);
      },
      act: (bloc) async {
        bloc.add(const HistoryRefreshed());
        await Future<void>.delayed(const Duration(milliseconds: 5));
        bloc.add(const HistoryRefreshed());
      },
      wait: const Duration(milliseconds: 40),
      expect: () => [
        const HistoryState(status: HistoryStatus.loading),
        HistoryState(status: HistoryStatus.success, records: [secondRecord]),
      ],
    );
  });
}
