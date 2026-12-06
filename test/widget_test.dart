import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/app.dart';
import 'package:street_bridge/core/config/app_flavor.dart';
import 'package:street_bridge/core/network/health_check_service.dart';

void main() {
  group('StreetBridgeApp smoke screen', () {
    testWidgets('renders dev flavor when Supabase is not configured', (
      tester,
    ) async {
      final config = AppConfig.fromEnvironment(AppFlavor.dev);
      await tester.pumpWidget(StreetBridgeApp(config: config));

      expect(find.text('Street Bridge (Dev)'), findsOneWidget);
      expect(find.text('Flavor: dev'), findsOneWidget);
      expect(find.textContaining('Supabase is not configured'), findsOneWidget);
    });

    testWidgets('renders prod flavor when Supabase is not configured', (
      tester,
    ) async {
      final config = AppConfig.fromEnvironment(AppFlavor.prod);
      await tester.pumpWidget(StreetBridgeApp(config: config));

      expect(find.text('Street Bridge'), findsNWidgets(2));
      expect(find.text('Flavor: prod'), findsOneWidget);
    });

    testWidgets('renders backend health response when fetcher succeeds', (
      tester,
    ) async {
      const config = AppConfig(
        flavor: AppFlavor.dev,
        supabaseUrl: 'http://127.0.0.1:54321',
        supabasePublishableKey: 'test-key',
      );

      await tester.pumpWidget(
        StreetBridgeApp(
          config: config,
          healthCheckFetcher: () async => const HealthStatus(
            status: 'ok',
            service: 'street-bridge',
            message: 'Street Bridge table is open!',
            environment: 'dev',
            timestamp: '2026-12-05T12:00:00.000Z',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Street Bridge table is open!'), findsOneWidget);
      expect(find.text('Status: ok (dev)'), findsOneWidget);
      expect(find.text('Check Connection'), findsOneWidget);
    });
  });
}
