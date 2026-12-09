/// Base typed exception thrown exclusively by `data` layer DataSources.
///
/// Repositories catch [AppException] subclasses and map them into pure-Dart
/// `Failure` values returned inside `Either<Failure, T>`.
sealed class AppException implements Exception {
  const AppException(this.message, {this.code, this.cause});

  final String message;
  final String? code;
  final Object? cause;

  @override
  String toString() => 'AppException(code: $code, message: $message)';
}

/// Thrown when a Supabase Edge Function or PostgREST request fails with 4xx/5xx.
final class ServerException extends AppException {
  const ServerException(
    super.message, {
    required this.statusCode,
    super.code,
    this.details,
    super.cause,
  });

  final int statusCode;
  final Map<String, dynamic>? details;
}

/// Thrown when the backend rejects a move due to `409 VERSION_CONFLICT`.
final class VersionConflictException extends AppException {
  const VersionConflictException(
    super.message, {
    this.currentPlayerViewJson,
    super.cause,
  }) : super(code: 'VERSION_CONFLICT');

  final Map<String, dynamic>? currentPlayerViewJson;
}

/// Thrown when a gameplay command is rejected due to `409 MATCH_PAUSED`.
final class MatchPausedException extends AppException {
  const MatchPausedException(
    super.message, {
    this.currentPlayerViewJson,
    super.cause,
  }) : super(code: 'MATCH_PAUSED');

  final Map<String, dynamic>? currentPlayerViewJson;
}

/// Thrown when the backend rules engine rejects a command with `422 RULE_*`.
final class RuleException extends AppException {
  const RuleException(super.message, {required super.code, super.cause});
}

/// Thrown on transport/DNS/timeout/socket errors before receiving an HTTP reply.
final class NetworkException extends AppException {
  const NetworkException(super.message, {super.cause})
    : super(code: 'NETWORK_ERROR');
}

/// Thrown on Firebase Anonymous Auth or JWT token retrieval errors.
final class AuthException extends AppException {
  const AuthException(super.message, {super.code, super.cause});
}

/// Thrown on local Drift SQLite, SharedPreferences, or SecureStorage failures.
final class CacheException extends AppException {
  const CacheException(super.message, {super.cause})
    : super(code: 'CACHE_ERROR');
}
