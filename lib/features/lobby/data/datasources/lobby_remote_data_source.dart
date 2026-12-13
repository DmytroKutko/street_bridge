import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/error/exceptions.dart';
import 'package:street_bridge/core/network/realtime_connection_service.dart';
import 'package:street_bridge/core/network/supabase_edge_client.dart';
import 'package:street_bridge/features/lobby/data/datasources/lobby_event_parser.dart';
import 'package:street_bridge/features/lobby/data/dtos/lobby_dtos.dart';
import 'package:street_bridge/features/lobby/domain/entities/lobby_realtime_event.dart';

/// Stateless remote I/O contract for Street Bridge lobby HTTP & Realtime calls.
abstract interface class LobbyRemoteDataSource {
  Map<String, GlobalPresenceEntry> get latestGlobalPresence;

  Future<TableLobbyDto> createTable();

  Future<CurrentSessionContextDto> getCurrentSession();

  Future<List<PlayerSearchItemDto>> searchPlayers(
    String digits, {
    int limit = 20,
  });

  Future<TableLobbyDto> invitePlayer({
    required String tableId,
    required String inviteeUserId,
  });

  Future<TableLobbyDto> cancelInvite({
    required String tableId,
    required String inviteId,
  });

  Future<RespondInviteResponseDto> respondInvite({
    required String inviteId,
    required String action,
  });

  Future<TableLobbyDto> kickPlayer({
    required String tableId,
    required String targetUserId,
  });

  /// `POST /tables/:tableId/bots` — seats a server bot (host only).
  Future<TableLobbyDto> addBot(String tableId);

  Future<StartMatchResponseDto> startMatch(String tableId);

  Future<StartMatchResponseDto> playAgain(String tableId);

  Future<String> leaveTable(String tableId);

  Future<void> closeTable(String tableId);

  Future<void> joinTableChannel({
    required String tableId,
    required String userId,
    required String displayName,
    required int seatIndex,
  });

  Future<void> leaveTableChannel();

  Future<void> updateGlobalAvailability(String availability);

  Stream<LobbyRealtimeEvent> watchTableLobbyEvents(String tableId);
}

@LazySingleton(as: LobbyRemoteDataSource)
final class SupabaseLobbyRemoteDataSource implements LobbyRemoteDataSource {
  const SupabaseLobbyRemoteDataSource(this._edgeClient, this._realtimeService);

  final SupabaseEdgeClient _edgeClient;
  final RealtimeConnectionService _realtimeService;

  @override
  Map<String, GlobalPresenceEntry> get latestGlobalPresence =>
      _realtimeService.latestGlobalPresence;

  @override
  Future<TableLobbyDto> createTable() async {
    final response = await _edgeClient.post('/tables');
    return TableLobbyDto.fromJson(_requireMap(response.data, 'lobby'));
  }

  @override
  Future<CurrentSessionContextDto> getCurrentSession() async {
    final response = await _edgeClient.get('/tables/current');
    return CurrentSessionContextDto.fromJson(response.data);
  }

  @override
  Future<List<PlayerSearchItemDto>> searchPlayers(
    String digits, {
    int limit = 20,
  }) async {
    final response = await _edgeClient.get(
      '/profiles/search',
      queryParameters: <String, String>{'digits': digits, 'limit': '$limit'},
    );
    final rawItems = response.data['items'];
    if (rawItems is! List<dynamic>) {
      return const <PlayerSearchItemDto>[];
    }
    return rawItems
        .whereType<Map<String, dynamic>>()
        .map(PlayerSearchItemDto.fromJson)
        .toList(growable: false);
  }

  @override
  Future<TableLobbyDto> invitePlayer({
    required String tableId,
    required String inviteeUserId,
  }) async {
    final response = await _edgeClient.post(
      '/tables/$tableId/invites',
      body: <String, dynamic>{'invitee_user_id': inviteeUserId},
    );
    return TableLobbyDto.fromJson(_requireMap(response.data, 'lobby'));
  }

  @override
  Future<TableLobbyDto> cancelInvite({
    required String tableId,
    required String inviteId,
  }) async {
    final response = await _edgeClient.delete(
      '/tables/$tableId/invites/$inviteId',
    );
    return TableLobbyDto.fromJson(_requireMap(response.data, 'lobby'));
  }

  @override
  Future<RespondInviteResponseDto> respondInvite({
    required String inviteId,
    required String action,
  }) async {
    final response = await _edgeClient.post(
      '/tables/invites/$inviteId/respond',
      body: <String, dynamic>{'action': action},
    );
    return RespondInviteResponseDto.fromJson(response.data);
  }

  @override
  Future<TableLobbyDto> kickPlayer({
    required String tableId,
    required String targetUserId,
  }) async {
    final response = await _edgeClient.post(
      '/tables/$tableId/kick',
      body: <String, dynamic>{'target_user_id': targetUserId},
    );
    return TableLobbyDto.fromJson(_requireMap(response.data, 'lobby'));
  }

  @override
  Future<TableLobbyDto> addBot(String tableId) async {
    final response = await _edgeClient.post(
      '/tables/$tableId/bots',
      body: const <String, dynamic>{},
    );
    return TableLobbyDto.fromJson(_requireMap(response.data, 'lobby'));
  }

  @override
  Future<StartMatchResponseDto> startMatch(String tableId) async {
    final response = await _edgeClient.post('/tables/$tableId/start');
    return StartMatchResponseDto.fromJson(response.data);
  }

  @override
  Future<StartMatchResponseDto> playAgain(String tableId) async {
    final response = await _edgeClient.post('/tables/$tableId/play-again');
    return StartMatchResponseDto.fromJson(response.data);
  }

  @override
  Future<String> leaveTable(String tableId) async {
    final response = await _edgeClient.post('/tables/$tableId/leave');
    final outcome = response.data['outcome'];
    if (outcome is! String) {
      throw const ServerException(
        'Missing leave outcome in response.',
        statusCode: 500,
        code: 'INTERNAL_ERROR',
      );
    }
    return outcome;
  }

  @override
  Future<void> closeTable(String tableId) async {
    await _edgeClient.post('/tables/$tableId/close');
  }

  @override
  Future<void> joinTableChannel({
    required String tableId,
    required String userId,
    required String displayName,
    required int seatIndex,
  }) {
    return _realtimeService.joinTableChannel(
      tableId: tableId,
      userId: userId,
      displayName: displayName,
      seatIndex: seatIndex,
    );
  }

  @override
  Future<void> leaveTableChannel() => _realtimeService.leaveTableChannel();

  @override
  Future<void> updateGlobalAvailability(String availability) =>
      _realtimeService.updateGlobalAvailability(availability);

  @override
  Stream<LobbyRealtimeEvent> watchTableLobbyEvents(String tableId) {
    return _realtimeService
        .watchTableEvents(tableId)
        .map(
          (message) =>
              parseLobbyRealtimeMessage(tableId: tableId, message: message),
        )
        .where((event) => event != null)
        .cast<LobbyRealtimeEvent>();
  }

  Map<String, dynamic> _requireMap(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value is Map<String, dynamic>) {
      return value;
    }
    throw ServerException(
      'Missing "$key" object in Edge Function response.',
      statusCode: 500,
      code: 'INTERNAL_ERROR',
    );
  }
}
