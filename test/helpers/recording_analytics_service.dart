import 'package:street_bridge/core/analytics/analytics_service.dart';

/// In-memory [AnalyticsService] that records what would have been sent.
final class RecordingAnalyticsService implements AnalyticsService {
  final List<({String name, Map<String, Object> parameters})> events = [];
  final List<String> screens = [];

  List<String> get names => [for (final event in events) event.name];

  @override
  Future<void> logEvent(String name, {Map<String, Object>? parameters}) async {
    events.add((name: name, parameters: parameters ?? const {}));
  }

  @override
  Future<void> logScreenView(String screenName) async {
    screens.add(screenName);
  }
}
