import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/error_mapper.dart';
import 'package:street_bridge/core/error/exceptions.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/network/realtime_connection_service.dart';
import 'package:street_bridge/features/lobby/data/datasources/lobby_remote_data_source.dart';
import 'package:street_bridge/features/lobby/domain/entities/lobby_realtime_event.dart';
import 'package:street_bridge/features/lobby/domain/entities/session_context.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/lobby/domain/repositories/lobby_repository.dart';
import 'package:talker_flutter/talker_flutter.dart';

/// Computes live inviteability from DB `in_table` + `presence:players` snapshot.
PlayerAvailability resolvePlayerAvailability({
  required bool inTable,
  required GlobalPresenceEntry? presence,
}) {
  if (inTable) {
    return PlayerAvailability.inTable;
  }
  if (presence != null && presence.availability != 'in_table') {
    return PlayerAvailability.online;
  }
  return PlayerAvailability.offline;
}

int _availabilitySortOrder(PlayerAvailability availability) =>
    switch (availability) {
      PlayerAvailability.online => 0,
      PlayerAvailability.inTable => 1,
      PlayerAvailability.offline => 2,
    };

@LazySingleton(as: LobbyRepository)
final class LobbyRepositoryImpl implements LobbyRepository {
  const LobbyRepositoryImpl(this._remoteDataSource, this._talker);

  final LobbyRemoteDataSource _remoteDataSource;
  final Talker _talker;

  @override
  Future<Either<Failure, TableLobby>> createTable() {
    return _guard('createTable', () async {
      final dto = await _remoteDataSource.createTable();
      await _safeUpdateAvailability('in_table');
      return dto.toEntity();
    });
  }

  @override
  Future<Either<Failure, CurrentSessionContext>> getCurrentSession() {
    return _guard('getCurrentSession', () async {
      final session = (await _remoteDataSource.getCurrentSession()).toEntity();
      // The server is the source of truth for seating: if we are no longer
      // seated anywhere (removed while offline, aborted, kicked), drop stale
      // table/hand channels and advertise `online` so we can be invited again.
      if (session.activeTable == null) {
        await _safeLeaveChannelAndSetOnline();
      }
      return session;
    });
  }

  @override
  Future<Either<Failure, List<PlayerSearchResult>>> searchPlayers({
    required String digits,
    int limit = 20,
  }) {
    return _guard('searchPlayers', () async {
      final sanitizedDigits = digits.replaceAll(RegExp('[^0-9]'), '');
      final clampedDigits = sanitizedDigits.length > 4
          ? sanitizedDigits.substring(0, 4)
          : sanitizedDigits;
      final items = await _remoteDataSource.searchPlayers(
        clampedDigits,
        limit: limit,
      );
      final presenceMap = _remoteDataSource.latestGlobalPresence;

      final mapped =
          items
              .map(
                (item) => PlayerSearchResult(
                  userId: item.userId,
                  guestCode: item.guestCode,
                  displayName: item.displayName,
                  availability: resolvePlayerAvailability(
                    inTable: item.inTable,
                    presence: presenceMap[item.userId],
                  ),
                ),
              )
              .toList()
            ..sort(
              (a, b) =>
                  _availabilitySortOrder(a.availability)
                      .compareTo(_availabilitySortOrder(b.availability)),
            );
      return List<PlayerSearchResult>.unmodifiable(mapped);
    });
  }

  @override
  Future<Either<Failure, TableLobby>> invitePlayer({
    required String tableId,
    required String inviteeUserId,
  }) {
    return _guard('invitePlayer', () async {
      final dto = await _remoteDataSource.invitePlayer(
        tableId: tableId,
        inviteeUserId: inviteeUserId,
      );
      return dto.toEntity();
    });
  }

  @override
  Future<Either<Failure, TableLobby>> cancelInvite({
    required String tableId,
    required String inviteId,
  }) {
    return _guard('cancelInvite', () async {
      final dto = await _remoteDataSource.cancelInvite(
        tableId: tableId,
        inviteId: inviteId,
      );
      return dto.toEntity();
    });
  }

  @override
  Future<Either<Failure, RespondInviteResult>> respondInvite({
    required String inviteId,
    required InviteResponseAction action,
  }) {
    return _guard('respondInvite', () async {
      final dto = await _remoteDataSource.respondInvite(
        inviteId: inviteId,
        action: action.name,
      );
      if (action == InviteResponseAction.accept) {
        await _safeUpdateAvailability('in_table');
      }
      return dto.toEntity();
    });
  }

  @override
  Future<Either<Failure, TableLobby>> kickPlayer({
    required String tableId,
    required String targetUserId,
  }) {
    return _guard('kickPlayer', () async {
      final dto = await _remoteDataSource.kickPlayer(
        tableId: tableId,
        targetUserId: targetUserId,
      );
      return dto.toEntity();
    });
  }

  @override
  Future<Either<Failure, TableLobby>> addBot(String tableId) {
    return _guard('addBot', () async {
      final dto = await _remoteDataSource.addBot(tableId);
      return dto.toEntity();
    });
  }

  @override
  Future<Either<Failure, StartMatchResult>> startMatch(String tableId) {
    return _guard('startMatch', () async {
      final dto = await _remoteDataSource.startMatch(tableId);
      return dto.toEntity();
    });
  }

  @override
  Future<Either<Failure, StartMatchResult>> playAgain(String tableId) {
    return _guard('playAgain', () async {
      final dto = await _remoteDataSource.playAgain(tableId);
      return dto.toEntity();
    });
  }

  @override
  Future<Either<Failure, String>> leaveTable(String tableId) {
    return _guard('leaveTable', () async {
      String outcome;
      try {
        outcome = await _remoteDataSource.leaveTable(tableId);
      } on AuthException catch (error) {
        // `FORBIDDEN` means the server already vacated our seat (e.g. we were
        // removed by an abort while offline): treat it as a completed leave.
        if (error.code != 'FORBIDDEN') rethrow;
        outcome = 'left_lobby';
      }
      await _safeLeaveChannelAndSetOnline();
      return outcome;
    });
  }

  @override
  Future<Either<Failure, Unit>> closeTable(String tableId) {
    return _guard('closeTable', () async {
      await _remoteDataSource.closeTable(tableId);
      await _safeLeaveChannelAndSetOnline();
      return unit;
    });
  }

  @override
  Stream<Either<Failure, LobbyRealtimeEvent>> watchTableLobby({
    required String tableId,
    String? userId,
    String? displayName,
    int? seatIndex,
  }) async* {
    if (userId != null && displayName != null && seatIndex != null) {
      try {
        await _remoteDataSource.joinTableChannel(
          tableId: tableId,
          userId: userId,
          displayName: displayName,
          seatIndex: seatIndex,
        );
      } on Object catch (error, stackTrace) {
        _talker.handle(error, stackTrace, '[LobbyRepository] joinTableChannel');
      }
    }

    try {
      await for (final event in _remoteDataSource.watchTableLobbyEvents(
        tableId,
      )) {
        // The server already vacated our seat: drop the table channel and
        // advertise `online` again, or other players keep seeing us as
        // in a table (shown offline, not inviteable).
        if (_removesSelf(event, userId)) {
          await _safeLeaveChannelAndSetOnline();
        }
        yield Right<Failure, LobbyRealtimeEvent>(event);
      }
    } on Object catch (error, stackTrace) {
      _talker.handle(error, stackTrace, '[LobbyRepository] watchTableLobby');
      yield Left<Failure, LobbyRealtimeEvent>(mapExceptionToFailure(error));
    }
  }

  bool _removesSelf(LobbyRealtimeEvent event, String? userId) =>
      switch (event) {
        TableClosedEvent() => true,
        PlayerKickedEvent(:final kickedUserId) => kickedUserId == userId,
        LobbyMatchAbortedEvent(:final removedUserIds) =>
          userId != null && removedUserIds.contains(userId),
        _ => false,
      };

  Future<Either<Failure, T>> _guard<T>(
    String operation,
    Future<T> Function() action,
  ) async {
    try {
      return Right<Failure, T>(await action());
    } on Object catch (error, stackTrace) {
      _talker.handle(error, stackTrace, '[LobbyRepository] $operation failed');
      return Left<Failure, T>(mapExceptionToFailure(error));
    }
  }

  Future<void> _safeUpdateAvailability(String availability) async {
    try {
      await _remoteDataSource.updateGlobalAvailability(availability);
    } on Object catch (error) {
      _talker.debug(
        '[LobbyRepository] Presence availability update skipped: $error',
      );
    }
  }

  Future<void> _safeLeaveChannelAndSetOnline() async {
    try {
      await _remoteDataSource.leaveTableChannel();
    } on Object catch (error) {
      _talker.debug('[LobbyRepository] leaveTableChannel skipped: $error');
    }
    await _safeUpdateAvailability('online');
  }
}
