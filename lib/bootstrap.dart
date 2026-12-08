import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:street_bridge/app.dart';
import 'package:street_bridge/core/auth/anonymous_auth_service.dart';
import 'package:street_bridge/core/config/app_flavor.dart';
import 'package:street_bridge/core/config/firebase_config.dart';
import 'package:street_bridge/core/network/health_check_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> bootstrap(AppFlavor flavor) async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.fromEnvironment(flavor);

  AnonymousAuthService authService = const UnsupportedPlatformAuthService();
  AnonymousSession? initialSession;
  String? authError;

  final firebaseOptions = config.firebaseConfig.toFirebaseOptions();
  if (firebaseOptions != null) {
    try {
      await Firebase.initializeApp(options: firebaseOptions);
      _configureCrashlyticsIfSupported();
      authService = FirebaseAnonymousAuthService();
      initialSession = await authService.ensureSignedIn();
      await _logAppOpenAnalytics();
    } on Object catch (error) {
      authError = error.toString();
    }
  } else if (!FirebaseConfig.isPlatformSupported(
    isWeb: kIsWeb,
    platform: defaultTargetPlatform,
  )) {
    initialSession = const AnonymousSession.unsupportedPlatform();
  }

  HealthCheckFetcher? healthCheckFetcher;
  if (config.hasSupabaseConfig) {
    await Supabase.initialize(
      url: config.supabaseUrl,
      publishableKey: config.supabasePublishableKey,
      accessToken: firebaseOptions != null
          ? () => authService.getIdToken()
          : null,
    );
    healthCheckFetcher = const SupabaseHealthCheckService().fetchHealth;
  }

  runApp(
    StreetBridgeApp(
      config: config,
      initialSession: initialSession,
      initialAuthError: authError,
      healthCheckFetcher: healthCheckFetcher,
    ),
  );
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

Future<void> _logAppOpenAnalytics() async {
  try {
    await FirebaseAnalytics.instance.logAppOpen();
  } on Object {
    // Analytics must never block app startup (e.g., blocked by browser privacy extensions).
  }
}
