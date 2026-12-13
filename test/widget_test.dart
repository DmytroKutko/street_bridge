import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:street_bridge/app.dart';
import 'package:street_bridge/core/config/app_flavor.dart';
import 'package:street_bridge/core/usecases/use_case.dart';
import 'package:street_bridge/features/settings/domain/entities/app_settings.dart';
import 'package:street_bridge/features/settings/domain/usecases/set_app_language_use_case.dart';
import 'package:street_bridge/features/settings/domain/usecases/set_sfx_enabled_use_case.dart';
import 'package:street_bridge/features/settings/domain/usecases/watch_settings_use_case.dart';
import 'package:street_bridge/features/settings/presentation/bloc/settings_bloc.dart';

class _MockWatchSettingsUseCase extends Mock implements WatchSettingsUseCase;

class _MockSetSfxEnabledUseCase extends Mock implements SetSfxEnabledUseCase;

class _MockSetAppLanguageUseCase extends Mock implements SetAppLanguageUseCase;

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
    registerFallbackValue(const NoParams());
    registerFallbackValue(const SetSfxEnabledParams(enabled: true));
  });

  group('StreetBridgeApp root shell', () {
    testWidgets('mounts Midnight Club theme, router, and SettingsBloc', (
      tester,
    ) async {
      final watchSettings = _MockWatchSettingsUseCase();
      final setSfx = _MockSetSfxEnabledUseCase();
      when(() => watchSettings(any()))
          .thenAnswer((_) => Stream.value(const Right(AppSettings())));
      when(() => setSfx(any())).thenAnswer((_) async => const Right(unit));

      final settingsBloc = SettingsBloc(
        watchSettings,
        setSfx,
        _MockSetAppLanguageUseCase(),
      );
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const Scaffold(
              body: Center(child: Text('Street Bridge Ready')),
            ),
          ),
        ],
      );
      addTearDown(() async {
        router.dispose();
        await settingsBloc.close();
      });

      final config = AppConfig.fromEnvironment(AppFlavor.dev);
      await tester.pumpWidget(
        EasyLocalization(
          supportedLocales: const [Locale('en')],
          path: 'assets/translations',
          fallbackLocale: const Locale('en'),
          child: StreetBridgeApp(
            config: config,
            router: router,
            settingsBloc: settingsBloc,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Street Bridge Ready'), findsOneWidget);
    });
  });
}
