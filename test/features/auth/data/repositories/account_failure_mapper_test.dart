import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/core/auth/account_auth_models.dart';
import 'package:street_bridge/core/error/exceptions.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/features/auth/data/repositories/account_failure_mapper.dart';
import 'package:street_bridge/features/auth/domain/entities/auth_failure_codes.dart';

void main() {
  String? codeOf(String firebaseCode) =>
      mapAccountFailure(AccountAuthException(firebaseCode)).code;

  test('should normalize Firebase credential errors', () {
    expect(codeOf('email-already-in-use'), AuthFailureCodes.emailInUse);
    expect(codeOf('credential-already-in-use'), AuthFailureCodes.emailInUse);
    expect(codeOf('wrong-password'), AuthFailureCodes.invalidCredentials);
    expect(codeOf('invalid-credential'), AuthFailureCodes.invalidCredentials);
    expect(codeOf('user-not-found'), AuthFailureCodes.invalidCredentials);
    expect(codeOf('too-many-requests'), AuthFailureCodes.tooManyRequests);
    expect(codeOf('invalid-email'), AuthFailureCodes.invalidEmail);
    expect(codeOf('weak-password'), AuthFailureCodes.weakPassword);
    expect(
      codeOf('account-exists-with-different-credential'),
      AuthFailureCodes.accountExistsWithDifferentCredential,
    );
  });

  test('should normalize provider outcomes', () {
    expect(codeOf(AccountAuthException.cancelled), AuthFailureCodes.cancelled);
    expect(
      codeOf(AccountAuthException.providerUnavailable),
      AuthFailureCodes.providerUnavailable,
    );
    expect(codeOf('unauthorized-domain'), AuthFailureCodes.providerUnavailable);
    expect(codeOf('something-else'), 'UNAUTHORIZED');
  });

  test('should map network and platform errors to dedicated failures', () {
    expect(
      mapAccountFailure(const AccountAuthException('network-request-failed')),
      isA<NetworkFailure>(),
    );
    expect(
      mapAccountFailure(
        const AccountAuthException(AccountAuthException.unsupportedPlatform),
      ),
      isA<UnsupportedPlatformFailure>(),
    );
  });

  test('should delegate AppExceptions to the shared mapper', () {
    final failure = mapAccountFailure(
      const ServerException('taken', statusCode: 409, code: 'NICKNAME_TAKEN'),
    );

    expect(failure, isA<ServerFailure>());
    expect(failure.code, AuthFailureCodes.nicknameTaken);
  });
}
