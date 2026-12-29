import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:street_bridge/core/analytics/screen_view_tracker.dart';
import 'package:street_bridge/core/router/app_routes.dart';

import '../../helpers/recording_analytics_service.dart';

void main() {
  const patterns = [
    AppRoutes.splash,
    AppRoutes.menu,
    AppRoutes.rules,
    AppRoutes.tablePattern,
    AppRoutes.history,
    AppRoutes.account,
    AppRoutes.nickname,
  ];

  testWidgets('should log each visited screen once and without IDs', (
    tester,
  ) async {
    final analytics = RecordingAnalyticsService();
    final router = GoRouter(
      initialLocation: AppRoutes.splash,
      routes: [
        for (final pattern in patterns)
          GoRoute(path: pattern, builder: (_, _) => const SizedBox.shrink()),
      ],
    );
    final tracker = ScreenViewTracker(router, analytics);
    addTearDown(router.dispose);

    Future<void> pump() async {
      await tester.pumpWidget(
        WidgetsApp.router(
          key: const ValueKey('app'),
          color: const Color(0xFF000000),
          routerConfig: router,
        ),
      );
      await tester.pumpAndSettle();
    }

    await pump();
    router.go(AppRoutes.menu);
    await pump();
    router
      ..refresh()
      ..go(AppRoutes.menu, extra: 'toast');
    await pump();
    router.go(AppRoutes.table('table-1'));
    await pump();
    router.go(AppRoutes.table('table-2'));
    await pump();
    router.go(AppRoutes.menu);
    await pump();

    expect(analytics.screens, [
      'splash',
      'main_menu',
      'game_table',
      'main_menu',
    ]);

    tracker.dispose();
    router.go(AppRoutes.history);
    await pump();
    expect(analytics.screens, hasLength(4));
  });

  test('should name every app route', () {
    expect(patterns.map(screenNameForRoute), everyElement(isNotNull));
    expect(patterns.map(screenNameForRoute).toSet(), hasLength(7));
    expect(screenNameForRoute('/unknown'), isNull);
  });
}
