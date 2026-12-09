import 'package:equatable/equatable.dart';

/// Pure-Dart sealed failure hierarchy returned inside `Either<Failure, T>`.
sealed class Failure extends Equatable {
  const Failure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  List<Object?> get props => [code, message];
}

/// Network connectivity or transport timeout failure.
final class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'Network connection unavailable.'])
    : super(code: 'NETWORK_ERROR');
}

/// Authentication or invalid/expired Firebase JWT failure.
final class AuthFailure extends Failure {
  const AuthFailure(super.message, {super.code = 'UNAUTHORIZED'});
}

/// Backend API error mapped from a canonical `BackendErrorCode`.
final class ServerFailure extends Failure {
  const ServerFailure(super.message, {required super.code, this.statusCode});

  final int? statusCode;

  @override
  List<Object?> get props => [code, message, statusCode];
}

/// Optimistic concurrency mismatch (`409 VERSION_CONFLICT`) with optional
/// resync payload (`MultiplayerPlayerView` JSON or entity).
final class VersionConflictFailure extends Failure {
  const VersionConflictFailure(super.message, {this.resyncPayload})
    : super(code: 'VERSION_CONFLICT');

  final Object? resyncPayload;

  @override
  List<Object?> get props => [code, message, resyncPayload];
}

/// Gameplay move rejected because the match is currently paused (`409`).
final class MatchPausedFailure extends Failure {
  const MatchPausedFailure(super.message, {this.resyncPayload})
    : super(code: 'MATCH_PAUSED');

  final Object? resyncPayload;

  @override
  List<Object?> get props => [code, message, resyncPayload];
}

/// Street Bridge rules rejection (`422` or local rules validation).
final class RuleFailure extends Failure {
  const RuleFailure(super.message, {required super.code});
}

/// Local storage / Drift / SharedPreferences failure.
final class CacheFailure extends Failure {
  const CacheFailure(super.message) : super(code: 'CACHE_ERROR');
}

/// Raised on targets without Firebase Auth SDK support (e.g., Linux preview).
final class UnsupportedPlatformFailure extends Failure {
  const UnsupportedPlatformFailure([
    super.message =
        'Multiplayer authentication is not supported on this platform.',
  ]) : super(code: 'UNSUPPORTED_PLATFORM');
}
