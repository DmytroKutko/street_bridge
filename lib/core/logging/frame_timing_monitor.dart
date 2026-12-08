import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:talker_flutter/talker_flutter.dart';

/// Monitors Flutter frame timings in debug/profile modes and logs aggregated
/// slow-frame warnings (`> 20.0 ms`) at most once every 3 seconds via [Talker].
final class FrameTimingMonitor {
  FrameTimingMonitor(this._talker);

  static const double _jankThresholdMs = 20;
  static const Duration _logCooldown = Duration(seconds: 3);

  final Talker _talker;
  bool _attached = false;
  DateTime? _lastLoggedAt;
  int _slowCountSinceLog = 0;
  double _maxBuildMs = 0;
  double _maxRasterMs = 0;

  void attach() {
    if (_attached || (!kProfileMode && !kDebugMode)) {
      return;
    }
    _attached = true;
    SchedulerBinding.instance.addTimingsCallback(_onReportTimings);
  }

  void detach() {
    if (!_attached) {
      return;
    }
    _attached = false;
    SchedulerBinding.instance.removeTimingsCallback(_onReportTimings);
  }

  void _onReportTimings(List<FrameTiming> timings) {
    for (final timing in timings) {
      final buildMs = timing.buildDuration.inMicroseconds / 1000.0;
      final rasterMs = timing.rasterDuration.inMicroseconds / 1000.0;
      if (buildMs > _jankThresholdMs || rasterMs > _jankThresholdMs) {
        _slowCountSinceLog += 1;
        if (buildMs > _maxBuildMs) _maxBuildMs = buildMs;
        if (rasterMs > _maxRasterMs) _maxRasterMs = rasterMs;
      }
    }

    if (_slowCountSinceLog == 0) return;
    final now = DateTime.now();
    if (_lastLoggedAt != null &&
        now.difference(_lastLoggedAt!) < _logCooldown) {
      return;
    }

    _talker.warning(
      '[FrameTiming] $_slowCountSinceLog slow frame(s) '
      '(max build=${_maxBuildMs.toStringAsFixed(1)}ms, '
      'max raster=${_maxRasterMs.toStringAsFixed(1)}ms)',
    );
    _lastLoggedAt = now;
    _slowCountSinceLog = 0;
    _maxBuildMs = 0;
    _maxRasterMs = 0;
  }
}
