import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/auth/biometric_service.dart';

class _MockLocalAuthentication extends Mock implements LocalAuthentication;

void main() {
  late _MockLocalAuthentication localAuth;

  setUp(() {
    localAuth = _MockLocalAuthentication();
  });

  LocalAuthBiometricService buildService({
    bool isWeb = false,
    TargetPlatform platform = TargetPlatform.android,
  }) {
    return LocalAuthBiometricService(
      localAuth: localAuth,
      isWeb: isWeb,
      platform: platform,
    );
  }

  void stubAuthenticate(Future<bool> Function() answer) {
    when(
      () => localAuth.authenticate(
        localizedReason: any(named: 'localizedReason'),
        persistAcrossBackgrounding: any(named: 'persistAcrossBackgrounding'),
      ),
    ).thenAnswer((_) => answer());
  }

  group('LocalAuthBiometricService platform support', () {
    test('should support only Android and iOS', () {
      expect(
        LocalAuthBiometricService.supportsPlatform(
          isWeb: false,
          platform: TargetPlatform.iOS,
        ),
        isTrue,
      );
      expect(
        LocalAuthBiometricService.supportsPlatform(
          isWeb: true,
          platform: TargetPlatform.android,
        ),
        isFalse,
      );
      expect(
        LocalAuthBiometricService.supportsPlatform(
          isWeb: false,
          platform: TargetPlatform.linux,
        ),
        isFalse,
      );
    });

    test('should never call local_auth on an unsupported platform', () async {
      final service = buildService(platform: TargetPlatform.linux);

      expect(await service.isDeviceSupported(), isFalse);
      expect(
        await service.authenticate(reason: 'Unlock'),
        BiometricAuthResult.unavailable,
      );
      verifyZeroInteractions(localAuth);
    });

    test('should treat a device support error as unsupported', () async {
      when(() => localAuth.isDeviceSupported())
          .thenThrow(PlatformException(code: 'boom'));

      expect(await buildService().isDeviceSupported(), isFalse);
    });
  });

  group('LocalAuthBiometricService.authenticate', () {
    test(
      'should return success and keep the prompt across backgrounding',
      () async {
        stubAuthenticate(() async => true);

        final result = await buildService().authenticate(reason: 'Unlock');

        expect(result, BiometricAuthResult.success);
        verify(
          () => localAuth.authenticate(
            localizedReason: 'Unlock',
            persistAcrossBackgrounding: true,
          ),
        ).called(1);
      },
    );

    test('should return failed when the prompt is not passed', () async {
      stubAuthenticate(() async => false);

      expect(
        await buildService().authenticate(reason: 'Unlock'),
        BiometricAuthResult.failed,
      );
    });

    test('should map a user cancel to cancelled', () async {
      stubAuthenticate(
        () => Future.error(
          const LocalAuthException(code: LocalAuthExceptionCode.userCanceled),
        ),
      );

      expect(
        await buildService().authenticate(reason: 'Unlock'),
        BiometricAuthResult.cancelled,
      );
    });

    test('should map exception codes onto results', () {
      expect(
        LocalAuthBiometricService.mapExceptionCode(
          LocalAuthExceptionCode.noBiometricsEnrolled,
        ),
        BiometricAuthResult.unavailable,
      );
      expect(
        LocalAuthBiometricService.mapExceptionCode(
          LocalAuthExceptionCode.biometricLockout,
        ),
        BiometricAuthResult.lockedOut,
      );
      expect(
        LocalAuthBiometricService.mapExceptionCode(
          LocalAuthExceptionCode.deviceError,
        ),
        BiometricAuthResult.failed,
      );
    });
  });
}
