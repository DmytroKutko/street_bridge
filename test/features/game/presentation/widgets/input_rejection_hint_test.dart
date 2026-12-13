import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_state.dart';
import 'package:street_bridge/features/game/presentation/widgets/input_rejection_hint.dart';

final class _EnAssetLoader extends AssetLoader {
  const _EnAssetLoader(this.translations);

  final Map<String, dynamic> translations;

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async =>
      translations;
}

late Map<String, dynamic> _enTranslations;

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
    _enTranslations = jsonDecode(
      File('assets/translations/en.json').readAsStringSync(),
    ) as Map<String, dynamic>;
  });

  Future<int Function()> pumpHint(
    WidgetTester tester,
    GameInputRejection reason, {
    VoidCallback? onButton,
  }) async {
    var expired = 0;
    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('en')],
        path: 'assets/translations',
        fallbackLocale: const Locale('en'),
        assetLoader: _EnAssetLoader(_enTranslations),
        child: Builder(
          builder: (context) => MaterialApp(
            localizationsDelegates: context.localizationDelegates,
            supportedLocales: context.supportedLocales,
            locale: context.locale,
            home: Scaffold(
              body: Stack(
                fit: StackFit.expand,
                children: [
                  Center(
                    child: SizedBox.expand(
                      child: TextButton(
                        onPressed: onButton,
                        child: const Text('under'),
                      ),
                    ),
                  ),
                  InputRejectionHint(
                    reason: reason,
                    onExpired: () => expired++,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 16));
    return () => expired;
  }

  testWidgets('shows the reason and expires once after 1.5 s', (tester) async {
    final expired = await pumpHint(tester, GameInputRejection.moveInFlight);

    expect(find.text('Sending your move…'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1400));
    expect(expired(), 0);
    await tester.pump(const Duration(milliseconds: 200));
    expect(expired(), 1);
  });

  testWidgets('never swallows taps meant for the controls below', (
    tester,
  ) async {
    var taps = 0;
    await pumpHint(
      tester,
      GameInputRejection.notYourTurn,
      onButton: () => taps++,
    );

    await tester.tap(find.text('Wait for your turn'), warnIfMissed: false);
    expect(taps, 1);
    await tester.pump(const Duration(seconds: 2));
  });
}
