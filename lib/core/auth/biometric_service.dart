import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

/// Outcome of a system biometric / device-credential prompt.
enum BiometricAuthResult {
  success,

  /// The prompt was shown but not passed (wrong finger, device error).
  failed,

  /// The user or the system dismissed the prompt.
  cancelled,

  /// Too many attempts; the system blocks the prompt for a while.
  lockedOut,

  /// No biometrics / device PIN available or enrolled.
  unavailable,
}

/// SDK-free wrapper over the platform biometric prompt (`local_auth`).
abstract interface class BiometricService {
  /// Whether biometric unlock is offered on this platform at all
  /// (Android / iOS only; never Web or Linux).
  bool get isPlatformSupported;

  /// Whether the device can authenticate with biometrics or a device PIN.
  Future<bool> isDeviceSupported();

  /// Shows the system prompt with the localized [reason]; never throws.
  Future<BiometricAuthResult> authenticate({required String reason});
}

/// `local_auth` 3.x implementation of [BiometricService].
final class LocalAuthBiometricService implements BiometricService {
  LocalAuthBiometricService({
    LocalAuthentication? localAuth,
    bool? isWeb,
    TargetPlatform? platform,
  }) : _localAuth = localAuth ?? LocalAuthentication(),
       isPlatformSupported = supportsPlatform(
         isWeb: isWeb ?? kIsWeb,
         platform: platform ?? defaultTargetPlatform,
       );

  final LocalAuthentication _localAuth;

  @override
  final bool isPlatformSupported;

  /// Biometric unlock is only offered on Android and iOS.
  static bool supportsPlatform({
    required bool isWeb,
    required TargetPlatform platform,
  }) {
    return !isWeb &&
        (platform == TargetPlatform.android || platform == TargetPlatform.iOS);
  }

  @override
  Future<bool> isDeviceSupported() async {
    if (!isPlatformSupported) {
      return false;
    }
    try {
      return await _localAuth.isDeviceSupported();
    } on Object {
      return false;
    }
  }

  @override
  Future<BiometricAuthResult> authenticate({required String reason}) async {
    if (!isPlatformSupported) {
      return BiometricAuthResult.unavailable;
    }
    try {
      final passed = await _localAuth.authenticate(
        localizedReason: reason,
        // `biometricOnly` stays false: a device PIN / pattern / passcode
        // counts as a valid unlock.
        persistAcrossBackgrounding: true,
      );
      return passed ? BiometricAuthResult.success : BiometricAuthResult.failed;
    } on LocalAuthException catch (error) {
      return mapExceptionCode(error.code);
    } on PlatformException {
      return BiometricAuthResult.failed;
    }
  }

  /// Maps `local_auth` error codes onto [BiometricAuthResult].
  static BiometricAuthResult mapExceptionCode(LocalAuthExceptionCode code) {
    return switch (code) {
      LocalAuthExceptionCode.userCanceled ||
      LocalAuthExceptionCode.systemCanceled ||
      LocalAuthExceptionCode.timeout ||
      LocalAuthExceptionCode.userRequestedFallback ||
      LocalAuthExceptionCode.authInProgress => BiometricAuthResult.cancelled,
      LocalAuthExceptionCode.temporaryLockout ||
      LocalAuthExceptionCode.biometricLockout => BiometricAuthResult.lockedOut,
      LocalAuthExceptionCode.noCredentialsSet ||
      LocalAuthExceptionCode.noBiometricsEnrolled ||
      LocalAuthExceptionCode.noBiometricHardware ||
      LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable ||
      LocalAuthExceptionCode.uiUnavailable => BiometricAuthResult.unavailable,
      _ => BiometricAuthResult.failed,
    };
  }
}

/// Safe fallback for Web and desktop targets.
final class UnsupportedPlatformBiometricService implements BiometricService {
  const UnsupportedPlatformBiometricService();

  @override
  bool get isPlatformSupported => false;

  @override
  Future<bool> isDeviceSupported() async => false;

  @override
  Future<BiometricAuthResult> authenticate({required String reason}) async =>
      BiometricAuthResult.unavailable;
}
