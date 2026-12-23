import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/analytics/analytics_service.dart';
import 'package:street_bridge/core/auth/account_auth_service.dart';
import 'package:street_bridge/core/auth/anonymous_auth_service.dart';
import 'package:street_bridge/core/auth/biometric_service.dart';
import 'package:street_bridge/core/config/app_flavor.dart';
import 'package:street_bridge/core/crash/crash_reporting_service.dart';
import 'package:street_bridge/core/di/injection.config.dart';
import 'package:street_bridge/core/network/realtime_connection_service.dart';
import 'package:street_bridge/core/network/realtime_token_provider.dart';
import 'package:street_bridge/core/network/supabase_edge_client.dart';
import 'package:street_bridge/core/storage/app_database.dart';
import 'package:street_bridge/core/storage/reactive_preferences.dart';
import 'package:street_bridge/features/history/data/datasources/history_local_data_source.dart';
import 'package:street_bridge/features/history/data/datasources/history_remote_data_source.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:talker_flutter/talker_flutter.dart';

final GetIt getIt = GetIt.instance;

@InjectableInit()
Future<void> configureDependencies({
  required AppConfig config,
  required AnonymousAuthService authService,
  required AccountAuthService accountAuthService,
  required BiometricService biometricService,
  required ReactivePreferences preferences,
  required Talker talker,
  required AnalyticsService analyticsService,
  required CrashReportingService crashReporting,
  SupabaseClient? supabaseClient,
}) async {
  await getIt.reset();

  AppDatabase? database;
  if (!kIsWeb) {
    database = AppDatabase();
    getIt.registerSingleton<AppDatabase>(database);
  }
  if (supabaseClient != null) {
    getIt.registerSingleton<SupabaseClient>(supabaseClient);
  }

  getIt
    ..registerSingleton<AppConfig>(config)
    ..registerSingleton<Talker>(talker)
    ..registerSingleton<CrashReportingService>(crashReporting)
    ..registerSingleton<AnonymousAuthService>(authService)
    ..registerSingleton<AccountAuthService>(accountAuthService)
    ..registerSingleton<BiometricService>(biometricService)
    ..registerSingleton<ReactivePreferences>(preferences)
    ..registerSingleton<Connectivity>(Connectivity())
    ..registerSingleton<FlutterSecureStorage>(const FlutterSecureStorage())
    ..registerSingleton<AnalyticsService>(analyticsService)
    ..registerLazySingleton<SupabaseEdgeClient>(
      () => HttpSupabaseEdgeClient(
        config: config,
        authService: authService,
        talker: talker,
      ),
    )
    ..registerLazySingleton<RealtimeTokenProvider>(
      () => EdgeRealtimeTokenProvider(getIt<SupabaseEdgeClient>(), talker),
    )
    ..registerLazySingleton<RealtimeConnectionService>(() {
      final tokenProvider = getIt<RealtimeTokenProvider>();
      return SupabaseRealtimeConnectionService(
        config.hasSupabaseConfig
            ? SupabaseClient(
                config.supabaseUrl,
                config.supabasePublishableKey,
                // Private channels are authorized with a Supabase-signed
                // Realtime token exchanged for the Firebase identity.
                accessToken: tokenProvider.getToken,
              )
            : null,
        talker,
        tokenProvider,
      );
    })
    ..registerLazySingleton<HistoryRemoteDataSource>(
      () => HistoryRemoteDataSourceImpl(getIt<SupabaseEdgeClient>()),
    )
    ..registerLazySingleton<HistoryLocalDataSource>(
      () => HistoryLocalDataSourceImpl(database, preferences),
    );

  getIt.init();
}
