import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/config/app_flavor.dart';
import 'package:street_bridge/core/crash/crash_reporting_service.dart';

class _MockCrashlytics extends Mock implements FirebaseCrashlytics;

void main() {
  late _MockCrashlytics crashlytics;

  setUp(() {
    crashlytics = _MockCrashlytics();
    when(() => crashlytics.setCrashlyticsCollectionEnabled(any()))
        .thenAnswer((_) async {});
    when(() => crashlytics.setCustomKey(any(), any())).thenAnswer((_) async {});
    when(
      () => crashlytics.recordError(
        any<dynamic>(),
        any(),
        reason: any<dynamic>(named: 'reason'),
        printDetails: any(named: 'printDetails'),
        fatal: any(named: 'fatal'),
      ),
    ).thenAnswer((_) async {});
  });

  Future<CrashReportingService> create({
    bool isWeb = false,
    TargetPlatform platform = TargetPlatform.android,
    bool collect = true,
  }) => FirebaseCrashReportingService.create(
    AppFlavor.prod,
    crashlytics: crashlytics,
    isWeb: isWeb,
    platform: platform,
    collect: collect,
  );

  void verifyRecorded(String error, {required bool fatal, String? reason}) {
    verify(
      () => crashlytics.recordError(
        error,
        any(),
        reason: reason,
        printDetails: false,
        fatal: fatal,
      ),
    ).called(1);
  }

  group('shouldCollect', () {
    bool collects(
      AppFlavor flavor, {
      bool isDebug = false,
      bool enabledInDev = false,
    }) => FirebaseCrashReportingService.shouldCollect(
      flavor: flavor,
      isDebug: isDebug,
      enabledInDev: enabledInDev,
    );

    test('should collect in non-debug prod builds only by default', () {
      expect(collects(AppFlavor.prod), isTrue);
      expect(collects(AppFlavor.dev), isFalse);
    });

    test('should collect in dev when it is opted in', () {
      expect(collects(AppFlavor.dev, enabledInDev: true), isTrue);
    });

    test('should never collect in debug builds', () {
      expect(collects(AppFlavor.prod, isDebug: true), isFalse);
      expect(
        collects(AppFlavor.dev, isDebug: true, enabledInDev: true),
        isFalse,
      );
    });
  });

  group('create', () {
    test(
      'should return a no-op without touching the SDK on Web and Linux',
      () async {
        expect((await create(isWeb: true)).isEnabled, isFalse);
        expect(
          (await create(platform: TargetPlatform.linux)).isEnabled,
          isFalse,
        );
        verifyZeroInteractions(crashlytics);
      },
    );

    test(
      'should switch SDK collection off when the build must not collect',
      () async {
        final service = await create(collect: false);

        expect(service.isEnabled, isFalse);
        verify(() => crashlytics.setCrashlyticsCollectionEnabled(false));
      },
    );

    test('should switch collection on and attach the flavor', () async {
      final service = await create();

      expect(service.isEnabled, isTrue);
      verify(() => crashlytics.setCrashlyticsCollectionEnabled(true));
      verify(() => crashlytics.setCustomKey('flavor', 'prod'));
    });

    test('should fall back to a no-op when the SDK fails', () async {
      when(() => crashlytics.setCrashlyticsCollectionEnabled(any()))
          .thenThrow(StateError('no native SDK'));

      expect((await create()).isEnabled, isFalse);
    });
  });

  group('recording', () {
    test(
      'should send sanitized fatal errors and remember the last one',
      () async {
        final service = await create();
        final error = StateError('mail a@b.com');

        await service.recordFatal(error, StackTrace.empty, reason: 'user:abc1');

        verifyRecorded(
          'StateError: Bad state: mail <redacted>',
          fatal: true,
          reason: 'user:<redacted>',
        );
        expect(service.wasLastFatal(error), isTrue);
        expect(service.wasLastFatal(StateError('other')), isFalse);
      },
    );

    test(
      'should always send a reason, so an earlier one is not shown',
      () async {
        final service = await create();

        await service.recordFatal(StateError('x'), null);

        verifyRecorded(
          'StateError: Bad state: x',
          fatal: true,
          reason: 'with no context',
        );
      },
    );

    test('should send a repeated non-fatal once per session', () async {
      final service = await create();

      await service.recordNonFatal(StateError('x'), null, reason: 'a');
      await service.recordNonFatal(StateError('x'), null, reason: 'a');
      await service.recordNonFatal(StateError('x'), null, reason: 'b');

      verifyRecorded('StateError: Bad state: x', fatal: false, reason: 'a');
      verifyRecorded('StateError: Bad state: x', fatal: false, reason: 'b');
    });

    test('should attach the screen and swallow SDK failures', () async {
      final service = await create();
      await service.setScreen('/table/:tableId');
      verify(() => crashlytics.setCustomKey('screen', '/table/:tableId'));

      when(() => crashlytics.setCustomKey(any(), any()))
          .thenThrow(StateError('boom'));
      await expectLater(service.setScreen('/menu'), completes);
    });
  });
}
