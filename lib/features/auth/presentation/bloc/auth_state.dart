import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/features/auth/domain/entities/guest_profile.dart';

part 'auth_state.freezed.dart';

/// Lifecycle states for the persistent anonymous guest bootstrap.
enum AuthStatus { initial, loading, authenticated, failure }

/// Single immutable state emitted by `AuthBloc`.
@freezed
abstract class AuthState with _$AuthState {
  const factory AuthState({
    @Default(AuthStatus.initial) AuthStatus status,

    /// Device-cached profile while [AuthStatus.loading], then the authoritative
    /// `/profiles/ensure` profile once [AuthStatus.authenticated].
    GuestProfile? profile,
    Failure? failure,
  }) = _AuthState;
}
