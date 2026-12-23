import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/core/auth/account_auth_models.dart';
import 'package:street_bridge/core/crash/crash_report_sanitizer.dart';
import 'package:street_bridge/core/error/exceptions.dart';

void main() {
  group('describeErrorForReport', () {
    test(
      'should give the type, code and cause of app exceptions, no message',
      () {
        expect(
          describeErrorForReport(
            ServerException(
              'Player Dima has 7H',
              statusCode: 500,
              code: 'INTERNAL_ERROR',
              cause: FirebaseException(
                plugin: 'auth',
                code: 'internal-error',
                message: 'secret',
              ),
            ),
          ),
          'ServerException(INTERNAL_ERROR, HTTP 500) '
          'caused by FirebaseException(auth/internal-error)',
        );
        expect(
          describeErrorForReport(
            const AccountAuthException('internal-error', message: 'a@b.com'),
          ),
          'AccountAuthException(internal-error)',
        );
      },
    );

    test('should drop parsed sources and invalid values', () {
      expect(
        describeErrorForReport(
          const FormatException('Unexpected character', '{"hand":["7H"]}', 3),
        ),
        'FormatException: Unexpected character',
      );
      expect(
        describeErrorForReport(ArgumentError.value('7H', 'value', 'Unknown')),
        'ArgumentError(value): Unknown',
      );
    });

    test('should keep the first line of programming errors', () {
      expect(
        describeErrorForReport(StateError('No element\nmore')),
        'StateError: Bad state: No element',
      );
    });

    test('should reduce unknown exceptions to their type', () {
      expect(describeErrorForReport(Exception('nickname Dima')), '_Exception');
    });
  });

  group('scrubReportText', () {
    const uid = 'aB3dE5gH7jK9mN1pQ2rS4tU6vW8x';

    for (final (input, expected) in [
      ('mail john.doe+1@example.co.uk now', 'mail <redacted> now'),
      ('Bearer eyJhbGci.eyJzdWIi.c2ln', 'Bearer <redacted>'),
      ('id 0b9f1d4e-1c2b-4a5d-8e6f-001122334455', 'id <redacted>'),
      ('topic user:$uid closed', 'topic user:<redacted> closed'),
      ('profile $uid missing', 'profile <redacted> missing'),
      ('Guest_1234 left', 'Guest_<redacted> left'),
    ]) {
      test('should hide personal data in "$input"', () {
        expect(scrubReportText(input), expected);
      });
    }

    test('should keep ordinary technical text', () {
      const text = '[SettingsRepository] Failed to persist sfxEnabled=true';
      expect(scrubReportText(text), text);
      expect(
        scrubReportText('ensureGuestSessionAndProfile failed'),
        'ensureGuestSessionAndProfile failed',
      );
    });
  });
}
