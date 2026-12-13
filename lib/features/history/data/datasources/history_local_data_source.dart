import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:street_bridge/core/error/exceptions.dart';
import 'package:street_bridge/core/storage/app_database.dart';
import 'package:street_bridge/core/storage/preference_keys.dart';
import 'package:street_bridge/core/storage/reactive_preferences.dart';
import 'package:street_bridge/features/history/data/dtos/match_history_dto.dart';
import 'package:street_bridge/features/history/domain/entities/match_history_record.dart';

/// Platform-aware local cache for completed match history:
/// Drift SQLite on native targets, [ReactivePreferences] JSON on Flutter Web.
abstract interface class HistoryLocalDataSource {
  Future<List<MatchHistoryRecord>> getCachedHistory();

  Future<void> cacheHistory(List<MatchHistoryRecord> records);

  Future<void> replaceHistory(List<MatchHistoryRecord> records);
}

final class HistoryLocalDataSourceImpl implements HistoryLocalDataSource {
  HistoryLocalDataSourceImpl(this._database, this._preferences)
    : _isWeb = kIsWeb;

  @visibleForTesting
  HistoryLocalDataSourceImpl.forNative(this._database, this._preferences)
    : _isWeb = false;

  @visibleForTesting
  HistoryLocalDataSourceImpl.forWeb(this._preferences)
    : _database = null,
      _isWeb = true;

  static const int _maxCachedRecords = 50;

  final AppDatabase? _database;
  final ReactivePreferences _preferences;
  final bool _isWeb;

  @override
  Future<List<MatchHistoryRecord>> getCachedHistory() async {
    try {
      if (_isWeb || _database == null) {
        return _readWebCache();
      }
      return await _readDriftCache(_database);
    } on CacheException {
      rethrow;
    } on Object catch (error) {
      throw CacheException(
        'Failed to read cached match history.',
        cause: error,
      );
    }
  }

  @override
  Future<void> cacheHistory(List<MatchHistoryRecord> records) async {
    if (records.isEmpty) {
      return;
    }
    try {
      if (_isWeb || _database == null) {
        await _writeWebCache(records);
      } else {
        await _writeDriftCache(_database, records);
      }
    } on CacheException {
      rethrow;
    } on Object catch (error) {
      throw CacheException(
        'Failed to persist cached match history.',
        cause: error,
      );
    }
  }

  @override
  Future<void> replaceHistory(List<MatchHistoryRecord> records) async {
    try {
      if (_isWeb || _database == null) {
        await _replaceWebCache(records);
      } else {
        await _replaceDriftCache(_database, records);
      }
    } on CacheException {
      rethrow;
    } on Object catch (error) {
      throw CacheException(
        'Failed to replace cached match history.',
        cause: error,
      );
    }
  }

  Future<List<MatchHistoryRecord>> _readDriftCache(AppDatabase db) async {
    final rows = await db.getAllMatchHistory();
    return rows.map((row) {
      final decodedPlayers = jsonDecode(row.playersJson);
      final players = decodedPlayers is List<dynamic>
          ? decodedPlayers
                .whereType<Map<dynamic, dynamic>>()
                .map(
                  (item) => MatchHistoryPlayerSummaryDto.fromJson(
                    Map<String, dynamic>.from(item),
                  ).toEntity(),
                )
                .toList()
          : const <MatchHistoryPlayerSummary>[];

      return MatchHistoryRecord(
        id: row.id,
        tableId: row.tableId,
        matchId: row.matchId,
        matchNumber: row.matchNumber,
        endReason: row.endReason,
        players: players,
        finishedAt: row.finishedAt.toUtc(),
        // The Drift row stores players only (no summary flag); a match was
        // played with bots exactly when one of its seats is a bot.
        withBots: players.any((player) => player.isBot),
      );
    }).toList();
  }

  Future<void> _writeDriftCache(
    AppDatabase db,
    List<MatchHistoryRecord> records,
  ) async {
    await db.upsertMatchHistory(_toCompanions(records));
  }

  Future<void> _replaceDriftCache(
    AppDatabase db,
    List<MatchHistoryRecord> records,
  ) async {
    await db.replaceMatchHistory(_toCompanions(records));
  }

  List<CachedMatchHistoryCompanion> _toCompanions(
    List<MatchHistoryRecord> records,
  ) {
    return records.map((record) {
      final playersPayload = record.players
          .map(
            (player) =>
                MatchHistoryPlayerSummaryDto.fromEntity(player).toJson(),
          )
          .toList();
      return CachedMatchHistoryCompanion.insert(
        id: record.id,
        tableId: record.tableId,
        matchId: record.matchId,
        matchNumber: record.matchNumber,
        endReason: record.endReason,
        playersJson: jsonEncode(playersPayload),
        finishedAt: record.finishedAt.toUtc(),
      );
    }).toList();
  }

  List<MatchHistoryRecord> _readWebCache() {
    final raw = _preferences.get(PreferenceKeys.webHistoryCache);
    if (raw.trim().isEmpty) {
      return const <MatchHistoryRecord>[];
    }
    final decoded = jsonDecode(raw);
    if (decoded is! List<dynamic>) {
      return const <MatchHistoryRecord>[];
    }

    final records =
        decoded
            .whereType<Map<dynamic, dynamic>>()
            .map(
              (item) =>
                  MatchHistoryDto.fromJson(Map<String, dynamic>.from(item))
                      .toEntity(),
            )
            .toList()
          ..sort((a, b) => b.finishedAt.compareTo(a.finishedAt));

    return records;
  }

  Future<void> _writeWebCache(List<MatchHistoryRecord> incoming) async {
    final byId = <String, MatchHistoryRecord>{};
    for (final existing in _readWebCache()) {
      byId[existing.id] = existing;
    }
    for (final record in incoming) {
      byId[record.id] = record;
    }

    final merged = byId.values.toList()
      ..sort((a, b) => b.finishedAt.compareTo(a.finishedAt));
    final capped = merged.take(_maxCachedRecords).toList();
    final encoded = jsonEncode(
      capped
          .map((record) => MatchHistoryDto.fromEntity(record).toJson())
          .toList(),
    );

    await _preferences.put(PreferenceKeys.webHistoryCache, encoded);
  }

  Future<void> _replaceWebCache(List<MatchHistoryRecord> records) async {
    if (records.isEmpty) {
      await _preferences.delete(PreferenceKeys.webHistoryCache);
      return;
    }

    final sorted = List<MatchHistoryRecord>.of(records)
      ..sort((a, b) => b.finishedAt.compareTo(a.finishedAt));
    final capped = sorted.take(_maxCachedRecords).toList();
    final encoded = jsonEncode(
      capped
          .map((record) => MatchHistoryDto.fromEntity(record).toJson())
          .toList(),
    );

    await _preferences.put(PreferenceKeys.webHistoryCache, encoded);
  }
}
