import 'package:equatable/equatable.dart';
import 'package:street_bridge/features/lobby/domain/entities/table_lobby.dart';
import 'package:street_bridge/features/menu/domain/entities/project_link.dart';

/// Events processed by `MenuBloc`.
sealed class MenuEvent extends Equatable {
  const MenuEvent();

  @override
  List<Object?> get props => const [];
}

/// Loads initial guest identity, app version, active session/paused match,
/// and starts reactive watchers for connection status and `user:<uid>` events.
final class MenuStarted extends MenuEvent {
  const MenuStarted();
}

/// Creates a new private invite-only table (`droppable`).
final class CreateTableRequested extends MenuEvent {
  const CreateTableRequested();
}

/// Navigates back to the open table the guest is still seated at.
final class ReturnToTableRequested extends MenuEvent {
  const ReturnToTableRequested();
}

/// Resumes the player's paused multiplayer match (`droppable`).
final class ReconnectMatchRequested extends MenuEvent {
  const ReconnectMatchRequested();
}

/// Leaves the paused/active table directly from Main Menu (`droppable`).
final class LeavePausedMatchRequested extends MenuEvent {
  const LeavePausedMatchRequested();
}

/// Accepts or declines an incoming table invitation (`droppable`).
final class RespondInviteRequested extends MenuEvent {
  const RespondInviteRequested({required this.inviteId, required this.action});

  final String inviteId;
  final InviteResponseAction action;

  @override
  List<Object?> get props => [inviteId, action];
}

/// Dismisses an open incoming invitation after its client countdown expires.
final class IncomingInviteExpired extends MenuEvent {
  const IncomingInviteExpired(this.inviteId);

  final String inviteId;

  @override
  List<Object?> get props => [inviteId];
}

/// Opens or closes the Midnight Club Options modal.
final class OptionsModalToggled extends MenuEvent {
  const OptionsModalToggled({required this.isOpen});

  final bool isOpen;

  @override
  List<Object?> get props => [isOpen];
}

/// Leaves any active table and disconnects Realtime presence, keeping the
/// persistent guest identity (`droppable`).
final class ExitAppRequested extends MenuEvent {
  const ExitAppRequested();
}

/// Opens a public project page in a new browser tab (`droppable`).
final class ProjectLinkRequested extends MenuEvent {
  const ProjectLinkRequested(this.link);

  final ProjectLink link;

  @override
  List<Object?> get props => [link];
}

/// Clears the one-shot `navigateToTableId` navigation signal after routing.
final class MenuNavigationConsumed extends MenuEvent {
  const MenuNavigationConsumed();
}

/// Clears one-shot toast/error notifications after presentation.
final class MenuToastConsumed extends MenuEvent {
  const MenuToastConsumed();
}
