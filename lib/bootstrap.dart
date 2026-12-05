import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:street_bridge/app.dart';
import 'package:street_bridge/core/config/app_flavor.dart';
import 'package:street_bridge/core/network/health_check_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> bootstrap(AppFlavor flavor) async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.fromEnvironment(flavor);

  HealthCheckFetcher? healthCheckFetcher;
  if (config.hasSupabaseConfig) {
    await Supabase.initialize(
      url: config.supabaseUrl,
      publishableKey: config.supabasePublishableKey,
    );
    healthCheckFetcher = const SupabaseHealthCheckService().fetchHealth;
  }

  runApp(
    StreetBridgeApp(
      config: config,
      healthCheckFetcher: healthCheckFetcher,
    ),
  );
}
