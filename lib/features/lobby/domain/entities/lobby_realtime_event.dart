import 'package:equatable/equatable.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';

/// Server-authoritative Realtime events relevant while inside a table lobby.
sealed class LobbyRealtimeEvent extends Equatable {
  const LobbyRealtimeEvent();
}

/// Emitted whenever seats, pending invites, or table status change (`table_updated`).
final class LobbyUpdatedEvent extends LobbyRealtimeEvent {
  const LobbyUpdatedEvent({required this.lobby});

  final TableLobby lobby;

  @override
  List<Object?> get props => [lobby];
}

/// Emitted when the host closes/leaves or disconnects permanently (`table_closed`).
final class TableClosedEvent extends LobbyRealtimeEvent {
  const TableClosedEvent({required this.tableId, required this.reason});

  final String tableId;
  final String reason;

  @override
  List<Object?> get props => [tableId, reason];
}

/// Emitted when the host kicks a seated guest (`player_kicked`).
final class PlayerKickedEvent extends LobbyRealtimeEvent {
  const PlayerKickedEvent({
    required this.tableId,
    required this.kickedUserId,
    required this.displayName,
  });

  final String tableId;
  final String kickedUserId;
  final String displayName;

  @override
  List<Object?> get props => [tableId, kickedUserId, displayName];
}

/// Emitted when the host launches a match (`match_started`).
final class MatchStartedEvent extends LobbyRealtimeEvent {
  const MatchStartedEvent({
    required this.tableId,
    required this.matchId,
    required this.matchNumber,
    required this.stateVersion,
  });

  final String tableId;
  final String matchId;
  final int matchNumber;
  final int stateVersion;

  @override
  List<Object?> get props => [tableId, matchId, matchNumber, stateVersion];
}

/// Emitted when an invited player declines an invite (`invite_declined`).
final class InviteDeclinedEvent extends LobbyRealtimeEvent {
  const InviteDeclinedEvent({required this.inviteeDisplayName});

  final String inviteeDisplayName;

  @override
  List<Object?> get props => [inviteeDisplayName];
}

/// Emitted when a match is aborted and remaining players return to waiting lobby (`match_aborted`).
final class LobbyMatchAbortedEvent extends LobbyRealtimeEvent {
  const LobbyMatchAbortedEvent({
    required this.removedUserIds,
    required this.lobby,
  });

  final List<String> removedUserIds;
  final TableLobby lobby;

  @override
  List<Object?> get props => [removedUserIds, lobby];
}
