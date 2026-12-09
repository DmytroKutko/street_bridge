import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/core/storage/app_database.dart';
import 'package:street_bridge/core/storage/preference_keys.dart';
import 'package:street_bridge/core/storage/reactive_preferences.dart';
import 'package:street_bridge/features/history/data/datasources/history_local_data_source.dart';
import 'package:street_bridge/features/history/domain/entities/match_history_record.dart';

class _FakeReactivePreferences implements ReactivePreferences {
  final Map<String, Object?> _values = <String, Object?>{};
  final StreamController<String> _changes =
      StreamController<String>.broadcast();

  @override
  T get<T>(PreferenceKey<T> key) {
    final raw = _values[key.name];
    return raw is T ? raw : key.defaultValue;
  }

  @override
  Future<void> put<T>(PreferenceKey<T> key, T value) async {
    _values[key.name] = value;
    _changes.add(key.name);
  }

  @override
  Future<void> delete<T>(PreferenceKey<T> key) async {
    _values.remove(key.name);
    _changes.add(key.name);
  }

  @override
  Stream<T> watch<T>(PreferenceKey<T> key) async* {
    yield get(key);
    await for (final changed in _changes.stream) {
      if (changed == key.name) {
        yield get(key);
      }
    }
  }

  @override
  Future<void> dispose() => _changes.close();
}

void main() {
  late AppDatabase database;
  late _FakeReactivePreferences preferences;

  final olderRecord = MatchHistoryRecord(
    id: 'rec-1',
    tableId: 'table-1',
    matchId: 'match-1',
    matchNumber: 1,
    endReason: 'score_over_limit',
    finishedAt: DateTime.utc(2026, 12, 8, 17),
    players: const [
      MatchHistoryPlayerSummary(
        seatIndex: 0,
        userId: 'uid-1',
        displayName: 'Guest_1001',
        finalMatchScore: 40,
        tableLossesAfter: 0,
        isWinner: true,
        isLoser: false,
      ),
      MatchHistoryPlayerSummary(
        seatIndex: 1,
        userId: 'uid-2',
        displayName: 'Guest_2002',
        finalMatchScore: 135,
        tableLossesAfter: 1,
        isWinner: false,
        isLoser: true,
      ),
    ],
  );

  final newerRecord = MatchHistoryRecord(
    id: 'rec-2',
    tableId: 'table-1',
    matchId: 'match-2',
    matchNumber: 2,
    endReason: 'instant_negative_win',
    finishedAt: DateTime.utc(2026, 12, 8, 19),
    players: const [
      MatchHistoryPlayerSummary(
        seatIndex: 0,
        userId: 'uid-1',
        displayName: 'Guest_1001',
        finalMatchScore: -130,
        tableLossesAfter: 0,
        isWinner: true,
        isLoser: false,
      ),
    ],
  );

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    preferences = _FakeReactivePreferences();
  });

  tearDown(() async {
    await database.close();
    await preferences.dispose();
  });

  group('HistoryLocalDataSourceImpl (Native Drift)', () {
    test(
      'should upsert and read match history ordered newest first via Drift',
      () async {
        final dataSource = HistoryLocalDataSourceImpl.forNative(
          database,
          preferences,
        );

        await dataSource.cacheHistory([olderRecord, newerRecord]);
        final cached = await dataSource.getCachedHistory();

        expect(cached, [newerRecord, olderRecord]);

        await dataSource.replaceHistory(const <MatchHistoryRecord>[]);
        expect(await dataSource.getCachedHistory(), isEmpty);
      },
    );
  });

  group('HistoryLocalDataSourceImpl (Web ReactivePreferences)', () {
    test(
      'should merge and sort match history in webHistoryCache preference',
      () async {
        final dataSource = HistoryLocalDataSourceImpl.forWeb(preferences);

        await dataSource.cacheHistory([olderRecord]);
        await dataSource.cacheHistory([newerRecord]);
        final cached = await dataSource.getCachedHistory();

        expect(cached, [newerRecord, olderRecord]);

        await dataSource.replaceHistory(const <MatchHistoryRecord>[]);
        expect(await dataSource.getCachedHistory(), isEmpty);
      },
    );
  });
}
