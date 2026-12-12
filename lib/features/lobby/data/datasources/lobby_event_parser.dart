import 'package:street_bridge/core/network/realtime_connection_service.dart';
import 'package:street_bridge/features/lobby/data/dtos/lobby_dtos.dart';
import 'package:street_bridge/features/lobby/domain/entities/lobby_realtime_event.dart';

/// Parses raw `table:<tableId>` Realtime Broadcast messages into typed
/// [LobbyRealtimeEvent] instances, ignoring unrelated gameplay or foreign-table events.
LobbyRealtimeEvent? parseLobbyRealtimeMessage({
  required String tableId,
  required RealtimeEventMessage message,
}) {
  final payload = message.payload;
  try {
    return switch (message.event) {
      'table_updated' => _parseTableUpdated(tableId, payload),
      'table_closed' => _parseTableClosed(tableId, payload),
      'player_kicked' => _parsePlayerKicked(tableId, payload),
      'match_started' => _parseMatchStarted(tableId, payload),
      'invite_declined' => _parseInviteDeclined(tableId, payload),
      'match_aborted' => _parseMatchAborted(tableId, payload),
      _ => null,
    };
  } on Object {
    return null;
  }
}

LobbyRealtimeEvent? _parseTableUpdated(
  String tableId,
  Map<String, dynamic> payload,
) {
  final lobbyMap = payload['lobby'];
  if (lobbyMap is! Map<String, dynamic>) {
    return null;
  }
  final lobby = TableLobbyDto.fromJson(lobbyMap).toEntity();
  if (lobby.tableId != tableId) {
    return null;
  }
  return LobbyUpdatedEvent(lobby: lobby);
}

LobbyRealtimeEvent? _parseTableClosed(
  String tableId,
  Map<String, dynamic> payload,
) {
  final eventTableId = payload['table_id'] as String?;
  if (eventTableId != null && eventTableId != tableId) {
    return null;
  }
  return TableClosedEvent(
    tableId: eventTableId ?? tableId,
    reason: payload['reason'] as String? ?? 'host_closed',
  );
}

LobbyRealtimeEvent? _parsePlayerKicked(
  String tableId,
  Map<String, dynamic> payload,
) {
  final eventTableId = payload['table_id'] as String?;
  if (eventTableId != null && eventTableId != tableId) {
    return null;
  }
  final kickedUserId =
      (payload['user_id'] ?? payload['kicked_user_id']) as String?;
  if (kickedUserId == null || kickedUserId.isEmpty) {
    return null;
  }
  return PlayerKickedEvent(
    tableId: eventTableId ?? tableId,
    kickedUserId: kickedUserId,
    displayName: payload['display_name'] as String? ?? '',
  );
}

LobbyRealtimeEvent? _parseMatchStarted(
  String tableId,
  Map<String, dynamic> payload,
) {
  final eventTableId = payload['table_id'] as String?;
  if (eventTableId != null && eventTableId != tableId) {
    return null;
  }
  final matchId = payload['match_id'] as String?;
  if (matchId == null || matchId.isEmpty) {
    return null;
  }
  return MatchStartedEvent(
    tableId: eventTableId ?? tableId,
    matchId: matchId,
    matchNumber: (payload['match_number'] as num?)?.toInt() ?? 1,
    stateVersion: (payload['state_version'] as num?)?.toInt() ?? 1,
  );
}

LobbyRealtimeEvent? _parseInviteDeclined(
  String tableId,
  Map<String, dynamic> payload,
) {
  final eventTableId = payload['table_id'] as String?;
  if (eventTableId != null && eventTableId != tableId) {
    return null;
  }
  return InviteDeclinedEvent(
    inviteeDisplayName: payload['invitee_display_name'] as String? ?? '',
  );
}

LobbyRealtimeEvent? _parseMatchAborted(
  String tableId,
  Map<String, dynamic> payload,
) {
  final eventTableId = payload['table_id'] as String?;
  if (eventTableId != null && eventTableId != tableId) {
    return null;
  }
  final lobbyMap = payload['lobby'];
  if (lobbyMap is! Map<String, dynamic>) {
    return null;
  }
  final removedRaw = payload['removed_user_ids'];
  final removedIds = removedRaw is List<dynamic>
      ? removedRaw.whereType<String>().toList(growable: false)
      : const <String>[];
  return LobbyMatchAbortedEvent(
    removedUserIds: removedIds,
    lobby: TableLobbyDto.fromJson(lobbyMap).toEntity(),
  );
}
