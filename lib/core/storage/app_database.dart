import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Offline cache of completed (`±125`) Street Bridge match history records.
class CachedMatchHistory extends Table {
  TextColumn get id => text()();
  TextColumn get tableId => text()();
  TextColumn get matchId => text()();
  IntColumn get matchNumber => integer()();
  TextColumn get endReason => text()();
  TextColumn get playersJson => text()();
  DateTimeColumn get finishedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Drift relational database for offline-first native storage & tests.
@DriftDatabase(tables: [CachedMatchHistory])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'street_bridge_db'));

  @override
  int get schemaVersion => 1;

  Future<List<CachedMatchHistoryData>> getAllMatchHistory() {
    return (select(
      cachedMatchHistory,
    )..orderBy([(t) => OrderingTerm.desc(t.finishedAt)])).get();
  }

  Future<void> upsertMatchHistory(
    List<CachedMatchHistoryCompanion> entries,
  ) async {
    await batch((b) {
      b.insertAllOnConflictUpdate(cachedMatchHistory, entries);
    });
  }

  Future<void> replaceMatchHistory(
    List<CachedMatchHistoryCompanion> entries,
  ) async {
    await transaction(() async {
      await delete(cachedMatchHistory).go();
      if (entries.isNotEmpty) {
        await batch((b) {
          b.insertAllOnConflictUpdate(cachedMatchHistory, entries);
        });
      }
    });
  }
}
