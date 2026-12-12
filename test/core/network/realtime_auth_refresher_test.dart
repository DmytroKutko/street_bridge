import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/core/network/realtime_auth_refresher.dart';
import 'package:talker_flutter/talker_flutter.dart';

final class _ManualTimer implements Timer {
  _ManualTimer(this.callback);

  final void Function(Timer timer) callback;
  bool _active = true;

  void fire() {
    if (_active) callback(this);
  }

  @override
  void cancel() => _active = false;

  @override
  bool get isActive => _active;

  @override
  int get tick => 0;
}

void main() {
  late List<_ManualTimer> timers;
  late List<Duration> periods;
  late int refreshCalls;

  Timer timerFactory(Duration period, void Function(Timer) callback) {
    periods.add(period);
    final timer = _ManualTimer(callback);
    timers.add(timer);
    return timer;
  }

  setUp(() {
    timers = [];
    periods = [];
    refreshCalls = 0;
  });

  RealtimeAuthRefresher buildRefresher({Future<void> Function()? refresh}) {
    return RealtimeAuthRefresher(
      refresh ?? () async => refreshCalls++,
      Talker(settings: TalkerSettings(enabled: false)),
      timerFactory: timerFactory,
    );
  }

  test('start schedules a single periodic refresh under the 5-minute '
      'Firebase refresh window and is idempotent', () {
    final refresher = buildRefresher()
      ..start()
      ..start();

    expect(timers, hasLength(1));
    expect(periods.single, const Duration(minutes: 4));
    expect(refresher.isRunning, isTrue);

    timers.single
      ..fire()
      ..fire();
    expect(refreshCalls, 2);
  });

  test('stop cancels the timer so no further refreshes happen', () {
    final refresher = buildRefresher()
      ..start()
      ..stop();

    expect(refresher.isRunning, isFalse);
    timers.single.fire();
    expect(refreshCalls, 0);
  });

  test(
    'refreshNow pushes the token immediately and swallows failures',
    () async {
      final refresher = buildRefresher(
        refresh: () async => throw StateError('socket closed'),
      );

      await expectLater(refresher.refreshNow(), completes);

      final okRefresher = buildRefresher();
      await okRefresher.refreshNow();
      expect(refreshCalls, 1);
    },
  );
}
