import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/core/config/firebase_config.dart';

void main() {
  const fullConfig = FirebaseConfig(
    projectId: 'street-bridge-test',
    messagingSenderId: '1234567890',
    storageBucket: 'street-bridge-test.firebasestorage.app',
    authDomain: 'street-bridge-test.firebaseapp.com',
    webApiKey: 'web-key',
    webAppId: '1:123:web:abc',
    androidApiKey: 'android-key',
    androidAppId: '1:123:android:def',
    iosApiKey: 'ios-key',
    iosAppId: '1:123:ios:ghi',
    iosBundleId: 'io.github.dkutko.streetbridge',
  );

  group('FirebaseConfig', () {
    test('builds Web FirebaseOptions when web values are present', () {
      final options = fullConfig.toFirebaseOptions(
        isWebOverride: true,
        platformOverride: TargetPlatform.linux,
      );

      expect(options, isNotNull);
      expect(options!.apiKey, 'web-key');
      expect(options.appId, '1:123:web:abc');
      expect(options.authDomain, 'street-bridge-test.firebaseapp.com');
    });

    test('builds Android and iOS FirebaseOptions for mobile targets', () {
      final android = fullConfig.toFirebaseOptions(
        isWebOverride: false,
        platformOverride: TargetPlatform.android,
      );
      final ios = fullConfig.toFirebaseOptions(
        isWebOverride: false,
        platformOverride: TargetPlatform.iOS,
      );

      expect(android, isNotNull);
      expect(android!.apiKey, 'android-key');
      expect(android.appId, '1:123:android:def');

      expect(ios, isNotNull);
      expect(ios!.apiKey, 'ios-key');
      expect(ios.appId, '1:123:ios:ghi');
      expect(ios.iosBundleId, 'io.github.dkutko.streetbridge');
    });

    test('returns null on unsupported Linux desktop target', () {
      final linux = fullConfig.toFirebaseOptions(
        isWebOverride: false,
        platformOverride: TargetPlatform.linux,
      );

      expect(linux, isNull);
      expect(
        FirebaseConfig.isPlatformSupported(
          isWeb: false,
          platform: TargetPlatform.linux,
        ),
        isFalse,
      );
    });

    test('guards Crashlytics to Android and iOS non-web targets only', () {
      expect(
        FirebaseConfig.isCrashlyticsSupported(
          isWeb: false,
          platform: TargetPlatform.android,
        ),
        isTrue,
      );
      expect(
        FirebaseConfig.isCrashlyticsSupported(
          isWeb: false,
          platform: TargetPlatform.iOS,
        ),
        isTrue,
      );
      expect(
        FirebaseConfig.isCrashlyticsSupported(
          isWeb: true,
          platform: TargetPlatform.android,
        ),
        isFalse,
      );
      expect(
        FirebaseConfig.isCrashlyticsSupported(
          isWeb: false,
          platform: TargetPlatform.linux,
        ),
        isFalse,
      );
    });

    test('returns null when config is empty', () {
      const empty = FirebaseConfig.empty();
      expect(
        empty.toFirebaseOptions(
          isWebOverride: false,
          platformOverride: TargetPlatform.android,
        ),
        isNull,
      );
    });
  });
}
