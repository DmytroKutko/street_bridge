import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:street_bridge/core/analytics/analytics_service.dart';
import 'package:street_bridge/features/auth/domain/usecases/get_account_info_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/get_biometric_availability_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/get_cached_guest_profile_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/resend_email_verification_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/set_biometric_unlock_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/sign_out_use_case.dart';
import 'package:street_bridge/features/auth/domain/usecases/watch_biometric_unlock_use_case.dart';
import 'package:street_bridge/features/settings/analytics/settings_analytics.dart';
import 'package:street_bridge/features/settings/domain/usecases/set_app_language_use_case.dart';
import 'package:street_bridge/features/settings/domain/usecases/set_sfx_enabled_use_case.dart';
import 'package:street_bridge/features/settings/domain/usecases/watch_settings_use_case.dart';
import 'package:street_bridge/features/settings/presentation/bloc/account_settings_bloc.dart';
import 'package:street_bridge/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:street_bridge/features/settings/presentation/widgets/options_modal.dart';

class _MockWatchSettings extends Mock implements WatchSettingsUseCase;

class _MockSetSfx extends Mock implements SetSfxEnabledUseCase;

class _MockSetLanguage extends Mock implements SetAppLanguageUseCase;

class _MockAccountInfo extends Mock implements GetAccountInfoUseCase;

class _MockCachedProfile extends Mock implements GetCachedGuestProfileUseCase;

class _MockAvailability extends Mock implements GetBiometricAvailabilityUseCase;

class _MockWatchBiometric extends Mock implements WatchBiometricUnlockUseCase;

class _MockSetBiometric extends Mock implements SetBiometricUnlockUseCase;

class _MockResend extends Mock implements ResendEmailVerificationUseCase;

class _MockSignOut extends Mock implements SignOutUseCase;

final class _RealEnAssetLoader extends AssetLoader {
  const _RealEnAssetLoader(this.translations);

  final Map<String, dynamic> translations;

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async {
    return translations;
  }
}

void main() {
  late Map<String, dynamic> enTranslations;
  late SettingsBloc settingsBloc;
  late AccountSettingsBloc accountBloc;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
    enTranslations = jsonDecode(
      File('assets/translations/en.json').readAsStringSync(),
    ) as Map<String, dynamic>;
  });

  // Real blocs in their initial state: the modal only reads state here, so the
  // mocked use cases are never invoked.
  setUp(() {
    settingsBloc = SettingsBloc(
      _MockWatchSettings(),
      _MockSetSfx(),
      _MockSetLanguage(),
      SettingsAnalytics(const NoopAnalyticsService()),
    );
    accountBloc = AccountSettingsBloc(
      _MockAccountInfo(),
      _MockCachedProfile(),
      _MockAvailability(),
      _MockWatchBiometric(),
      _MockSetBiometric(),
      _MockResend(),
      _MockSignOut(),
    );
  });

  tearDown(() async {
    await settingsBloc.close();
    await accountBloc.close();
  });

  Widget buildSubject() {
    return EasyLocalization(
      supportedLocales: const [Locale('en')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      assetLoader: _RealEnAssetLoader(enTranslations),
      child: Builder(
        builder: (context) => MaterialApp(
          localizationsDelegates: context.localizationDelegates,
          supportedLocales: context.supportedLocales,
          locale: context.locale,
          home: Scaffold(
            body: MultiBlocProvider(
              providers: [
                BlocProvider<SettingsBloc>.value(value: settingsBloc),
                BlocProvider<AccountSettingsBloc>.value(value: accountBloc),
              ],
              child: OptionsModal(appVersion: 'v1.0.1 (15)', onClose: () {}),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('shows the app version line with its semantics identifier', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    final versionLine = find.byKey(
      const ValueKey<String>('options_app_version'),
    );
    expect(versionLine, findsOneWidget);
    expect(find.text('Version v1.0.1 (15)'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.identifier == 'options_app_version',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
