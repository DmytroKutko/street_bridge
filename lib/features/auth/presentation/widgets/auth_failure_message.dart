import 'package:easy_localization/easy_localization.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/localization/failure_message.dart';
import 'package:street_bridge/features/auth/domain/entities/auth_failure_codes.dart';

/// Localized, user-facing text for account-flow failures.
String authFailureMessage(Failure failure) {
  if (failure is NetworkFailure) return 'common.errors.network'.tr();
  return switch (failure.code) {
    AuthFailureCodes.emailInUse => 'account.errors.email_in_use'.tr(),
    AuthFailureCodes.invalidCredentials =>
      'account.errors.invalid_credentials'.tr(),
    AuthFailureCodes.weakPassword => 'account.errors.weak_password'.tr(),
    AuthFailureCodes.invalidEmail => 'account.errors.invalid_email'.tr(),
    AuthFailureCodes.tooManyRequests => 'account.errors.too_many_requests'.tr(),
    AuthFailureCodes.providerUnavailable =>
      'account.errors.provider_unavailable'.tr(),
    AuthFailureCodes.accountExistsWithDifferentCredential =>
      'account.errors.different_credential'.tr(),
    AuthFailureCodes.nicknameTaken => 'account.errors.nickname_taken'.tr(),
    AuthFailureCodes.nicknameInvalid => 'account.errors.nickname_invalid'.tr(),
    _ => failureMessage(failure),
  };
}

/// Whether the failure is a silent user cancellation (no message needed).
bool isCancelledFailure(Failure? failure) =>
    failure?.code == AuthFailureCodes.cancelled;
