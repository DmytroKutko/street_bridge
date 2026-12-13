import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/network/realtime_connection_service.dart';
import 'package:street_bridge/core/network/supabase_edge_client.dart';
import 'package:street_bridge/features/game/data/dtos/game_dtos.dart';
import 'package:street_bridge/features/game/domain/entities/match_pause_state.dart';
import 'package:street_bridge/features/game/domain/entities/move_receipt.dart';
import 'package:street_bridge/features/game/domain/entities/multiplayer_player_view.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';

/// Stateless remote I/O wrapper for `/functions/v1/game/*` and Realtime channels.
abstract interface class GameRemoteDataSource {
  DateTime get estimatedServerNow;

  Future<MultiplayerPlayerView> getMatchState(String matchId);

  Future<MoveReceipt> playTurn({
    required String matchId,
    required String moveId,
    required int expectedVersion,
    required List<PlayingCard> cards,
    CardSuit? declaredSuit,
  });

  Future<MoveReceipt> drawCard({
    required String matchId,
    required String moveId,
    required int expectedVersion,
  });

  Future<MoveReceipt> passTurn({
    required String matchId,
    required String moveId,
    required int expectedVersion,
  });

  /// `POST /game/:matchId/bot-move` — plays at most one due bot command.
  Future<BotMoveResult> advanceBotTurn({
    required String matchId,
    required int expectedVersion,
  });

  Future<MatchPauseState> pauseMatch({
    required String matchId,
    required String disconnectedUserId,
  });

  Future<ResumeMatchResult> resumeMatch(String matchId);

  /// `POST /game/:matchId/round/continue` — seat-based, idempotent.
  Future<MultiplayerPlayerView> continueRound(String matchId);

  Future<AbortMatchOutcome> abortMatch({
    required String matchId,
    required String reason,
  });

  Future<void> joinHandChannel(String topic);
  Future<void> leaveHandChannel();

  /// Drops `table:` (and its hand channel) once the server says we are gone.
  Future<void> leaveTableChannel();

  Stream<RealtimeEventMessage> watchTableEvents(String tableId);
  Stream<RealtimeEventMessage> watchHandEvents();
  Stream<TablePresenceSnapshot> watchTablePresence(String tableId);
}

@LazySingleton(as: GameRemoteDataSource)
final class GameRemoteDataSourceImpl implements GameRemoteDataSource {
  const GameRemoteDataSourceImpl(this._edgeClient, this._realtimeService);

  final SupabaseEdgeClient _edgeClient;
  final RealtimeConnectionService _realtimeService;

  @override
  DateTime get estimatedServerNow => _edgeClient.estimatedServerNow;

  @override
  Future<MultiplayerPlayerView> getMatchState(String matchId) async {
    final response = await _edgeClient.get('/game/$matchId/state');
    final playerViewRaw = response.data['player_view'] as Map<String, dynamic>;
    return parseMultiplayerPlayerView(playerViewRaw);
  }

  @override
  Future<MoveReceipt> playTurn({
    required String matchId,
    required String moveId,
    required int expectedVersion,
    required List<PlayingCard> cards,
    CardSuit? declaredSuit,
  }) async {
    final response = await _edgeClient.post(
      '/game/$matchId/play-turn',
      body: <String, dynamic>{
        'move_id': moveId,
        'expected_version': expectedVersion,
        'cards': [for (final card in cards) playingCardToJson(card)],
        if (declaredSuit != null) 'declared_suit': declaredSuit.wireValue,
      },
    );
    return parseMoveReceipt(response.data);
  }

  @override
  Future<MoveReceipt> drawCard({
    required String matchId,
    required String moveId,
    required int expectedVersion,
  }) async {
    final response = await _edgeClient.post(
      '/game/$matchId/draw-card',
      body: <String, dynamic>{
        'move_id': moveId,
        'expected_version': expectedVersion,
      },
    );
    return parseMoveReceipt(response.data);
  }

  @override
  Future<MoveReceipt> passTurn({
    required String matchId,
    required String moveId,
    required int expectedVersion,
  }) async {
    final response = await _edgeClient.post(
      '/game/$matchId/pass-turn',
      body: <String, dynamic>{
        'move_id': moveId,
        'expected_version': expectedVersion,
      },
    );
    return parseMoveReceipt(response.data);
  }

  @override
  Future<BotMoveResult> advanceBotTurn({
    required String matchId,
    required int expectedVersion,
  }) async {
    final response = await _edgeClient.post(
      '/game/$matchId/bot-move',
      body: <String, dynamic>{'expected_version': expectedVersion},
    );
    return parseBotMoveResult(response.data);
  }

  @override
  Future<MatchPauseState> pauseMatch({
    required String matchId,
    required String disconnectedUserId,
  }) async {
    final response = await _edgeClient.post(
      '/game/$matchId/pause',
      body: <String, dynamic>{'disconnected_user_id': disconnectedUserId},
    );
    final pauseRaw = response.data['pause_state'] as Map<String, dynamic>;
    return parseMatchPauseState(pauseRaw);
  }

  @override
  Future<ResumeMatchResult> resumeMatch(String matchId) async {
    final response = await _edgeClient.post('/game/$matchId/resume');
    return parseResumeMatchResult(response.data);
  }

  @override
  Future<MultiplayerPlayerView> continueRound(String matchId) async {
    final response = await _edgeClient.post('/game/$matchId/round/continue');
    return parseMultiplayerPlayerView(
      response.data['player_view'] as Map<String, dynamic>,
    );
  }

  @override
  Future<AbortMatchOutcome> abortMatch({
    required String matchId,
    required String reason,
  }) async {
    final response = await _edgeClient.post(
      '/game/$matchId/abort',
      body: <String, dynamic>{'reason': reason},
    );
    return parseAbortMatchOutcome(response.data);
  }

  @override
  Future<void> joinHandChannel(String topic) =>
      _realtimeService.joinHandChannel(topic);

  @override
  Future<void> leaveHandChannel() => _realtimeService.leaveHandChannel();

  @override
  Future<void> leaveTableChannel() => _realtimeService.leaveTableChannel();

  @override
  Stream<RealtimeEventMessage> watchTableEvents(String tableId) =>
      _realtimeService.watchTableEvents(tableId);

  @override
  Stream<RealtimeEventMessage> watchHandEvents() =>
      _realtimeService.watchHandEvents();

  @override
  Stream<TablePresenceSnapshot> watchTablePresence(String tableId) =>
      _realtimeService.watchTablePresence(tableId);
}
