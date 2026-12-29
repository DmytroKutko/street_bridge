import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:street_bridge/core/router/app_routes.dart';
import 'package:street_bridge/features/guide/presentation/screens/game_guide_screen.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_card_row.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_page.dart';

import '../../../../helpers/file_translations_loader.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
  });

  Finder byId(String id) => find.byKey(ValueKey<String>(id));
  final list = byId('rules_scroll_view');
  final backButton = byId('rules_back_to_menu_button');

  /// Opens the guide from a stand-in menu through the real nested route shape.
  Future<void> openGuide(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double textScale = 1,
    bool reduceMotion = false,
    Locale locale = const Locale('en'),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: AppRoutes.menu,
      routes: [
        GoRoute(
          path: AppRoutes.menu,
          builder: (context, _) => TextButton(
            onPressed: () => context.go(AppRoutes.rules),
            child: const Text('menu'),
          ),
          routes: [
            GoRoute(
              path: AppRoutes.rulesSegment,
              pageBuilder: (_, state) =>
                  GuidePage(key: state.pageKey, child: const GameGuideScreen()),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('en'), Locale('uk')],
        path: 'assets/translations',
        fallbackLocale: const Locale('en'),
        startLocale: locale,
        saveLocale: false,
        ignorePluralRules: false,
        assetLoader: const FileTranslationsLoader(),
        child: Builder(
          builder: (context) => MaterialApp.router(
            localizationsDelegates: context.localizationDelegates,
            supportedLocales: context.supportedLocales,
            locale: context.locale,
            routerConfig: router,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(textScale),
                disableAnimations: reduceMotion,
              ),
              child: child!,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('menu'));
    if (reduceMotion) {
      await tester.pump();
      await tester.pump();
    } else {
      await tester.pumpAndSettle();
    }
  }

  double offset(WidgetTester tester) => tester
      .state<ScrollableState>(
        find.descendant(of: list, matching: find.byType(Scrollable)),
      )
      .position
      .pixels;

  /// Scrolls through the whole post, failing on any layout exception.
  Future<void> readToEnd(WidgetTester tester) async {
    for (var i = 0; i < 80 && backButton.evaluate().isEmpty; i += 1) {
      await tester.drag(list, const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    await tester.ensureVisible(backButton);
    await tester.pumpAndSettle();
  }

  group('GameGuideScreen', () {
    for (final (name, size, textScale) in [
      ('small phone', const Size(320, 568), 1.0),
      ('small phone with large text', const Size(320, 568), 2.0),
      ('phone', const Size(390, 844), 1.0),
      ('tablet portrait', const Size(834, 1194), 1.0),
      ('tablet landscape with large text', const Size(1194, 834), 2.0),
      ('desktop', const Size(1440, 900), 1.0),
      ('short browser window', const Size(844, 390), 1.0),
    ]) {
      for (final locale in const [Locale('en'), Locale('uk')]) {
        testWidgets('should read to the end without overflow on $name '
            '(${locale.languageCode})', (tester) async {
          await openGuide(
            tester,
            size: size,
            textScale: textScale,
            locale: locale,
          );
          expect(tester.takeException(), isNull);

          await readToEnd(tester);

          expect(backButton, findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('should close with the close button', (tester) async {
      await openGuide(tester);
      await tester.tap(byId('rules_close_button'));
      await tester.pumpAndSettle();
      expect(find.byType(GameGuideScreen), findsNothing);
      expect(find.text('menu'), findsOneWidget);
    });

    testWidgets('should close with system back', (tester) async {
      await openGuide(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(GameGuideScreen), findsNothing);
      expect(find.text('menu'), findsOneWidget);
    });

    testWidgets('should close with the button at the end', (tester) async {
      await openGuide(tester);
      await readToEnd(tester);
      await tester.tap(backButton);
      await tester.pumpAndSettle();
      expect(find.byType(GameGuideScreen), findsNothing);
    });

    testWidgets('should scroll and close from the keyboard', (tester) async {
      await openGuide(tester, size: const Size(1440, 900));

      Future<double> press(LogicalKeyboardKey key) async {
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
        return offset(tester);
      }

      final line = await press(LogicalKeyboardKey.arrowDown);
      expect(line, greaterThan(0));
      final page = await press(LogicalKeyboardKey.pageDown);
      expect(page, greaterThan(line + 300));
      expect(await press(LogicalKeyboardKey.space), greaterThan(page));
      expect(await press(LogicalKeyboardKey.home), 0);
      await press(LogicalKeyboardKey.end);
      expect(backButton.hitTestable(), findsOneWidget);

      // Another width re-lays out every chapter above the current position.
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      expect(await press(LogicalKeyboardKey.home), 0);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(GameGuideScreen), findsNothing);
    });

    testWidgets('should recompute the 7 examples for another table size', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await openGuide(tester, size: const Size(1440, 900));
      final four = byId('rules_seven_players_4');
      await tester.scrollUntilVisible(
        four,
        400,
        scrollable: find.descendant(
          of: list,
          matching: find.byType(Scrollable),
        ),
      );
      await tester.ensureVisible(four);
      await tester.pumpAndSettle();
      expect(find.text('Player 4'), findsNothing);

      await tester.tap(four);
      await tester.pumpAndSettle();

      expect(find.text('Player 4'), findsWidgets);
      expect(find.text('+6 cards'), findsOneWidget);
      final option = tester.getSemantics(four).getSemanticsData();
      expect(option.identifier, 'rules_seven_players_4');
      expect(option.flagsCollection.isSelected.toBoolOrNull(), isTrue);
      handle.dispose();
    });

    testWidgets('should show the cards after a single scroll jump', (
      tester,
    ) async {
      await openGuide(tester, size: const Size(1440, 900));
      tester
          .state<ScrollableState>(
            find.descendant(of: list, matching: find.byType(Scrollable)),
          )
          .position
          .jumpTo(600);
      await tester.pumpAndSettle();

      final viewport = tester.getRect(list);
      final visible = find
          .descendant(of: list, matching: find.byType(GuideCardRow))
          .evaluate()
          .where(
            (row) =>
                tester.getRect(find.byWidget(row.widget)).center.dy <
                viewport.bottom,
          )
          .map((row) => find.byWidget(row.widget))
          .toList();
      expect(visible, isNotEmpty);
      for (final row in visible) {
        for (final fade in tester.widgetList<FadeTransition>(
          find.descendant(of: row, matching: find.byType(FadeTransition)),
        )) {
          expect(fade.opacity.value, 1);
        }
      }
    });

    testWidgets('should keep the text beside a long figure on wide screens', (
      tester,
    ) async {
      await openGuide(tester, size: const Size(1440, 900));
      final title = find.text('7: draw 2 and skip');
      await tester.scrollUntilVisible(
        title,
        300,
        scrollable: find.descendant(
          of: list,
          matching: find.byType(Scrollable),
        ),
      );
      await tester.ensureVisible(title);
      await tester.pumpAndSettle();
      final before = offset(tester);

      await tester.drag(list, const Offset(0, -300));
      await tester.pumpAndSettle();

      expect(offset(tester), greaterThan(before + 200));
      expect(
        tester.getTopLeft(title).dy,
        greaterThanOrEqualTo(tester.getTopLeft(list).dy),
      );
    });

    testWidgets('should open complete and still under reduce motion', (
      tester,
    ) async {
      await openGuide(tester, reduceMotion: true);
      expect(
        find.descendant(
          of: find.byType(GuidePage, skipOffstage: false),
          matching: find.byType(ClipPath),
        ),
        findsNothing,
      );
      for (final fade in tester.widgetList<FadeTransition>(
        find.descendant(of: list, matching: find.byType(FadeTransition)),
      )) {
        expect(fade.opacity.value, 1);
      }
    });
  });
}
