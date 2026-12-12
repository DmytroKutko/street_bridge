import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:street_bridge/core/lifecycle/app_lifecycle_service.dart';
import 'package:street_bridge/core/network/realtime_connection_service.dart';
import 'package:talker_flutter/talker_flutter.dart';

/// Treats a backgrounded app as disconnected (product rule for mobile):
/// Realtime is suspended on pause, so other players see us leave and pause
/// the match after the grace window, and restored on resume, which makes the
/// game resync whatever happened meanwhile.
final class RealtimeLifecycleBinder {
  RealtimeLifecycleBinder(this._lifecycle, this._realtime, this._talker);

  final AppLifecycleService _lifecycle;
  final RealtimeConnectionService _realtime;
  final Talker _talker;

  StreamSubscription<bool>? _subscription;
  Future<void> _queue = Future.value();

  void start() {
    _subscription ??= _lifecycle.watchForeground().listen((foreground) {
      // Serialize so a quick pause/resume never interleaves teardown/rejoin.
      _queue = _queue.then((_) => foreground ? _resume() : _suspend());
    });
  }

  Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
    await _queue;
  }

  Future<void> _suspend() async {
    try {
      _talker.debug('[Realtime] app backgrounded: suspending channels');
      await _realtime.suspend();
    } on Object catch (error, stackTrace) {
      _talker.handle(error, stackTrace, '[Realtime] suspend failed');
    }
  }

  Future<void> _resume() async {
    try {
      _talker.debug('[Realtime] app foregrounded: restoring channels');
      await _realtime.resumeAfterSuspend();
    } on Object catch (error, stackTrace) {
      _talker.handle(error, stackTrace, '[Realtime] resume failed');
    }
  }
}

/// Only phones/tablets follow "backgrounded = disconnected"; on web and
/// desktop a hidden tab or window is not considered leaving the table.
bool shouldSuspendRealtimeInBackground({
  required bool isWeb,
  required TargetPlatform platform,
}) =>
    !isWeb &&
    (platform == TargetPlatform.android || platform == TargetPlatform.iOS);
