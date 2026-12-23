import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' show ClientException;
import 'package:street_bridge/core/auth/account_auth_models.dart';
import 'package:street_bridge/core/error/exceptions.dart';

/// Firebase codes caused by the player or the connection, not by a defect.
const Set<String> _expectedAuthCodes = {
  'network-request-failed',
  'unavailable',
  'too-many-requests',
  'email-already-in-use',
  'credential-already-in-use',
  'account-exists-with-different-credential',
  'wrong-password',
  'invalid-credential',
  'invalid-login-credentials',
  'invalid-email',
  'weak-password',
  'user-not-found',
  'user-disabled',
  'user-token-expired',
  'requires-recent-login',
  AccountAuthException.cancelled,
  AccountAuthException.unsupportedPlatform,
};

/// Whether a handled [error] is a normal outcome (offline, wrong input, a
/// regular server or rules rejection) and must not become a crash report.
///
/// Backend `5xx`, unreadable responses, local storage failures, a rejected
/// session (`401` after a token refresh) and programming errors are unexpected.
bool isExpectedError(Object error) {
  return switch (error) {
    NetworkException() ||
    VersionConflictException() ||
    MatchPausedException() ||
    RuleException() ||
    TimeoutException() ||
    ClientException() => true,
    // An unreadable body keeps its 4xx status but is not a regular rejection.
    final ServerException e =>
      e.statusCode >= 400 && e.statusCode < 500 && e.code != 'INTERNAL_ERROR',
    final AuthException e =>
      e.code == 'UNSUPPORTED_PLATFORM' ||
          (e.cause != null && isExpectedError(e.cause!)),
    final AccountAuthException e => _expectedAuthCodes.contains(e.code),
    final FirebaseException e => _expectedAuthCodes.contains(e.code),
    _ => false,
  };
}
