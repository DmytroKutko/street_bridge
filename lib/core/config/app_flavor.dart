import 'package:street_bridge/core/config/firebase_config.dart';
import 'package:street_bridge/core/config/google_sign_in_config.dart';

enum AppFlavor {
  dev,
  prod;

  bool get isDev => this == AppFlavor.dev;
  bool get isProd => this == AppFlavor.prod;

  String get displayName => switch (this) {
    AppFlavor.dev => 'Street Bridge (Dev)',
    AppFlavor.prod => 'Street Bridge',
  };
}

class AppConfig {
  const AppConfig({
    required this.flavor,
    required this.supabaseUrl,
    required this.supabasePublishableKey,
    this.firebaseConfig = const FirebaseConfig.empty(),
    this.googleSignInConfig = const GoogleSignInConfig.empty(),
  });

  factory AppConfig.fromEnvironment(AppFlavor flavor) {
    const definedSupabaseUrl = String.fromEnvironment('SUPABASE_URL');
    const definedPublishableKey = String.fromEnvironment(
      'SUPABASE_PUBLISHABLE_KEY',
    );

    final defaultDevSupabaseUrl = flavor.isDev ? 'http://127.0.0.1:54321' : '';

    return AppConfig(
      flavor: flavor,
      supabaseUrl: definedSupabaseUrl.isNotEmpty
          ? definedSupabaseUrl
          : defaultDevSupabaseUrl,
      supabasePublishableKey: definedPublishableKey,
      firebaseConfig: FirebaseConfig.fromEnvironment(),
      googleSignInConfig: GoogleSignInConfig.fromEnvironment(),
    );
  }

  final AppFlavor flavor;
  final String supabaseUrl;
  final String supabasePublishableKey;
  final FirebaseConfig firebaseConfig;
  final GoogleSignInConfig googleSignInConfig;

  bool get hasSupabaseConfig =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;

  bool get hasFirebaseConfig => firebaseConfig.hasConfigForCurrentPlatform;
}
