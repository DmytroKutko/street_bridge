import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/features/auth/domain/entities/guest_profile.dart';

part 'auth_state.freezed.dart';

/// Lifecycle states of the cold-start session bootstrap.
enum AuthStatus {
  initial,
  loading,

  /// Registered session waiting for biometric / device PIN unlock.
  locked,

  /// Registered Firebase account without a registered nickname yet.
  needsNickname,

  /// Session ready; the one-time biometric opt-in must be answered first.
  offerBiometrics,
  authenticated,
  failure,
}

/// Single immutable state emitted by `AuthBloc`.
@freezed
abstract class AuthState with _$AuthState {
  const factory AuthState({
    @Default(AuthStatus.initial) AuthStatus status,

    /// Device-cached profile while [AuthStatus.loading], then the authoritative
    /// `/profiles/ensure` profile once [AuthStatus.authenticated].
    GuestProfile? profile,

    /// The player declined the biometric offer (show the "change it anytime
    /// in Settings" hint on the menu).
    @Default(false) bool biometricDeclined,

    /// Enabling biometric unlock was not confirmed by the system prompt.
    @Default(false) bool biometricEnableFailed,
    Failure? failure,
  }) = _AuthState;
}
