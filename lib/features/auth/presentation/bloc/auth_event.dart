import 'package:equatable/equatable.dart';

/// Events processed by `AuthBloc`.
sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => const [];
}

/// Restores the persistent anonymous guest, ensures its profile, and connects
/// global Realtime.
final class BootstrapSessionRequested extends AuthEvent {
  const BootstrapSessionRequested();
}
