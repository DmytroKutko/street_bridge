import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/core/config/google_sign_in_config.dart';

void main() {
  group('GoogleSignInConfig.isConfiguredFor', () {
    const config = GoogleSignInConfig(
      serverClientId: 'server-id',
      iosClientId: '',
    );

    test('should always be configured on Web (Firebase popup)', () {
      expect(
        const GoogleSignInConfig.empty().isConfiguredFor(
          isWeb: true,
          platform: TargetPlatform.android,
        ),
        isTrue,
      );
    });

    test('should require the matching native client ID', () {
      expect(
        config.isConfiguredFor(isWeb: false, platform: TargetPlatform.android),
        isTrue,
      );
      expect(
        config.isConfiguredFor(isWeb: false, platform: TargetPlatform.iOS),
        isFalse,
      );
      expect(
        config.isConfiguredFor(isWeb: false, platform: TargetPlatform.linux),
        isFalse,
      );
    });
  });
}
