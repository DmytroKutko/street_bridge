import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:street_bridge/core/auth/account_auth_models.dart';
import 'package:street_bridge/core/crash/expected_errors.dart';
import 'package:street_bridge/core/error/exceptions.dart';

void main() {
  final offline = FirebaseException(
    plugin: 'auth',
    code: 'network-request-failed',
  );

  test('should treat offline, input and regular rejections as expected', () {
    for (final error in <Object>[
      const NetworkException('offline'),
      TimeoutException('slow'),
      ClientException('reset'),
      offline,
      AuthException('no session', code: 'UNAUTHORIZED', cause: offline),
      const AuthException('Linux', code: 'UNSUPPORTED_PLATFORM'),
      const AccountAuthException('wrong-password'),
      const AccountAuthException(AccountAuthException.cancelled),
      const RuleException('illegal', code: 'RULE_ILLEGAL_SEQUENCE'),
      const VersionConflictException('stale'),
      const MatchPausedException('paused'),
      const ServerException('full', statusCode: 409, code: 'TABLE_FULL'),
      const ServerException('bad', statusCode: 400, code: 'VALIDATION_ERROR'),
    ]) {
      expect(isExpectedError(error), isTrue, reason: '$error');
    }
  });

  test('should treat defects and backend outages as unexpected', () {
    for (final error in <Object>[
      const ServerException('down', statusCode: 503, code: 'INTERNAL_ERROR'),
      const ServerException('html', statusCode: 404, code: 'INTERNAL_ERROR'),
      const AuthException('rejected token', code: 'UNAUTHORIZED'),
      const AccountAuthException(AccountAuthException.providerUnavailable),
      const CacheException('disk'),
      const FormatException('json'),
      StateError('bug'),
      Exception('unknown'),
    ]) {
      expect(isExpectedError(error), isFalse, reason: '$error');
    }
  });
}
