import 'package:fpdart/fpdart.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/features/auth/domain/entities/guest_profile.dart';

/// Manages the persistent anonymous Firebase guest identity and its session
/// lifecycle.
abstract interface class AuthRepository {
  /// Returns the authoritative [GuestProfile] confirmed this launch, if any.
  GuestProfile? get currentProfile;

  /// Returns the device-cached profile from a previous launch for an instant
  /// nickname, or `null` when absent or owned by a different Firebase UID.
  GuestProfile? getCachedProfile();

  /// Restores (or, if missing/invalid, creates) the persistent anonymous user,
  /// ensures its `Guest_XXXX` profile, refreshes the local cache, connects
  /// global Realtime channels, and preloads SFX.
  Future<Either<Failure, GuestProfile>> ensureGuestSession();

  /// Untracks global Realtime presence while keeping the anonymous identity,
  /// so the same guest returns on the next launch.
  Future<Either<Failure, Unit>> disconnectGuestSession();
}
