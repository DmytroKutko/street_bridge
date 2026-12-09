// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $CachedMatchHistoryTable extends CachedMatchHistory
    with TableInfo<$CachedMatchHistoryTable, CachedMatchHistoryData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedMatchHistoryTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tableIdMeta = const VerificationMeta(
    'tableId',
  );
  @override
  late final GeneratedColumn<String> tableId = GeneratedColumn<String>(
    'table_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _matchIdMeta = const VerificationMeta(
    'matchId',
  );
  @override
  late final GeneratedColumn<String> matchId = GeneratedColumn<String>(
    'match_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _matchNumberMeta = const VerificationMeta(
    'matchNumber',
  );
  @override
  late final GeneratedColumn<int> matchNumber = GeneratedColumn<int>(
    'match_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endReasonMeta = const VerificationMeta(
    'endReason',
  );
  @override
  late final GeneratedColumn<String> endReason = GeneratedColumn<String>(
    'end_reason',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _playersJsonMeta = const VerificationMeta(
    'playersJson',
  );
  @override
  late final GeneratedColumn<String> playersJson = GeneratedColumn<String>(
    'players_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _finishedAtMeta = const VerificationMeta(
    'finishedAt',
  );
  @override
  late final GeneratedColumn<DateTime> finishedAt = GeneratedColumn<DateTime>(
    'finished_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    tableId,
    matchId,
    matchNumber,
    endReason,
    playersJson,
    finishedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_match_history';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedMatchHistoryData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('table_id')) {
      context.handle(
        _tableIdMeta,
        tableId.isAcceptableOrUnknown(data['table_id']!, _tableIdMeta),
      );
    } else if (isInserting) {
      context.missing(_tableIdMeta);
    }
    if (data.containsKey('match_id')) {
      context.handle(
        _matchIdMeta,
        matchId.isAcceptableOrUnknown(data['match_id']!, _matchIdMeta),
      );
    } else if (isInserting) {
      context.missing(_matchIdMeta);
    }
    if (data.containsKey('match_number')) {
      context.handle(
        _matchNumberMeta,
        matchNumber.isAcceptableOrUnknown(
          data['match_number']!,
          _matchNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_matchNumberMeta);
    }
    if (data.containsKey('end_reason')) {
      context.handle(
        _endReasonMeta,
        endReason.isAcceptableOrUnknown(data['end_reason']!, _endReasonMeta),
      );
    } else if (isInserting) {
      context.missing(_endReasonMeta);
    }
    if (data.containsKey('players_json')) {
      context.handle(
        _playersJsonMeta,
        playersJson.isAcceptableOrUnknown(
          data['players_json']!,
          _playersJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_playersJsonMeta);
    }
    if (data.containsKey('finished_at')) {
      context.handle(
        _finishedAtMeta,
        finishedAt.isAcceptableOrUnknown(data['finished_at']!, _finishedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_finishedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedMatchHistoryData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedMatchHistoryData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      tableId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}table_id'],
      )!,
      matchId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}match_id'],
      )!,
      matchNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}match_number'],
      )!,
      endReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}end_reason'],
      )!,
      playersJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}players_json'],
      )!,
      finishedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}finished_at'],
      )!,
    );
  }

  @override
  $CachedMatchHistoryTable createAlias(String alias) {
    return $CachedMatchHistoryTable(attachedDatabase, alias);
  }
}

class CachedMatchHistoryData extends DataClass
    implements Insertable<CachedMatchHistoryData> {
  final String id;
  final String tableId;
  final String matchId;
  final int matchNumber;
  final String endReason;
  final String playersJson;
  final DateTime finishedAt;
  const CachedMatchHistoryData({
    required this.id,
    required this.tableId,
    required this.matchId,
    required this.matchNumber,
    required this.endReason,
    required this.playersJson,
    required this.finishedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['table_id'] = Variable<String>(tableId);
    map['match_id'] = Variable<String>(matchId);
    map['match_number'] = Variable<int>(matchNumber);
    map['end_reason'] = Variable<String>(endReason);
    map['players_json'] = Variable<String>(playersJson);
    map['finished_at'] = Variable<DateTime>(finishedAt);
    return map;
  }

  CachedMatchHistoryCompanion toCompanion(bool nullToAbsent) {
    return CachedMatchHistoryCompanion(
      id: Value(id),
      tableId: Value(tableId),
      matchId: Value(matchId),
      matchNumber: Value(matchNumber),
      endReason: Value(endReason),
      playersJson: Value(playersJson),
      finishedAt: Value(finishedAt),
    );
  }

  factory CachedMatchHistoryData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedMatchHistoryData(
      id: serializer.fromJson<String>(json['id']),
      tableId: serializer.fromJson<String>(json['tableId']),
      matchId: serializer.fromJson<String>(json['matchId']),
      matchNumber: serializer.fromJson<int>(json['matchNumber']),
      endReason: serializer.fromJson<String>(json['endReason']),
      playersJson: serializer.fromJson<String>(json['playersJson']),
      finishedAt: serializer.fromJson<DateTime>(json['finishedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'tableId': serializer.toJson<String>(tableId),
      'matchId': serializer.toJson<String>(matchId),
      'matchNumber': serializer.toJson<int>(matchNumber),
      'endReason': serializer.toJson<String>(endReason),
      'playersJson': serializer.toJson<String>(playersJson),
      'finishedAt': serializer.toJson<DateTime>(finishedAt),
    };
  }

  CachedMatchHistoryData copyWith({
    String? id,
    String? tableId,
    String? matchId,
    int? matchNumber,
    String? endReason,
    String? playersJson,
    DateTime? finishedAt,
  }) => CachedMatchHistoryData(
    id: id ?? this.id,
    tableId: tableId ?? this.tableId,
    matchId: matchId ?? this.matchId,
    matchNumber: matchNumber ?? this.matchNumber,
    endReason: endReason ?? this.endReason,
    playersJson: playersJson ?? this.playersJson,
    finishedAt: finishedAt ?? this.finishedAt,
  );
  CachedMatchHistoryData copyWithCompanion(CachedMatchHistoryCompanion data) {
    return CachedMatchHistoryData(
      id: data.id.present ? data.id.value : this.id,
      tableId: data.tableId.present ? data.tableId.value : this.tableId,
      matchId: data.matchId.present ? data.matchId.value : this.matchId,
      matchNumber: data.matchNumber.present
          ? data.matchNumber.value
          : this.matchNumber,
      endReason: data.endReason.present ? data.endReason.value : this.endReason,
      playersJson: data.playersJson.present
          ? data.playersJson.value
          : this.playersJson,
      finishedAt: data.finishedAt.present
          ? data.finishedAt.value
          : this.finishedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedMatchHistoryData(')
          ..write('id: $id, ')
          ..write('tableId: $tableId, ')
          ..write('matchId: $matchId, ')
          ..write('matchNumber: $matchNumber, ')
          ..write('endReason: $endReason, ')
          ..write('playersJson: $playersJson, ')
          ..write('finishedAt: $finishedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    tableId,
    matchId,
    matchNumber,
    endReason,
    playersJson,
    finishedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedMatchHistoryData &&
          other.id == this.id &&
          other.tableId == this.tableId &&
          other.matchId == this.matchId &&
          other.matchNumber == this.matchNumber &&
          other.endReason == this.endReason &&
          other.playersJson == this.playersJson &&
          other.finishedAt == this.finishedAt);
}

class CachedMatchHistoryCompanion
    extends UpdateCompanion<CachedMatchHistoryData> {
  final Value<String> id;
  final Value<String> tableId;
  final Value<String> matchId;
  final Value<int> matchNumber;
  final Value<String> endReason;
  final Value<String> playersJson;
  final Value<DateTime> finishedAt;
  final Value<int> rowid;
  const CachedMatchHistoryCompanion({
    this.id = const Value.absent(),
    this.tableId = const Value.absent(),
    this.matchId = const Value.absent(),
    this.matchNumber = const Value.absent(),
    this.endReason = const Value.absent(),
    this.playersJson = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedMatchHistoryCompanion.insert({
    required String id,
    required String tableId,
    required String matchId,
    required int matchNumber,
    required String endReason,
    required String playersJson,
    required DateTime finishedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       tableId = Value(tableId),
       matchId = Value(matchId),
       matchNumber = Value(matchNumber),
       endReason = Value(endReason),
       playersJson = Value(playersJson),
       finishedAt = Value(finishedAt);
  static Insertable<CachedMatchHistoryData> custom({
    Expression<String>? id,
    Expression<String>? tableId,
    Expression<String>? matchId,
    Expression<int>? matchNumber,
    Expression<String>? endReason,
    Expression<String>? playersJson,
    Expression<DateTime>? finishedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (tableId != null) 'table_id': tableId,
      if (matchId != null) 'match_id': matchId,
      if (matchNumber != null) 'match_number': matchNumber,
      if (endReason != null) 'end_reason': endReason,
      if (playersJson != null) 'players_json': playersJson,
      if (finishedAt != null) 'finished_at': finishedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedMatchHistoryCompanion copyWith({
    Value<String>? id,
    Value<String>? tableId,
    Value<String>? matchId,
    Value<int>? matchNumber,
    Value<String>? endReason,
    Value<String>? playersJson,
    Value<DateTime>? finishedAt,
    Value<int>? rowid,
  }) {
    return CachedMatchHistoryCompanion(
      id: id ?? this.id,
      tableId: tableId ?? this.tableId,
      matchId: matchId ?? this.matchId,
      matchNumber: matchNumber ?? this.matchNumber,
      endReason: endReason ?? this.endReason,
      playersJson: playersJson ?? this.playersJson,
      finishedAt: finishedAt ?? this.finishedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (tableId.present) {
      map['table_id'] = Variable<String>(tableId.value);
    }
    if (matchId.present) {
      map['match_id'] = Variable<String>(matchId.value);
    }
    if (matchNumber.present) {
      map['match_number'] = Variable<int>(matchNumber.value);
    }
    if (endReason.present) {
      map['end_reason'] = Variable<String>(endReason.value);
    }
    if (playersJson.present) {
      map['players_json'] = Variable<String>(playersJson.value);
    }
    if (finishedAt.present) {
      map['finished_at'] = Variable<DateTime>(finishedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedMatchHistoryCompanion(')
          ..write('id: $id, ')
          ..write('tableId: $tableId, ')
          ..write('matchId: $matchId, ')
          ..write('matchNumber: $matchNumber, ')
          ..write('endReason: $endReason, ')
          ..write('playersJson: $playersJson, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CachedMatchHistoryTable cachedMatchHistory =
      $CachedMatchHistoryTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [cachedMatchHistory];
}

typedef $$CachedMatchHistoryTableCreateCompanionBuilder =
    CachedMatchHistoryCompanion Function({
      required String id,
      required String tableId,
      required String matchId,
      required int matchNumber,
      required String endReason,
      required String playersJson,
      required DateTime finishedAt,
      Value<int> rowid,
    });
typedef $$CachedMatchHistoryTableUpdateCompanionBuilder =
    CachedMatchHistoryCompanion Function({
      Value<String> id,
      Value<String> tableId,
      Value<String> matchId,
      Value<int> matchNumber,
      Value<String> endReason,
      Value<String> playersJson,
      Value<DateTime> finishedAt,
      Value<int> rowid,
    });

class $$CachedMatchHistoryTableFilterComposer
    extends Composer<_$AppDatabase, $CachedMatchHistoryTable> {
  $$CachedMatchHistoryTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tableId => $composableBuilder(
    column: $table.tableId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get matchId => $composableBuilder(
    column: $table.matchId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get matchNumber => $composableBuilder(
    column: $table.matchNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get endReason => $composableBuilder(
    column: $table.endReason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get playersJson => $composableBuilder(
    column: $table.playersJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedMatchHistoryTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedMatchHistoryTable> {
  $$CachedMatchHistoryTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tableId => $composableBuilder(
    column: $table.tableId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get matchId => $composableBuilder(
    column: $table.matchId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get matchNumber => $composableBuilder(
    column: $table.matchNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get endReason => $composableBuilder(
    column: $table.endReason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get playersJson => $composableBuilder(
    column: $table.playersJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedMatchHistoryTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedMatchHistoryTable> {
  $$CachedMatchHistoryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get tableId =>
      $composableBuilder(column: $table.tableId, builder: (column) => column);

  GeneratedColumn<String> get matchId =>
      $composableBuilder(column: $table.matchId, builder: (column) => column);

  GeneratedColumn<int> get matchNumber => $composableBuilder(
    column: $table.matchNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get endReason =>
      $composableBuilder(column: $table.endReason, builder: (column) => column);

  GeneratedColumn<String> get playersJson => $composableBuilder(
    column: $table.playersJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => column,
  );
}

class $$CachedMatchHistoryTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedMatchHistoryTable,
          CachedMatchHistoryData,
          $$CachedMatchHistoryTableFilterComposer,
          $$CachedMatchHistoryTableOrderingComposer,
          $$CachedMatchHistoryTableAnnotationComposer,
          $$CachedMatchHistoryTableCreateCompanionBuilder,
          $$CachedMatchHistoryTableUpdateCompanionBuilder,
          (
            CachedMatchHistoryData,
            BaseReferences<
              _$AppDatabase,
              $CachedMatchHistoryTable,
              CachedMatchHistoryData
            >,
          ),
          CachedMatchHistoryData,
          PrefetchHooks Function()
        > {
  $$CachedMatchHistoryTableTableManager(
    _$AppDatabase db,
    $CachedMatchHistoryTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedMatchHistoryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedMatchHistoryTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedMatchHistoryTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> tableId = const Value.absent(),
                Value<String> matchId = const Value.absent(),
                Value<int> matchNumber = const Value.absent(),
                Value<String> endReason = const Value.absent(),
                Value<String> playersJson = const Value.absent(),
                Value<DateTime> finishedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedMatchHistoryCompanion(
                id: id,
                tableId: tableId,
                matchId: matchId,
                matchNumber: matchNumber,
                endReason: endReason,
                playersJson: playersJson,
                finishedAt: finishedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String tableId,
                required String matchId,
                required int matchNumber,
                required String endReason,
                required String playersJson,
                required DateTime finishedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedMatchHistoryCompanion.insert(
                id: id,
                tableId: tableId,
                matchId: matchId,
                matchNumber: matchNumber,
                endReason: endReason,
                playersJson: playersJson,
                finishedAt: finishedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedMatchHistoryTable, CachedMatchHistoryData>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedMatchHistoryTable,
                    CachedMatchHistoryData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedMatchHistoryTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedMatchHistoryTable,
      CachedMatchHistoryData,
      $$CachedMatchHistoryTableFilterComposer,
      $$CachedMatchHistoryTableOrderingComposer,
      $$CachedMatchHistoryTableAnnotationComposer,
      $$CachedMatchHistoryTableCreateCompanionBuilder,
      $$CachedMatchHistoryTableUpdateCompanionBuilder,
      (
        CachedMatchHistoryData,
        BaseReferences<
          _$AppDatabase,
          $CachedMatchHistoryTable,
          CachedMatchHistoryData
        >,
      ),
      CachedMatchHistoryData,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CachedMatchHistoryTableTableManager get cachedMatchHistory =>
      $$CachedMatchHistoryTableTableManager(_db, _db.cachedMatchHistory);
}
