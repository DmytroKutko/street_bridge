import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/core/analytics/analytics_mode.dart';
import 'package:street_bridge/core/config/app_flavor.dart';

void main() {
  AnalyticsMode resolve(
    AppFlavor flavor, {
    required bool release,
    bool debug = false,
  }) => AnalyticsMode.resolve(
    flavor: flavor,
    isReleaseBuild: release,
    debugRequested: debug,
  );

  test('should collect only in prod release builds', () {
    expect(resolve(AppFlavor.prod, release: true), AnalyticsMode.enabled);
    expect(resolve(AppFlavor.prod, release: false), AnalyticsMode.disabled);
    expect(resolve(AppFlavor.dev, release: true), AnalyticsMode.disabled);
    expect(resolve(AppFlavor.dev, release: false), AnalyticsMode.disabled);
  });

  test('should mark traffic as debug when requested, in any build', () {
    for (final flavor in AppFlavor.values) {
      for (final release in [true, false]) {
        expect(
          resolve(flavor, release: release, debug: true),
          AnalyticsMode.debug,
        );
      }
    }
  });
}
