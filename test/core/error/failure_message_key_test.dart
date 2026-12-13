import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/core/error/failure_message_key.dart';
import 'package:street_bridge/core/error/failures.dart';

void main() {
  group('failureMessageKey', () {
    test('should map transport failures to their dedicated keys', () {
      expect(
        failureMessageKey(const NetworkFailure()),
        'common.errors.network',
      );
      expect(
        failureMessageKey(const UnsupportedPlatformFailure()),
        'common.errors.unsupported_platform',
      );
    });

    test('should map backend codes and ignore the English message', () {
      expect(
        failureMessageKey(
          const ServerFailure('Table is full.', code: 'TABLE_FULL'),
        ),
        'common.errors.codes.table_full',
      );
    });

    test('should map rules codes with or without the RULE_ prefix', () {
      const backend = RuleFailure('x', code: 'RULE_ILLEGAL_SEQUENCE');
      const local = RuleFailure('x', code: 'ILLEGAL_SEQUENCE');
      expect(
        failureMessageKey(backend),
        'common.errors.rules.illegal_sequence',
      );
      expect(failureMessageKey(local), 'common.errors.rules.illegal_sequence');
    });

    test('should reuse existing translations for aliased codes', () {
      expect(
        failureMessageKey(const ServerFailure('x', code: 'INVITE_EXPIRED')),
        'invite.expired',
      );
    });

    test('should fall back to the generic message for unknown or null', () {
      expect(failureMessageKey(null), FailureMessageKeys.generic);
      expect(
        failureMessageKey(const ServerFailure('boom', code: 'INTERNAL_ERROR')),
        FailureMessageKeys.generic,
      );
      expect(
        failureMessageKey(const CacheFailure('disk')),
        FailureMessageKeys.generic,
      );
    });
  });
}
