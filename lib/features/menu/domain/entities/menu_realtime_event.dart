import 'package:equatable/equatable.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';

/// Real-time Broadcast events delivered on the signed-in user's `user:<uid>` channel.
sealed class MenuRealtimeEvent extends Equatable {
  const MenuRealtimeEvent();

  @override
  List<Object?> get props => const [];
}

/// Emitted when another host sends a private table invitation to this player.
final class InviteReceivedMenuEvent extends MenuRealtimeEvent {
  const InviteReceivedMenuEvent(this.invite);

  final TableInvite invite;

  @override
  List<Object?> get props => [invite];
}

/// Emitted when a host cancels an outstanding invitation (or starts their table).
final class InviteCancelledMenuEvent extends MenuRealtimeEvent {
  const InviteCancelledMenuEvent(this.inviteId);

  final String inviteId;

  @override
  List<Object?> get props => [inviteId];
}

/// Emitted when the host kicks this player from a table.
final class PlayerKickedMenuEvent extends MenuRealtimeEvent {
  const PlayerKickedMenuEvent(this.tableId);

  final String tableId;

  @override
  List<Object?> get props => [tableId];
}
