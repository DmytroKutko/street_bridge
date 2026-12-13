import 'package:fpdart/fpdart.dart';
import 'package:street_bridge/core/error/failures.dart';

/// Device biometric unlock (Face ID / Touch ID / fingerprint, device PIN
/// fallback) guarding the persisted registered session on cold start.
///
/// Always unavailable on Web and Linux.
abstract interface class BiometricRepository {
  /// Whether this device can authenticate with biometrics or a device PIN.
  Future<bool> isAvailable();

  bool get isUnlockEnabled;

  /// Emits the current toggle value, then every change.
  Stream<bool> watchUnlockEnabled();

  /// Enabling first requires one successful authentication showing the
  /// localized [reason] (`BIOMETRIC_FAILED` otherwise); disabling never
  /// prompts.
  Future<Either<Failure, Unit>> setUnlockEnabled({
    required bool enabled,
    required String reason,
  });

  /// Prompts the system biometric sheet; `Right(false)` when the user cancels
  /// or fails.
  Future<Either<Failure, bool>> authenticate({required String reason});

  /// Whether the post-sign-in opt-in prompt was already shown on this device.
  bool get wasOfferShown;

  Future<Either<Failure, Unit>> markOfferShown();

  /// Resets the toggle and the offer flag (on sign-out).
  Future<Either<Failure, Unit>> reset();
}
