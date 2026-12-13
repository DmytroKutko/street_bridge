import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:street_bridge/core/auth/biometric_service.dart';
import 'package:street_bridge/core/error/error_mapper.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/storage/preference_keys.dart';
import 'package:street_bridge/core/storage/reactive_preferences.dart';
import 'package:street_bridge/features/auth/domain/entities/auth_failure_codes.dart';
import 'package:street_bridge/features/auth/domain/repositories/biometric_repository.dart';
import 'package:talker_flutter/talker_flutter.dart';

/// Device-local biometric unlock: the toggle and the one-time offer flag
/// live in [ReactivePreferences]; the prompt goes through [BiometricService].
@LazySingleton(as: BiometricRepository)
final class BiometricRepositoryImpl implements BiometricRepository {
  const BiometricRepositoryImpl(this._service, this._preferences, this._talker);

  final BiometricService _service;
  final ReactivePreferences _preferences;
  final Talker _talker;

  @override
  Future<bool> isAvailable() async {
    if (!_service.isPlatformSupported) {
      return false;
    }
    return await _service.isDeviceSupported();
  }

  @override
  bool get isUnlockEnabled =>
      _preferences.get(PreferenceKeys.biometricUnlockEnabled);

  @override
  Stream<bool> watchUnlockEnabled() =>
      _preferences.watch(PreferenceKeys.biometricUnlockEnabled);

  @override
  Future<Either<Failure, Unit>> setUnlockEnabled({
    required bool enabled,
    required String reason,
  }) async {
    if (enabled) {
      final result = await _service.authenticate(reason: reason);
      if (result != BiometricAuthResult.success) {
        _talker.info('[BiometricRepository] enable not confirmed: $result');
        return Left(
          AuthFailure(
            'Biometric confirmation failed.',
            code: result == BiometricAuthResult.unavailable
                ? AuthFailureCodes.biometricUnavailable
                : AuthFailureCodes.biometricFailed,
          ),
        );
      }
    }
    return await _put(PreferenceKeys.biometricUnlockEnabled, enabled);
  }

  @override
  Future<Either<Failure, bool>> authenticate({required String reason}) async {
    final result = await _service.authenticate(reason: reason);
    return switch (result) {
      BiometricAuthResult.success => const Right(true),
      BiometricAuthResult.unavailable => const Left(
        AuthFailure(
          'Biometric unlock is not available on this device.',
          code: AuthFailureCodes.biometricUnavailable,
        ),
      ),
      BiometricAuthResult.failed ||
      BiometricAuthResult.cancelled ||
      BiometricAuthResult.lockedOut => const Right(false),
    };
  }

  @override
  bool get wasOfferShown =>
      _preferences.get(PreferenceKeys.biometricOfferShown);

  @override
  Future<Either<Failure, Unit>> markOfferShown() {
    return _put(PreferenceKeys.biometricOfferShown, true);
  }

  @override
  Future<Either<Failure, Unit>> reset() async {
    try {
      await _preferences.delete(PreferenceKeys.biometricUnlockEnabled);
      await _preferences.delete(PreferenceKeys.biometricOfferShown);
      return const Right(unit);
    } on Object catch (error, stackTrace) {
      _talker.handle(error, stackTrace, '[BiometricRepository] reset failed');
      return Left(mapExceptionToFailure(error));
    }
  }

  Future<Either<Failure, Unit>> _put(
    PreferenceKey<bool> key,
    bool value,
  ) async {
    try {
      await _preferences.put(key, value);
      return const Right(unit);
    } on Object catch (error, stackTrace) {
      _talker.handle(error, stackTrace, '[BiometricRepository] ${key.name}');
      return Left(mapExceptionToFailure(error));
    }
  }
}
