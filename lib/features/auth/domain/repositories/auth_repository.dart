import 'package:fpdart/fpdart.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/features/auth/domain/entities/guest_profile.dart';

/// Manages the cold-start anonymous Firebase guest identity and session lifecycle.
abstract interface class AuthRepository {
  /// Returns the currently authenticated [GuestProfile] held in memory, if any.
  GuestProfile? get currentProfile;

  /// Resets any prior persisted Firebase anonymous user, signs in fresh,
  /// provisions a unique `Guest_XXXX` profile, connects global Realtime
  /// channels, and preloads SFX.
  Future<Either<Failure, GuestProfile>> ensureFreshGuestSession();

  /// Untracks global Realtime presence and signs out the anonymous guest user.
  Future<Either<Failure, Unit>> signOutGuest();
}
