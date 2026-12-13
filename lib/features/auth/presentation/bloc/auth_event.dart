import 'package:equatable/equatable.dart';

/// Events processed by `AuthBloc`.
sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => const [];
}

/// Restores the persisted session (guest or registered), unlocking it with
/// biometrics first when enabled, ensures its profile, and connects global
/// Realtime.
final class BootstrapSessionRequested extends AuthEvent {
  const BootstrapSessionRequested({this.unlockReason = ''});

  /// Localized system biometric prompt text.
  final String unlockReason;

  @override
  List<Object?> get props => [unlockReason];
}

/// Retries the biometric / device PIN unlock from the locked splash.
final class BiometricUnlockRequested extends AuthEvent {
  const BiometricUnlockRequested({required this.reason});

  final String reason;

  @override
  List<Object?> get props => [reason];
}

/// "Sign in again" from the locked splash: signs out and starts a new guest.
final class LockedSignOutRequested extends AuthEvent {
  const LockedSignOutRequested();
}

/// Answer to the one-time "Sign in with Face ID / fingerprint?" offer.
final class BiometricOfferDecided extends AuthEvent {
  const BiometricOfferDecided({required this.enable, this.reason = ''});

  final bool enable;

  /// Localized system prompt text shown when [enable] is `true`.
  final String reason;

  @override
  List<Object?> get props => [enable, reason];
}
