import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:street_bridge/core/router/app_router.dart';
import 'package:street_bridge/core/router/app_routes.dart';

void main() {
  group('redirectWithoutSession', () {
    test('sends deep links to Splash until a guest session exists', () {
      expect(
        redirectWithoutSession(AppRoutes.menu, sessionReady: false),
        AppRoutes.splash,
      );
      expect(
        redirectWithoutSession('/table/t-1', sessionReady: false),
        AppRoutes.splash,
      );
      expect(
        redirectWithoutSession(AppRoutes.history, sessionReady: false),
        AppRoutes.splash,
      );
    });

    test('lets the nickname step through and guards the Account screen', () {
      expect(
        redirectWithoutSession(AppRoutes.nickname, sessionReady: false),
        isNull,
      );
      expect(
        redirectWithoutSession(AppRoutes.account, sessionReady: false),
        AppRoutes.splash,
      );
    });

    test('leaves Splash and signed-in navigation untouched', () {
      expect(
        redirectWithoutSession(AppRoutes.splash, sessionReady: false),
        isNull,
      );
      expect(
        redirectWithoutSession(AppRoutes.menu, sessionReady: true),
        isNull,
      );
    });
  });

  testWidgets('a reload on /menu without a session lands on Splash', (
    tester,
  ) async {
    var sessionReady = false;
    final router = GoRouter(
      initialLocation: AppRoutes.menu,
      redirect: (context, state) => redirectWithoutSession(
        state.matchedLocation,
        sessionReady: sessionReady,
      ),
      routes: [
        GoRoute(
          path: AppRoutes.splash,
          builder: (_, _) => const Text('splash'),
        ),
        GoRoute(path: AppRoutes.menu, builder: (_, _) => const Text('menu')),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('splash'), findsOneWidget);

    sessionReady = true;
    router.go(AppRoutes.menu);
    await tester.pumpAndSettle();
    expect(find.text('menu'), findsOneWidget);
  });
}
