import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:street_bridge/core/auth/biometric_service.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/storage/preference_keys.dart';
import 'package:street_bridge/core/storage/reactive_preferences.dart';
import 'package:street_bridge/features/auth/data/repositories/biometric_repository_impl.dart';
import 'package:street_bridge/features/auth/domain/entities/auth_failure_codes.dart';
import 'package:talker_flutter/talker_flutter.dart';

class _MockBiometricService extends Mock implements BiometricService;

class _MockReactivePreferences extends Mock implements ReactivePreferences;

void main() {
  late _MockBiometricService service;
  late _MockReactivePreferences preferences;
  late BiometricRepositoryImpl repository;

  setUpAll(() {
    registerFallbackValue(PreferenceKeys.biometricUnlockEnabled);
  });

  setUp(() {
    service = _MockBiometricService();
    preferences = _MockReactivePreferences();
    repository = BiometricRepositoryImpl(
      service,
      preferences,
      Talker(settings: TalkerSettings(useConsoleLogs: false)),
    );
    when(() => preferences.put<bool>(any(), any())).thenAnswer((_) async {});
    when(() => preferences.delete<bool>(any())).thenAnswer((_) async {});
    when(() => service.isPlatformSupported).thenReturn(true);
  });

  void stubPrompt(BiometricAuthResult result) {
    when(() => service.authenticate(reason: any(named: 'reason')))
        .thenAnswer((_) async => result);
  }

  group('BiometricRepositoryImpl.isAvailable', () {
    test(
      'should be false on unsupported platforms without asking the device',
      () async {
        when(() => service.isPlatformSupported).thenReturn(false);

        expect(await repository.isAvailable(), isFalse);
        verifyNever(() => service.isDeviceSupported());
      },
    );

    test('should follow device support (biometrics or PIN)', () async {
      when(() => service.isDeviceSupported()).thenAnswer((_) async => true);

      expect(await repository.isAvailable(), isTrue);
    });
  });

  group('BiometricRepositoryImpl.setUnlockEnabled', () {
    test('should persist true only after a confirmed prompt', () async {
      stubPrompt(BiometricAuthResult.success);

      final result = await repository.setUnlockEnabled(
        enabled: true,
        reason: 'Confirm',
      );

      expect(result, const Right<Failure, Unit>(unit));
      verify(() => service.authenticate(reason: 'Confirm')).called(1);
      verify(() => preferences.put(PreferenceKeys.biometricUnlockEnabled, true))
          .called(1);
    });

    test(
      'should fail with BIOMETRIC_FAILED and keep the toggle off on cancel',
      () async {
        stubPrompt(BiometricAuthResult.cancelled);

        final result = await repository.setUnlockEnabled(
          enabled: true,
          reason: 'Confirm',
        );

        expect(
          result.getLeft().toNullable()?.code,
          AuthFailureCodes.biometricFailed,
        );
        verifyNever(() => preferences.put<bool>(any(), any()));
      },
    );

    test('should disable without prompting', () async {
      await repository.setUnlockEnabled(enabled: false, reason: 'Confirm');

      verifyNever(() => service.authenticate(reason: any(named: 'reason')));
      verify(
        () => preferences.put(PreferenceKeys.biometricUnlockEnabled, false),
      ).called(1);
    });
  });

  group('BiometricRepositoryImpl.authenticate', () {
    test('should return true on success', () async {
      stubPrompt(BiometricAuthResult.success);

      expect(
        await repository.authenticate(reason: 'Unlock'),
        const Right<Failure, bool>(true),
      );
    });

    test('should return false on cancel or lockout', () async {
      stubPrompt(BiometricAuthResult.cancelled);
      expect(
        await repository.authenticate(reason: 'Unlock'),
        const Right<Failure, bool>(false),
      );

      stubPrompt(BiometricAuthResult.lockedOut);
      expect(
        await repository.authenticate(reason: 'Unlock'),
        const Right<Failure, bool>(false),
      );
    });

    test(
      'should fail with BIOMETRIC_UNAVAILABLE when nothing is enrolled',
      () async {
        stubPrompt(BiometricAuthResult.unavailable);

        final result = await repository.authenticate(reason: 'Unlock');

        expect(
          result.getLeft().toNullable()?.code,
          AuthFailureCodes.biometricUnavailable,
        );
      },
    );
  });

  test('reset should clear the toggle and the offer flag', () async {
    await repository.reset();

    verify(() => preferences.delete(PreferenceKeys.biometricUnlockEnabled))
        .called(1);
    verify(() => preferences.delete(PreferenceKeys.biometricOfferShown))
        .called(1);
  });

  test('should read the toggle and offer flag from preferences', () {
    when(() => preferences.get(PreferenceKeys.biometricUnlockEnabled))
        .thenReturn(true);
    when(() => preferences.get(PreferenceKeys.biometricOfferShown))
        .thenReturn(false);

    expect(repository.isUnlockEnabled, isTrue);
    expect(repository.wasOfferShown, isFalse);
  });
}
