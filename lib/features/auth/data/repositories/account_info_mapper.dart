import 'package:street_bridge/core/auth/account_auth_models.dart';
import 'package:street_bridge/features/auth/domain/entities/account_info.dart';

/// Maps the SDK-free Firebase snapshot onto the domain [AccountInfo].
AccountInfo? accountInfoFromIdentity(AuthIdentity? identity) {
  if (identity == null) {
    return null;
  }
  final providers = identity.providerIds;
  final AccountSignInMethod method;
  if (identity.isAnonymous) {
    method = AccountSignInMethod.anonymous;
  } else if (providers.contains('google.com')) {
    method = AccountSignInMethod.google;
  } else if (providers.contains('apple.com')) {
    method = AccountSignInMethod.apple;
  } else if (providers.contains('password')) {
    method = AccountSignInMethod.password;
  } else {
    method = AccountSignInMethod.other;
  }
  return AccountInfo(
    uid: identity.uid,
    method: method,
    email: identity.email,
    emailVerified: identity.emailVerified,
  );
}
