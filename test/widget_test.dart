import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/app.dart';
import 'package:street_bridge/core/config/app_flavor.dart';

void main() {
  group('StreetBridgeApp flavors', () {
    testWidgets('renders dev flavor placeholder', (tester) async {
      final config = AppConfig.fromEnvironment(AppFlavor.dev);
      await tester.pumpWidget(StreetBridgeApp(config: config));

      expect(find.text('Street Bridge (Dev)'), findsOneWidget);
      expect(find.text('Flavor: dev'), findsOneWidget);
    });

    testWidgets('renders prod flavor placeholder', (tester) async {
      final config = AppConfig.fromEnvironment(AppFlavor.prod);
      await tester.pumpWidget(StreetBridgeApp(config: config));

      expect(find.text('Street Bridge'), findsNWidgets(2));
      expect(find.text('Flavor: prod'), findsOneWidget);
    });
  });
}
