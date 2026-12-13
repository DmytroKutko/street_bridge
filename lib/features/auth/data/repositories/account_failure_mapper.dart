import 'package:street_bridge/core/auth/account_auth_models.dart';
import 'package:street_bridge/core/error/error_mapper.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/features/auth/domain/entities/auth_failure_codes.dart';

/// Normalizes [AccountAuthException] (raw Firebase codes) and data-layer
/// `AppException`s into domain [Failure]s with [AuthFailureCodes].
Failure mapAccountFailure(Object error) {
  if (error is! AccountAuthException) {
    return mapExceptionToFailure(error);
  }
  if (error.code == 'network-request-failed') {
    return const NetworkFailure();
  }
  if (error.code == AccountAuthException.unsupportedPlatform) {
    return const UnsupportedPlatformFailure();
  }
  final message = error.message ?? 'Account authentication failed.';
  final code = switch (error.code) {
    'email-already-in-use' ||
    'credential-already-in-use' => AuthFailureCodes.emailInUse,
    'wrong-password' ||
    'invalid-credential' ||
    'invalid-login-credentials' ||
    'user-not-found' => AuthFailureCodes.invalidCredentials,
    'too-many-requests' => AuthFailureCodes.tooManyRequests,
    'invalid-email' => AuthFailureCodes.invalidEmail,
    'weak-password' => AuthFailureCodes.weakPassword,
    'requires-recent-login' => AuthFailureCodes.requiresRecentLogin,
    'account-exists-with-different-credential' =>
      AuthFailureCodes.accountExistsWithDifferentCredential,
    AccountAuthException.cancelled => AuthFailureCodes.cancelled,
    AccountAuthException.providerUnavailable ||
    'operation-not-allowed' ||
    // Web: the page origin is missing from Firebase Auth → Authorized domains.
    'unauthorized-domain' => AuthFailureCodes.providerUnavailable,
    _ => 'UNAUTHORIZED',
  };
  return AuthFailure(message, code: code);
}
