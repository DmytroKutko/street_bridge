import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/app.dart';
import 'package:street_bridge/core/auth/anonymous_auth_service.dart';
import 'package:street_bridge/core/config/app_flavor.dart';
import 'package:street_bridge/core/network/health_check_service.dart';

void main() {
  group('StreetBridgeApp smoke screen', () {
    testWidgets('renders dev flavor when services are not configured', (
      tester,
    ) async {
      final config = AppConfig.fromEnvironment(AppFlavor.dev);
      await tester.pumpWidget(StreetBridgeApp(config: config));

      expect(find.text('Street Bridge (Dev)'), findsOneWidget);
      expect(find.text('Flavor: dev'), findsOneWidget);
      expect(
        find.textContaining('Firebase Auth is not configured'),
        findsOneWidget,
      );
      expect(find.textContaining('Supabase is not configured'), findsOneWidget);
    });

    testWidgets('renders prod flavor when services are not configured', (
      tester,
    ) async {
      final config = AppConfig.fromEnvironment(AppFlavor.prod);
      await tester.pumpWidget(StreetBridgeApp(config: config));

      expect(find.text('Street Bridge'), findsNWidgets(2));
      expect(find.text('Flavor: prod'), findsOneWidget);
    });

    testWidgets(
      'renders anonymous guest session and verified backend health response',
      (tester) async {
        const config = AppConfig(
          flavor: AppFlavor.dev,
          supabaseUrl: 'http://127.0.0.1:54321',
          supabasePublishableKey: 'test-key',
        );

        await tester.pumpWidget(
          StreetBridgeApp(
            config: config,
            initialSession: const AnonymousSession(
              uid: 'fb-anon-uid-99',
              displayName: 'Guest_4242',
              isAnonymous: true,
              isPlatformSupported: true,
            ),
            healthCheckFetcher: () async => const HealthStatus(
              status: 'ok',
              service: 'street-bridge',
              message: 'Street Bridge table is open!',
              environment: 'dev',
              timestamp: '2026-12-08T12:00:00.000Z',
              auth: HealthAuthStatus(
                authenticated: true,
                uid: 'fb-anon-uid-99',
                isAnonymous: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Player: Guest_4242'), findsOneWidget);
        expect(find.text('Firebase UID: fb-anon-uid-99'), findsOneWidget);
        expect(find.text('Street Bridge table is open!'), findsOneWidget);
        expect(find.text('Status: ok (dev)'), findsOneWidget);
        expect(
          find.text('Backend Auth: Verified (fb-anon-uid-99)'),
          findsOneWidget,
        );
        expect(find.text('Check Connection'), findsOneWidget);
      },
    );

    testWidgets('renders desktop fallback note when Firebase is unsupported', (
      tester,
    ) async {
      final config = AppConfig.fromEnvironment(AppFlavor.dev);
      await tester.pumpWidget(
        StreetBridgeApp(
          config: config,
          initialSession: const AnonymousSession.unsupportedPlatform(),
        ),
      );

      expect(
        find.text('Firebase Auth is skipped on this desktop platform.'),
        findsOneWidget,
      );
    });
  });
}
