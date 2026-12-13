/// Canonical `AuthFailure.code` / `ServerFailure.code` values used by the
/// account flows (Firebase error codes are normalized to these in `data/`).
abstract final class AuthFailureCodes {
  static const String emailInUse = 'EMAIL_IN_USE';
  static const String invalidCredentials = 'INVALID_CREDENTIALS';
  static const String weakPassword = 'WEAK_PASSWORD';
  static const String invalidEmail = 'INVALID_EMAIL';
  static const String tooManyRequests = 'TOO_MANY_REQUESTS';
  static const String cancelled = 'CANCELLED';
  static const String providerUnavailable = 'PROVIDER_UNAVAILABLE';
  static const String accountExistsWithDifferentCredential =
      'ACCOUNT_EXISTS_WITH_DIFFERENT_CREDENTIAL';
  static const String requiresRecentLogin = 'REQUIRES_RECENT_LOGIN';
  static const String biometricFailed = 'BIOMETRIC_FAILED';
  static const String biometricUnavailable = 'BIOMETRIC_UNAVAILABLE';

  // Backend codes (Edge Function `profiles`).
  static const String registrationRequired = 'REGISTRATION_REQUIRED';
  static const String nicknameInvalid = 'NICKNAME_INVALID';
  static const String nicknameTaken = 'NICKNAME_TAKEN';
  static const String alreadyRegistered = 'ALREADY_REGISTERED';
  static const String guestTokenInvalid = 'GUEST_TOKEN_INVALID';
  static const String guestAlreadyMerged = 'GUEST_ALREADY_MERGED';
}
