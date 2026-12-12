import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/lifecycle/app_lifecycle_service.dart';
import 'package:street_bridge/core/network/realtime_connection_service.dart';
import 'package:street_bridge/core/network/realtime_lifecycle_binder.dart';
import 'package:talker_flutter/talker_flutter.dart';

class _MockRealtime extends Mock implements RealtimeConnectionService;

final class _FakeLifecycle implements AppLifecycleService {
  final controller = StreamController<bool>.broadcast();

  @override
  Stream<bool> watchForeground() => controller.stream;

  @override
  void dispose() => unawaited(controller.close());
}

void main() {
  late _MockRealtime realtime;
  late _FakeLifecycle lifecycle;
  late RealtimeLifecycleBinder binder;
  late List<String> calls;

  setUp(() {
    realtime = _MockRealtime();
    lifecycle = _FakeLifecycle();
    calls = [];
    when(() => realtime.suspend()).thenAnswer((_) async {
      calls.add('suspend:start');
      await Future<void>.delayed(const Duration(milliseconds: 5));
      calls.add('suspend:end');
    });
    when(() => realtime.resumeAfterSuspend()).thenAnswer((_) async {
      calls.add('resume');
    });
    binder = RealtimeLifecycleBinder(
      lifecycle,
      realtime,
      Talker(settings: TalkerSettings(enabled: false)),
    )..start();
  });

  tearDown(() async {
    await binder.stop();
    lifecycle.dispose();
  });

  test('suspends on background and restores on foreground, in order', () async {
    lifecycle.controller
      ..add(false)
      ..add(true);
    await Future<void>.delayed(Duration.zero);
    await binder.stop();

    expect(calls, ['suspend:start', 'suspend:end', 'resume']);
  });

  test('a failing suspend does not block the later resume', () async {
    when(() => realtime.suspend()).thenThrow(StateError('socket gone'));

    lifecycle.controller
      ..add(false)
      ..add(true);
    await Future<void>.delayed(Duration.zero);
    await binder.stop();

    expect(calls, ['resume']);
  });

  test('only phones and tablets treat backgrounding as disconnecting', () {
    expect(
      shouldSuspendRealtimeInBackground(
        isWeb: false,
        platform: TargetPlatform.android,
      ),
      isTrue,
    );
    expect(
      shouldSuspendRealtimeInBackground(
        isWeb: false,
        platform: TargetPlatform.iOS,
      ),
      isTrue,
    );
    expect(
      shouldSuspendRealtimeInBackground(
        isWeb: true,
        platform: TargetPlatform.android,
      ),
      isFalse,
    );
    expect(
      shouldSuspendRealtimeInBackground(
        isWeb: false,
        platform: TargetPlatform.linux,
      ),
      isFalse,
    );
  });
}
