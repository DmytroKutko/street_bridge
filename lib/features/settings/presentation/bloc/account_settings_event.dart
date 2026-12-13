import 'package:equatable/equatable.dart';

/// Events processed by `AccountSettingsBloc` (Options → Account section).
sealed class AccountSettingsEvent extends Equatable {
  const AccountSettingsEvent();

  @override
  List<Object?> get props => const [];
}

/// Loads the identity snapshot and observes the biometric toggle.
final class AccountSettingsStarted extends AccountSettingsEvent {
  const AccountSettingsStarted();
}

final class BiometricUnlockToggled extends AccountSettingsEvent {
  const BiometricUnlockToggled({required this.enabled, this.reason = ''});

  final bool enabled;

  /// Localized system prompt text shown when enabling.
  final String reason;

  @override
  List<Object?> get props => [enabled, reason];
}

final class VerificationEmailResendRequested extends AccountSettingsEvent {
  const VerificationEmailResendRequested();
}

/// Opens / closes the "Log out?" confirmation.
final class LogoutConfirmationToggled extends AccountSettingsEvent {
  const LogoutConfirmationToggled({required this.isOpen});

  final bool isOpen;

  @override
  List<Object?> get props => [isOpen];
}

final class LogoutConfirmed extends AccountSettingsEvent {
  const LogoutConfirmed();
}
