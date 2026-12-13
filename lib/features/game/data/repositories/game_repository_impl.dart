import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/error_mapper.dart';
import 'package:street_bridge/core/error/exceptions.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/network/realtime_connection_service.dart';
import 'package:street_bridge/features/game/data/datasources/game_event_parser.dart';
import 'package:street_bridge/features/game/data/datasources/game_remote_data_source.dart';
import 'package:street_bridge/features/game/data/dtos/game_dtos.dart';
import 'package:street_bridge/features/game/domain/entities/game_realtime_event.dart';
import 'package:street_bridge/features/game/domain/entities/match_pause_state.dart';
import 'package:street_bridge/features/game/domain/entities/move_receipt.dart';
import 'package:street_bridge/features/game/domain/entities/multiplayer_player_view.dart';
import 'package:street_bridge/features/game/domain/repositories/game_repository.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:talker_flutter/talker_flutter.dart';

@LazySingleton(as: GameRepository)
final class GameRepositoryImpl implements GameRepository {
  const GameRepositoryImpl(this._remoteDataSource, this._talker);

  final GameRemoteDataSource _remoteDataSource;
  final Talker _talker;

  @override
  DateTime get estimatedServerNow => _remoteDataSource.estimatedServerNow;

  @override
  Future<Either<Failure, MultiplayerPlayerView>> getMatchState(String matchId) {
    return _guard('getMatchState', () async {
      final view = await _leaveChannelsIfForbidden(
        () => _remoteDataSource.getMatchState(matchId),
      );
      await _safeJoinHandChannel(view.handChannelTopic);
      return view;
    });
  }

  @override
  Future<Either<Failure, MoveReceipt>> playTurn({
    required String matchId,
    required String moveId,
    required int expectedVersion,
    required List<PlayingCard> cards,
    CardSuit? declaredSuit,
  }) {
    return _guard(
      'playTurn',
      () => _remoteDataSource.playTurn(
        matchId: matchId,
        moveId: moveId,
        expectedVersion: expectedVersion,
        cards: cards,
        declaredSuit: declaredSuit,
      ),
    );
  }

  @override
  Future<Either<Failure, MoveReceipt>> drawCard({
    required String matchId,
    required String moveId,
    required int expectedVersion,
  }) => _guard(
    'drawCard',
    () => _remoteDataSource.drawCard(
      matchId: matchId,
      moveId: moveId,
      expectedVersion: expectedVersion,
    ),
  );

  @override
  Future<Either<Failure, MoveReceipt>> passTurn({
    required String matchId,
    required String moveId,
    required int expectedVersion,
  }) => _guard(
    'passTurn',
    () => _remoteDataSource.passTurn(
      matchId: matchId,
      moveId: moveId,
      expectedVersion: expectedVersion,
    ),
  );

  @override
  Future<Either<Failure, BotMoveResult>> advanceBotTurn({
    required String matchId,
    required int expectedVersion,
  }) => _guard(
    'advanceBotTurn',
    () => _remoteDataSource.advanceBotTurn(
      matchId: matchId,
      expectedVersion: expectedVersion,
    ),
  );

  @override
  Future<Either<Failure, MatchPauseState>> pauseMatch({
    required String matchId,
    required String disconnectedUserId,
  }) => _guard(
    'pauseMatch',
    () => _remoteDataSource.pauseMatch(
      matchId: matchId,
      disconnectedUserId: disconnectedUserId,
    ),
  );

  @override
  Future<Either<Failure, ResumeMatchResult>> resumeMatch(String matchId) {
    return _guard('resumeMatch', () async {
      final result = await _leaveChannelsIfForbidden(
        () => _remoteDataSource.resumeMatch(matchId),
      );
      await _safeJoinHandChannel(result.playerView.handChannelTopic);
      return result;
    });
  }

  @override
  Future<Either<Failure, MultiplayerPlayerView>> continueRound(String matchId) {
    return _guard(
      'continueRound',
      () => _remoteDataSource.continueRound(matchId),
    );
  }

  @override
  Future<Either<Failure, AbortMatchOutcome>> abortMatch({
    required String matchId,
    required String reason,
  }) {
    return _guard(
      'abortMatch',
      () => _remoteDataSource.abortMatch(matchId: matchId, reason: reason),
    );
  }

  @override
  Stream<Either<Failure, GameRealtimeEvent>> watchGameRealtime({
    required String tableId,
    required String matchId,
    String? handChannelTopic,
  }) {
    StreamSubscription<RealtimeEventMessage>? tableSub;
    StreamSubscription<RealtimeEventMessage>? handSub;
    late final StreamController<Either<Failure, GameRealtimeEvent>> controller;

    void handleMessage(RealtimeEventMessage message) {
      if (controller.isClosed) return;
      final parsed = parseGameRealtimeMessage(
        tableId: tableId,
        matchId: matchId,
        message: message,
      );
      if (parsed != null) {
        controller.add(Right<Failure, GameRealtimeEvent>(parsed));
      }
    }

    void handleError(Object error, StackTrace stackTrace) {
      _talker.handle(error, stackTrace, '[GameRepository] watchGameRealtime');
      if (!controller.isClosed) {
        controller.add(Left<Failure, GameRealtimeEvent>(_mapFailure(error)));
      }
    }

    controller = StreamController<Either<Failure, GameRealtimeEvent>>(
      onListen: () {
        if (handChannelTopic != null && handChannelTopic.isNotEmpty) {
          unawaited(_safeJoinHandChannel(handChannelTopic));
        }
        tableSub = _remoteDataSource
            .watchTableEvents(tableId)
            .listen(handleMessage, onError: handleError);
        handSub = _remoteDataSource.watchHandEvents().listen(
          handleMessage,
          onError: handleError,
        );
      },
      onCancel: () async {
        await tableSub?.cancel();
        await handSub?.cancel();
        await _safeLeaveHandChannel();
        unawaited(controller.close());
      },
    );

    return controller.stream;
  }

  @override
  Stream<Either<Failure, TablePresenceSnapshot>> watchTablePresence(
    String tableId,
  ) async* {
    try {
      await for (final snapshot in _remoteDataSource.watchTablePresence(
        tableId,
      )) {
        yield Right<Failure, TablePresenceSnapshot>(snapshot);
      }
    } on Object catch (error, stackTrace) {
      _talker.handle(error, stackTrace, '[GameRepository] watchTablePresence');
      yield Left<Failure, TablePresenceSnapshot>(_mapFailure(error));
    }
  }

  Future<Either<Failure, T>> _guard<T>(
    String operation,
    Future<T> Function() action,
  ) async {
    try {
      return Right<Failure, T>(await action());
    } on Object catch (error, stackTrace) {
      _talker.handle(error, stackTrace, '[GameRepository] $operation failed');
      return Left<Failure, T>(_mapFailure(error));
    }
  }

  Failure _mapFailure(Object error) {
    if (error is VersionConflictException) {
      return VersionConflictFailure(
        error.message,
        resyncPayload: _tryParseResyncView(error.currentPlayerViewJson),
      );
    }
    if (error is MatchPausedException) {
      return MatchPausedFailure(
        error.message,
        resyncPayload: _tryParseResyncView(error.currentPlayerViewJson),
      );
    }
    return mapExceptionToFailure(error);
  }

  MultiplayerPlayerView? _tryParseResyncView(Map<String, dynamic>? json) {
    if (json == null) return null;
    try {
      return parseMultiplayerPlayerView(json);
    } on Object catch (error) {
      _talker.warning(
        '[GameRepository] Failed to parse current_player_view resync: $error',
      );
      return null;
    }
  }

  /// `FORBIDDEN` on a resync means the server no longer seats us: stop the
  /// table/hand channels from retrying a topic RLS will keep refusing.
  Future<T> _leaveChannelsIfForbidden<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on AppException catch (error) {
      if (error.code == 'FORBIDDEN') {
        _talker.warning('[GameRepository] resync FORBIDDEN: leaving table');
        try {
          await _remoteDataSource.leaveTableChannel();
        } on Object catch (leaveError) {
          _talker.debug(
            '[GameRepository] leaveTableChannel skipped: $leaveError',
          );
        }
      }
      rethrow;
    }
  }

  Future<void> _safeJoinHandChannel(String topic) async {
    if (topic.isEmpty) return;
    try {
      await _remoteDataSource.joinHandChannel(topic);
    } on Object catch (error) {
      _talker.debug('[GameRepository] joinHandChannel skipped: $error');
    }
  }

  Future<void> _safeLeaveHandChannel() async {
    try {
      await _remoteDataSource.leaveHandChannel();
    } on Object catch (error) {
      _talker.debug('[GameRepository] leaveHandChannel skipped: $error');
    }
  }
}
