import 'package:equatable/equatable.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';

/// User and Realtime events handled by `LobbyBloc`.
sealed class LobbyEvent extends Equatable {
  const LobbyEvent();

  @override
  List<Object?> get props => const [];
}

/// Loads initial session state (when needed) and subscribes to `table:<tableId>`.
final class LobbySubscribed extends LobbyEvent {
  const LobbySubscribed({
    required this.tableId,
    this.initialLobby,
    this.currentUserId,
  });

  final String tableId;
  final TableLobby? initialLobby;
  final String? currentUserId;

  @override
  List<Object?> get props => [tableId, initialLobby, currentUserId];
}

/// Triggered on every numeric digit edit in the invite picker (from the 1st digit).
final class SearchDigitsChanged extends LobbyEvent {
  const SearchDigitsChanged(this.digits);

  final String digits;

  @override
  List<Object?> get props => [digits];
}

/// Opens or closes the live player invite picker dropdown.
final class PickerToggled extends LobbyEvent {
  const PickerToggled({this.isOpen});

  final bool? isOpen;

  @override
  List<Object?> get props => [isOpen];
}

/// Sends a private table invitation to an online player (`droppable`).
final class InvitePlayerRequested extends LobbyEvent {
  const InvitePlayerRequested(this.inviteeUserId);

  final String inviteeUserId;

  @override
  List<Object?> get props => [inviteeUserId];
}

/// Cancels a pending table invitation (`droppable`).
final class CancelInviteRequested extends LobbyEvent {
  const CancelInviteRequested(this.inviteId);

  final String inviteId;

  @override
  List<Object?> get props => [inviteId];
}

/// Kicks a seated guest player from the table (`droppable`, host only).
final class KickPlayerRequested extends LobbyEvent {
  const KickPlayerRequested(this.targetUserId);

  final String targetUserId;

  @override
  List<Object?> get props => [targetUserId];
}

/// Seats a server-driven bot in the next open slot (`droppable`, host only).
final class AddBotRequested extends LobbyEvent {
  const AddBotRequested();
}

/// Closes the one-time "Playing with bots" notice.
final class BotsNoticeDismissed extends LobbyEvent {
  const BotsNoticeDismissed();
}

/// Starts a new Street Bridge match once `>= 2` players are seated (`droppable`).
final class StartMatchRequested extends LobbyEvent {
  const StartMatchRequested();
}

/// Starts a rematch preserving seated players and `tableLosses` (`droppable`).
final class PlayAgainRequested extends LobbyEvent {
  const PlayAgainRequested();
}

/// Leaves the table as a seated player (`droppable`).
final class LeaveTableRequested extends LobbyEvent {
  const LeaveTableRequested();
}

/// Closes the table and returns all seated players to Main Menu (`droppable`).
final class CloseTableRequested extends LobbyEvent {
  const CloseTableRequested();
}

/// Applies an externally refreshed [TableLobby] snapshot directly to BLoC state.
final class LobbySnapshotUpdated extends LobbyEvent {
  const LobbySnapshotUpdated(this.lobby);

  final TableLobby lobby;

  @override
  List<Object?> get props => [lobby];
}
