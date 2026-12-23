import 'dart:async';

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:street_bridge/core/config/app_flavor.dart';
import 'package:street_bridge/core/config/firebase_config.dart';
import 'package:street_bridge/core/crash/crash_report_sanitizer.dart';

/// Sends crashes and unexpected handled errors to the crash backend.
///
/// Implementations never throw and never send personal data: every error text
/// goes through [describeErrorForReport] / [scrubReportText].
abstract interface class CrashReportingService {
  /// Whether this build collects reports at all.
  bool get isEnabled;

  /// Reports an uncaught error as a crash.
  Future<void> recordFatal(
    Object error,
    StackTrace? stackTrace, {
    String? reason,
  });

  /// Reports a handled error; the same error is sent once per app session.
  Future<void> recordNonFatal(
    Object error,
    StackTrace? stackTrace, {
    String? reason,
  });

  /// Whether [error] (by identity) was the last one passed to [recordFatal].
  bool wasLastFatal(Object error);

  /// Attaches the current route pattern (`/table/:tableId`, never the real ID).
  Future<void> setScreen(String routePattern);
}

/// Used on Web, Linux, debug builds and without Firebase configuration.
final class NoopCrashReportingService implements CrashReportingService {
  const NoopCrashReportingService();

  @override
  bool get isEnabled => false;

  @override
  Future<void> recordFatal(
    Object error,
    StackTrace? stackTrace, {
    String? reason,
  }) async {}

  @override
  Future<void> recordNonFatal(
    Object error,
    StackTrace? stackTrace, {
    String? reason,
  }) async {}

  @override
  bool wasLastFatal(Object error) => false;

  @override
  Future<void> setScreen(String routePattern) async {}
}

final class FirebaseCrashReportingService implements CrashReportingService {
  FirebaseCrashReportingService(this._crashlytics);

  static const String flavorKey = 'flavor';
  static const String screenKey = 'screen';

  /// Crashlytics shows it as `thrown with no context`.
  static const String noContextReason = 'with no context';

  /// Opt-in for non-debug `dev` builds, which are off by default: both flavors
  /// share one Firebase app, so local QA noise would distort prod statistics.
  static const bool _enabledInDev = bool.fromEnvironment(
    'CRASHLYTICS_ENABLED_IN_DEV',
  );

  final FirebaseCrashlytics _crashlytics;
  final Set<String> _sentNonFatals = {};
  Object? _lastFatal;

  /// Whether a build may collect reports: never in debug, always in `prod`,
  /// and in `dev` only with `CRASHLYTICS_ENABLED_IN_DEV=true`.
  static bool shouldCollect({
    required AppFlavor flavor,
    bool isDebug = kDebugMode,
    bool enabledInDev = _enabledInDev,
  }) => !isDebug && (flavor.isProd || enabledInDev);

  /// Creates the service for this platform and build; call it only after
  /// `Firebase.initializeApp`.
  static Future<CrashReportingService> create(
    AppFlavor flavor, {
    FirebaseCrashlytics? crashlytics,
    bool isWeb = kIsWeb,
    TargetPlatform? platform,
    bool? collect,
  }) async {
    if (!FirebaseConfig.isCrashlyticsSupported(
      isWeb: isWeb,
      platform: platform ?? defaultTargetPlatform,
    )) {
      return const NoopCrashReportingService();
    }
    final enabled = collect ?? shouldCollect(flavor: flavor);
    try {
      final instance = crashlytics ?? FirebaseCrashlytics.instance;
      // The SDK persists this flag, so it is written in both directions: a
      // debug build installed over a release one must stop collecting and vice
      // versa.
      await instance.setCrashlyticsCollectionEnabled(enabled);
      if (enabled) {
        await instance.setCustomKey(flavorKey, flavor.name);
        return FirebaseCrashReportingService(instance);
      }
    } on Object catch (error) {
      // Sign-in is set up right after this call and must not depend on it.
      debugPrint('[Crash] Reporting is off: $error');
    }
    return const NoopCrashReportingService();
  }

  @override
  bool get isEnabled => true;

  @override
  Future<void> recordFatal(
    Object error,
    StackTrace? stackTrace, {
    String? reason,
  }) {
    _lastFatal = error;
    return _record(
      describeErrorForReport(error),
      stackTrace,
      reason: reason,
      fatal: true,
    );
  }

  @override
  Future<void> recordNonFatal(
    Object error,
    StackTrace? stackTrace, {
    String? reason,
  }) async {
    final description = describeErrorForReport(error);
    // Crashlytics keeps only the last few non-fatals of a session, so a retry
    // loop must not push out the other ones.
    if (_sentNonFatals.add('$reason|$description')) {
      await _record(description, stackTrace, reason: reason, fatal: false);
    }
  }

  @override
  bool wasLastFatal(Object error) => identical(_lastFatal, error);

  @override
  Future<void> setScreen(String routePattern) =>
      _guard(() => _crashlytics.setCustomKey(screenKey, routePattern));

  Future<void> _record(
    String description,
    StackTrace? stackTrace, {
    required bool fatal,
    String? reason,
  }) => _guard(
    () => _crashlytics.recordError(
      description,
      stackTrace,
      // The SDK keeps the last reason as a key of the session: without a value
      // of its own, a report would show the reason of an earlier one.
      reason: scrubReportText(reason ?? noContextReason),
      printDetails: false,
      fatal: fatal,
    ),
  );

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (error) {
      // Reporting must never cause another error, nor report itself.
      debugPrint('[Crash] Report skipped: ${error.runtimeType}');
    }
  }
}
