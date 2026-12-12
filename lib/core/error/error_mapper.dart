import 'package:street_bridge/core/error/exceptions.dart';
import 'package:street_bridge/core/error/failures.dart';

/// Maps typed data-layer [AppException] instances into domain [Failure]s.
Failure mapExceptionToFailure(Object error) {
  return switch (error) {
    final VersionConflictException e => VersionConflictFailure(
      e.message,
      resyncPayload: e.currentPlayerViewJson,
    ),
    final MatchPausedException e => MatchPausedFailure(
      e.message,
      resyncPayload: e.currentPlayerViewJson,
    ),
    final RuleException e => RuleFailure(
      e.message,
      code: e.code ?? 'RULE_ERROR',
    ),
    final AuthException e => AuthFailure(
      e.message,
      code: e.code ?? 'UNAUTHORIZED',
    ),
    final NetworkException e => NetworkFailure(e.message),
    final CacheException e => CacheFailure(e.message),
    final ServerException e => ServerFailure(
      e.message,
      code: e.code ?? 'INTERNAL_ERROR',
      statusCode: e.statusCode,
    ),
    _ => ServerFailure(error.toString(), code: 'INTERNAL_ERROR'),
  };
}
