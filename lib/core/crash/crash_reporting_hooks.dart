import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:street_bridge/core/crash/crash_reporting_service.dart';
import 'package:street_bridge/core/crash/crash_reporting_talker_observer.dart';
import 'package:talker_flutter/talker_flutter.dart';

/// Connects [service] to uncaught errors and to [talker]. Does nothing when the
/// build collects no reports, so Flutter's own handlers stay untouched.
void installCrashReporting(CrashReportingService service, Talker talker) {
  if (!service.isEnabled) {
    return;
  }
  talker.configure(observer: CrashReportingTalkerObserver(service));

  final previousFlutterHandler = FlutterError.onError;
  FlutterError.onError = (details) {
    previousFlutterHandler?.call(details);
    // Silent errors (e.g. an image that failed to load) are not crashes.
    if (!details.silent) {
      unawaited(
        service.recordFatal(
          details.exception,
          details.stack,
          reason: details.context?.toString(),
        ),
      );
    }
  };

  final dispatcher = PlatformDispatcher.instance;
  final previousPlatformHandler = dispatcher.onError;
  dispatcher.onError = (error, stackTrace) {
    unawaited(service.recordFatal(error, stackTrace));
    // `false` lets the engine print the error to the console as usual.
    return previousPlatformHandler?.call(error, stackTrace) ?? false;
  };
}

/// Keeps the `screen` key of [service] equal to the current route pattern.
void trackCrashScreen(CrashReportingService service, GoRouter router) {
  if (!service.isEnabled) {
    return;
  }
  final delegate = router.routerDelegate;
  String? current;
  delegate.addListener(() {
    final pattern = delegate.currentConfiguration.fullPath;
    if (pattern.isNotEmpty && pattern != current) {
      current = pattern;
      unawaited(service.setScreen(pattern));
    }
  });
}
