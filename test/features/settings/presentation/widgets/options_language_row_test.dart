import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:street_bridge/core/analytics/analytics_service.dart';
import 'package:street_bridge/core/localization/app_language.dart';
import 'package:street_bridge/features/settings/analytics/settings_analytics.dart';
import 'package:street_bridge/features/settings/domain/usecases/set_app_language_use_case.dart';
import 'package:street_bridge/features/settings/domain/usecases/set_sfx_enabled_use_case.dart';
import 'package:street_bridge/features/settings/domain/usecases/watch_settings_use_case.dart';
import 'package:street_bridge/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:street_bridge/features/settings/presentation/widgets/options_language_row.dart';

import '../../../../helpers/file_translations_loader.dart';

class _MockWatchSettings extends Mock implements WatchSettingsUseCase;

class _MockSetSfx extends Mock implements SetSfxEnabledUseCase;

class _MockSetLanguage extends Mock implements SetAppLanguageUseCase;

void main() {
  late _MockSetLanguage setLanguage;
  late SettingsBloc settingsBloc;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
    registerFallbackValue(
      const SetAppLanguageParams(language: AppLanguage.system),
    );
  });

  setUp(() {
    setLanguage = _MockSetLanguage();
    when(() => setLanguage(any())).thenAnswer((_) async => const Right(unit));
  });

  // The bloc is created inside the test body so its stream deliveries run in
  // the widget tester's fake-async zone.
  Widget buildSubject({required bool useBottomSheet}) {
    settingsBloc = SettingsBloc(
      _MockWatchSettings(),
      _MockSetSfx(),
      setLanguage,
      SettingsAnalytics(const NoopAnalyticsService()),
    );
    addTearDown(settingsBloc.close);
    return localizedTestApp(
      locale: const Locale('uk'),
      child: Scaffold(
        body: Center(
          // Narrowest phone panel width (360 px screen − paddings).
          child: SizedBox(
            width: 300,
            child: BlocProvider<SettingsBloc>.value(
              value: settingsBloc,
              child: OptionsLanguageRow(useBottomSheet: useBottomSheet),
            ),
          ),
        ),
      ),
    );
  }

  final selector = find.byKey(
    const ValueKey<String>('options_language_selector'),
  );
  Finder option(String code) =>
      find.byKey(ValueKey<String>('options_language_option_$code'));

  testWidgets('shows the active language without overflow', (tester) async {
    await tester.pumpWidget(buildSubject(useBottomSheet: true));
    await tester.pumpAndSettle();

    expect(find.text('Мова'), findsOneWidget);
    expect(selector, findsOneWidget);
    expect(find.text('Українська'), findsOneWidget);
    expect(find.text('Системна'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bottom sheet lists languages and dispatches the pick', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject(useBottomSheet: true));
    await tester.pumpAndSettle();

    await tester.tap(selector);
    await tester.pumpAndSettle();

    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            w.properties.identifier == 'options_language_sheet',
      ),
      findsOneWidget,
    );
    expect(option('en'), findsOneWidget);
    expect(option('uk'), findsOneWidget);

    await tester.tap(option('en'));
    await tester.pumpAndSettle();

    verify(
      () => setLanguage(const SetAppLanguageParams(language: AppLanguage.en)),
    ).called(1);
    expect(settingsBloc.state.appLanguage, AppLanguage.en);
    expect(option('en'), findsNothing);
  });

  testWidgets('dropdown lists languages and dispatches the pick', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject(useBottomSheet: false));
    await tester.pumpAndSettle();

    await tester.tap(selector);
    await tester.pumpAndSettle();
    expect(option('en'), findsOneWidget);
    expect(option('uk'), findsOneWidget);

    await tester.tap(option('en'));
    await tester.pumpAndSettle();

    verify(
      () => setLanguage(const SetAppLanguageParams(language: AppLanguage.en)),
    ).called(1);
    expect(option('en'), findsNothing);
  });

  testWidgets('resolves Ukrainian plural forms for card counts', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject(useBottomSheet: true));
    await tester.pumpAndSettle();

    String cards(int count) => 'game.cards_short'.plural(count, name: 'count');
    expect(cards(1), '1 карта');
    expect(cards(21), '21 карта');
    expect(cards(3), '3 карти');
    expect(cards(22), '22 карти');
    expect(cards(5), '5 карт');
    expect(cards(11), '11 карт');
    expect(cards(0), '0 карт');
  });
}
