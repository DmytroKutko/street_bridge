import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/features/game/presentation/widgets/turn_action_bar.dart';

final class _EnAssetLoader extends AssetLoader {
  const _EnAssetLoader(this.translations);

  final Map<String, dynamic> translations;

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async =>
      translations;
}

late Map<String, dynamic> _enTranslations;

const _drawKey = ValueKey<String>('game_draw_card_button');
const _passKey = ValueKey<String>('game_pass_turn_button');
const _playKey = ValueKey<String>('game_play_turn_button');
const _clearKey = ValueKey<String>('game_clear_draft_button');

Future<void> _pumpBar(
  WidgetTester tester, {
  required bool useStackedLayout,
  Size viewport = const Size(1280, 720),
  bool isMyTurn = true,
  int draftCount = 0,
  bool canDraw = true,
  bool canPass = false,
  bool hintDraw = false,
  bool hintPass = false,
  Size clusterButtonSize = const Size(196, 58),
}) async {
  tester.view
    ..physicalSize = viewport
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);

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
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 22,
                  child: TurnActionBar(
                    isMyTurn: isMyTurn,
                    isPhone: viewport.width < 600,
                    useStackedLayout: useStackedLayout,
                    draftCount: draftCount,
                    canCommit: draftCount > 0,
                    canDraw: canDraw,
                    canPass: canPass,
                    isSubmitting: false,
                    hintDraw: hintDraw,
                    hintPass: hintPass,
                    clusterButtonSize: clusterButtonSize,
                    onPlayTurn: () {},
                    onClearDraft: () {},
                    onDrawCard: () {},
                    onPassTurn: () {},
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  // Translations resolve asynchronously; breathing hints never settle, so
  // pump a few frames instead of pumpAndSettle.
  for (var i = 0; i < 4; i += 1) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

SemanticsData _semantics(WidgetTester tester, Key key) =>
    tester.getSemantics(find.byKey(key)).getSemanticsData();

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
    _enTranslations = jsonDecode(
      File('assets/translations/en.json').readAsStringSync(),
    ) as Map<String, dynamic>;
  });

  testWidgets('should render nothing when it is not the viewer turn', (
    tester,
  ) async {
    await _pumpBar(tester, useStackedLayout: false, isMyTurn: false);

    expect(find.byType(PixelButton), findsNothing);
  });

  group('Landscape / Desktop cluster', () {
    testWidgets('should dock a 2x2 grid at the bottom-right', (tester) async {
      await _pumpBar(tester, useStackedLayout: false, draftCount: 2);

      final clear = tester.getRect(find.byKey(_clearKey));
      final draw = tester.getRect(find.byKey(_drawKey));
      final pass = tester.getRect(find.byKey(_passKey));
      final play = tester.getRect(find.byKey(_playKey));

      expect(play.right, closeTo(1280 - 24, 0.5));
      expect(play.bottom, closeTo(720 - 22, 0.5));
      expect(play.size, const Size(196, 58));
      expect(clear.left, closeTo(pass.left, 0.5));
      expect(draw.left, closeTo(play.left, 0.5));
      expect(clear.bottom, lessThan(pass.top));
      expect(pass.right, lessThan(play.left));
      expect(tester.takeException(), isNull);
    });

    testWidgets('should keep Pass / Play in place when Clear / Draw vanish', (
      tester,
    ) async {
      await _pumpBar(tester, useStackedLayout: false, draftCount: 2);
      final passBefore = tester.getRect(find.byKey(_passKey));
      final playBefore = tester.getRect(find.byKey(_playKey));

      await _pumpBar(
        tester,
        useStackedLayout: false,
        canDraw: false,
        canPass: true,
      );

      expect(find.byKey(_clearKey), findsNothing);
      expect(find.byKey(_drawKey), findsNothing);
      expect(tester.getRect(find.byKey(_passKey)), passBefore);
      expect(tester.getRect(find.byKey(_playKey)), playBefore);
    });

    testWidgets('should mark only Draw as suggested when hintDraw is set', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pumpBar(tester, useStackedLayout: false, hintDraw: true);

      expect(
        _semantics(tester, _drawKey).value,
        PixelButton.suggestedSemanticsValue,
      );
      expect(_semantics(tester, _passKey).value, isEmpty);
      expect(_semantics(tester, _playKey).value, isEmpty);
      handle.dispose();
    });
  });

  group('Phone / Portrait stacked layout', () {
    testWidgets('should mark Pass as suggested when hintPass is set', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pumpBar(
        tester,
        useStackedLayout: true,
        viewport: const Size(390, 844),
        canDraw: false,
        canPass: true,
        hintPass: true,
      );

      expect(
        _semantics(tester, _passKey).value,
        PixelButton.suggestedSemanticsValue,
      );
      expect(_semantics(tester, _playKey).value, isEmpty);
      expect(tester.takeException(), isNull);
      handle.dispose();
    });

    testWidgets('should keep Pass and Play side by side at full width', (
      tester,
    ) async {
      await _pumpBar(
        tester,
        useStackedLayout: true,
        viewport: const Size(390, 844),
        draftCount: 1,
      );

      final pass = tester.getRect(find.byKey(_passKey));
      final play = tester.getRect(find.byKey(_playKey));
      expect(pass.top, closeTo(play.top, 0.5));
      expect(pass.width, closeTo(play.width, 0.5));
      expect(find.byKey(_clearKey), findsOneWidget);
      expect(find.byKey(_drawKey), findsOneWidget);
      expect(find.text('Clear (1)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
