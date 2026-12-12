import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';

void main() {
  Future<void> pumpButton(
    WidgetTester tester, {
    required String label,
    String? semanticsLabel,
    VoidCallback? onPressed,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: PixelButton(
              label: label,
              semanticsLabel: semanticsLabel,
              semanticsId: 'test_button',
              onPressed: onPressed,
            ),
          ),
        ),
      ),
    );
  }

  SemanticsData semanticsOf(WidgetTester tester) => tester
      .getSemantics(find.byKey(const ValueKey<String>('test_button')))
      .getSemanticsData();

  group('PixelButton semantics', () {
    testWidgets('should expose one node with a single label when labelled', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpButton(tester, label: 'Exit', onPressed: () {});

      final data = semanticsOf(tester);
      expect(data.identifier, 'test_button');
      expect(data.label, 'Exit');
      expect(find.bySemanticsLabel('Exit'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('should use semanticsLabel when the button is icon-only', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpButton(
        tester,
        label: '',
        semanticsLabel: 'Leave',
        onPressed: () {},
      );

      expect(semanticsOf(tester).label, 'Leave');
      handle.dispose();
    });

    testWidgets('should invoke onPressed when the tap action is performed', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await pumpButton(tester, label: 'Draw', onPressed: () => taps++);

      tester.semantics.tap(find.semantics.byLabel('Draw'));
      await tester.pump();

      expect(taps, 1);
      handle.dispose();
    });

    testWidgets('should expose no tap action when disabled', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpButton(tester, label: 'Pass Turn');

      expect(
        tester.getSemantics(find.byKey(const ValueKey<String>('test_button'))),
        matchesSemantics(
          identifier: 'test_button',
          label: 'Pass Turn',
          isButton: true,
          hasEnabledState: true,
        ),
      );
      handle.dispose();
    });
  });
}
