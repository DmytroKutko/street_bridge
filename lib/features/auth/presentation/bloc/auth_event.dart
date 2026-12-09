import 'package:equatable/equatable.dart';

/// Events processed by `AuthBloc`.
sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => const [];
}

/// Triggers cold-start anonymous authentication, profile ensure, and global
/// Realtime connection.
final class BootstrapSessionRequested extends AuthEvent {
  const BootstrapSessionRequested();
}

/// Signs out the active anonymous guest and disconnects global Realtime presence.
final class ExitAppRequested extends AuthEvent {
  const ExitAppRequested();
}
