import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:street_bridge/app.dart';
import 'package:street_bridge/core/analytics/analytics_mode.dart';
import 'package:street_bridge/core/analytics/analytics_service.dart';
import 'package:street_bridge/core/auth/account_auth_service.dart';
import 'package:street_bridge/core/auth/anonymous_auth_service.dart';
import 'package:street_bridge/core/auth/biometric_service.dart';
import 'package:street_bridge/core/config/app_flavor.dart';
import 'package:street_bridge/core/config/firebase_config.dart';
import 'package:street_bridge/core/di/injection.dart';
import 'package:street_bridge/core/lifecycle/app_lifecycle_service.dart';
import 'package:street_bridge/core/localization/app_locales.dart';
import 'package:street_bridge/core/logging/app_logger.dart';
import 'package:street_bridge/core/logging/frame_timing_monitor.dart';
import 'package:street_bridge/core/network/realtime_connection_service.dart';
import 'package:street_bridge/core/network/realtime_lifecycle_binder.dart';
import 'package:street_bridge/core/responsive/responsive_layout.dart';
import 'package:street_bridge/core/storage/preference_keys.dart';
import 'package:street_bridge/core/storage/reactive_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> bootstrap(AppFlavor flavor) async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  await enforceResponsiveOrientationPolicy();

  final config = AppConfig.fromEnvironment(flavor);
  final talker = createAppTalker();
  installBlocObserver(talker);
  FrameTimingMonitor(talker).attach();

  AnonymousAuthService authService = const UnsupportedPlatformAuthService();
  AccountAuthService accountAuthService =
      const UnsupportedPlatformAccountAuthService();
  AnalyticsService analyticsService = const NoopAnalyticsService();

  final firebaseOptions = config.firebaseConfig.toFirebaseOptions();
  if (firebaseOptions != null) {
    try {
      await Firebase.initializeApp(options: firebaseOptions);
      _configureCrashlyticsIfSupported();
      authService = FirebaseAnonymousAuthService();
      accountAuthService = FirebaseAccountAuthService(
        googleConfig: config.googleSignInConfig,
      );
      analyticsService = FirebaseAnalyticsService(
        talker,
        mode: AnalyticsMode.resolve(
          flavor: flavor,
          isReleaseBuild: kReleaseMode,
        ),
      );
      unawaited(analyticsService.logEvent('app_open'));
    } on Object catch (error, stackTrace) {
      talker.handle(error, stackTrace, 'Firebase initialization failed');
    }
  }

  SupabaseClient? supabaseClient;
  if (config.hasSupabaseConfig) {
    await Supabase.initialize(
      url: config.supabaseUrl,
      publishableKey: config.supabasePublishableKey,
      accessToken: firebaseOptions != null
          ? () => authService.getIdToken()
          : null,
    );
    supabaseClient = Supabase.instance.client;
  }

  final preferences = await SharedReactivePreferences.create();
  await configureDependencies(
    config: config,
    authService: authService,
    accountAuthService: accountAuthService,
    biometricService: _createBiometricService(),
    preferences: preferences,
    talker: talker,
    analyticsService: analyticsService,
    supabaseClient: supabaseClient,
  );

  if (shouldSuspendRealtimeInBackground(
    isWeb: kIsWeb,
    platform: defaultTargetPlatform,
  )) {
    RealtimeLifecycleBinder(
      FlutterAppLifecycleService(),
      getIt<RealtimeConnectionService>(),
      talker,
    ).start();
  }

  runApp(
    EasyLocalization(
      supportedLocales: AppLocales.supported,
      path: AppLocales.translationsPath,
      fallbackLocale: AppLocales.fallback,
      // The language choice lives in ReactivePreferences (Options), so the
      // first frame already uses it and easy_localization keeps no copy.
      startLocale: AppLocales.forcedLocale(
        preferences.get(PreferenceKeys.appLanguage),
      ),
      saveLocale: false,
      // Use CLDR plural categories (uk needs one/few/many), not the 0/1/2 rule.
      ignorePluralRules: false,
      child: StreetBridgeApp(config: config),
    ),
  );
}

/// Biometric unlock exists only on Android / iOS; Web and Linux get a no-op.
BiometricService _createBiometricService() {
  return LocalAuthBiometricService.supportsPlatform(
        isWeb: kIsWeb,
        platform: defaultTargetPlatform,
      )
      ? LocalAuthBiometricService()
      : const UnsupportedPlatformBiometricService();
}

void _configureCrashlyticsIfSupported() {
  if (!FirebaseConfig.isCrashlyticsSupported(
    isWeb: kIsWeb,
    platform: defaultTargetPlatform,
  )) {
    return;
  }

  FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
  PlatformDispatcher.instance.onError = (error, stack) {
    unawaited(
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true),
    );
    return true;
  };
}
