import 'dart:async';

import 'package:street_bridge/core/crash/crash_reporting_service.dart';
import 'package:street_bridge/core/crash/expected_errors.dart';
import 'package:talker_flutter/talker_flutter.dart';

/// Forwards unexpected handled errors logged to [Talker] as non-fatals.
final class CrashReportingTalkerObserver extends TalkerObserver {
  const CrashReportingTalkerObserver(this._crashReporting);

  final CrashReportingService _crashReporting;

  @override
  void onError(TalkerError err) => _forward(err.error, err);

  @override
  void onException(TalkerException err) => _forward(err.exception, err);

  @override
  void onLog(TalkerData log) {
    if (log.logLevel != LogLevel.error && log.logLevel != LogLevel.critical) {
      return;
    }
    final error = log.exception ?? log.error;
    if (error == null) {
      unawaited(
        _crashReporting.recordNonFatal(log.message ?? 'Error log', _caller()),
      );
      return;
    }
    // A BLoC logs a handler error and then rethrows it to the fatal handler.
    // A timer runs after that, so the same error is not reported twice.
    Timer.run(() {
      if (!_crashReporting.wasLastFatal(error)) {
        _forward(error, log);
      }
    });
  }

  void _forward(Object? error, TalkerData data) {
    if (error == null || isExpectedError(error)) {
      return;
    }
    unawaited(
      _crashReporting.recordNonFatal(
        error,
        data.stackTrace,
        reason: data.message,
      ),
    );
  }

  /// Stack of the code that logged the message. Crashlytics groups issues by
  /// their top frames, so the logger's own frames would merge all of them.
  static StackTrace _caller() {
    final frames = StackTrace.current.toString().split('\n');
    final logger = frames.lastIndexWhere((f) => f.contains('package:talker/'));
    return StackTrace.fromString(frames.skip(logger + 1).join('\n'));
  }
}
