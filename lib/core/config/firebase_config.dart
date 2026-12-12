import 'package:equatable/equatable.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Environment-loaded Firebase configuration for the active platform.
///
/// Keeping Firebase keys in `--dart-define-from-file=.env.{dev,prod}` avoids
/// committing client API keys into tracked source files while supporting
/// Android, iOS, and Web without external codegen during CI runs.
class FirebaseConfig extends Equatable {
  const FirebaseConfig({
    required this.projectId,
    required this.messagingSenderId,
    required this.storageBucket,
    required this.authDomain,
    required this.webApiKey,
    required this.webAppId,
    required this.androidApiKey,
    required this.androidAppId,
    required this.iosApiKey,
    required this.iosAppId,
    required this.iosBundleId,
  });

  const FirebaseConfig.empty()
    : projectId = '',
      messagingSenderId = '',
      storageBucket = '',
      authDomain = '',
      webApiKey = '',
      webAppId = '',
      androidApiKey = '',
      androidAppId = '',
      iosApiKey = '',
      iosAppId = '',
      iosBundleId = '';

  factory FirebaseConfig.fromEnvironment() {
    return const FirebaseConfig(
      projectId: String.fromEnvironment('FIREBASE_PROJECT_ID'),
      messagingSenderId: String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID'),
      storageBucket: String.fromEnvironment('FIREBASE_STORAGE_BUCKET'),
      authDomain: String.fromEnvironment('FIREBASE_AUTH_DOMAIN'),
      webApiKey: String.fromEnvironment('FIREBASE_WEB_API_KEY'),
      webAppId: String.fromEnvironment('FIREBASE_WEB_APP_ID'),
      androidApiKey: String.fromEnvironment('FIREBASE_ANDROID_API_KEY'),
      androidAppId: String.fromEnvironment('FIREBASE_ANDROID_APP_ID'),
      iosApiKey: String.fromEnvironment('FIREBASE_IOS_API_KEY'),
      iosAppId: String.fromEnvironment('FIREBASE_IOS_APP_ID'),
      iosBundleId: String.fromEnvironment(
        'FIREBASE_IOS_BUNDLE_ID',
        defaultValue: 'io.github.dkutko.streetbridge',
      ),
    );
  }

  final String projectId;
  final String messagingSenderId;
  final String storageBucket;
  final String authDomain;
  final String webApiKey;
  final String webAppId;
  final String androidApiKey;
  final String androidAppId;
  final String iosApiKey;
  final String iosAppId;
  final String iosBundleId;

  bool get _hasSharedCore =>
      projectId.isNotEmpty && messagingSenderId.isNotEmpty;

  /// Returns whether Firebase Flutter SDKs support the given runtime target.
  static bool isPlatformSupported({
    required bool isWeb,
    required TargetPlatform platform,
  }) {
    if (isWeb) {
      return true;
    }
    return platform == TargetPlatform.android || platform == TargetPlatform.iOS;
  }

  /// Returns whether Crashlytics native collection is supported on this target.
  static bool isCrashlyticsSupported({
    required bool isWeb,
    required TargetPlatform platform,
  }) {
    return !isWeb &&
        (platform == TargetPlatform.android || platform == TargetPlatform.iOS);
  }

  /// Builds [FirebaseOptions] for the target platform, or `null` if unsupported
  /// (e.g., Linux desktop) or when required env values are absent.
  FirebaseOptions? toFirebaseOptions({
    bool? isWebOverride,
    TargetPlatform? platformOverride,
  }) {
    final isWeb = isWebOverride ?? kIsWeb;
    final platform = platformOverride ?? defaultTargetPlatform;

    if (!_hasSharedCore ||
        !isPlatformSupported(isWeb: isWeb, platform: platform)) {
      return null;
    }

    if (isWeb) {
      if (webApiKey.isEmpty || webAppId.isEmpty) {
        return null;
      }
      return FirebaseOptions(
        apiKey: webApiKey,
        appId: webAppId,
        messagingSenderId: messagingSenderId,
        projectId: projectId,
        authDomain: authDomain.isEmpty ? null : authDomain,
        storageBucket: storageBucket.isEmpty ? null : storageBucket,
      );
    }

    return switch (platform) {
      TargetPlatform.android =>
        androidApiKey.isEmpty || androidAppId.isEmpty
            ? null
            : FirebaseOptions(
                apiKey: androidApiKey,
                appId: androidAppId,
                messagingSenderId: messagingSenderId,
                projectId: projectId,
                storageBucket: storageBucket.isEmpty ? null : storageBucket,
              ),
      TargetPlatform.iOS =>
        iosApiKey.isEmpty || iosAppId.isEmpty
            ? null
            : FirebaseOptions(
                apiKey: iosApiKey,
                appId: iosAppId,
                messagingSenderId: messagingSenderId,
                projectId: projectId,
                storageBucket: storageBucket.isEmpty ? null : storageBucket,
                iosBundleId: iosBundleId.isEmpty ? null : iosBundleId,
              ),
      _ => null,
    };
  }

  bool get hasConfigForCurrentPlatform => toFirebaseOptions() != null;

  @override
  List<Object?> get props => [
    projectId,
    messagingSenderId,
    storageBucket,
    authDomain,
    webApiKey,
    webAppId,
    androidApiKey,
    androidAppId,
    iosApiKey,
    iosAppId,
    iosBundleId,
  ];
}
