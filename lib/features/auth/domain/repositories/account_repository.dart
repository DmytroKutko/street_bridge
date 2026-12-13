import 'package:fpdart/fpdart.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/features/auth/domain/entities/account_auth_outcome.dart';
import 'package:street_bridge/features/auth/domain/entities/account_info.dart';
import 'package:street_bridge/features/auth/domain/entities/guest_profile.dart';
import 'package:street_bridge/features/auth/domain/entities/nickname_availability.dart';
import 'package:street_bridge/features/auth/domain/entities/social_provider.dart';

/// Upgrades the anonymous guest to a registered account (email + password,
/// Google, Apple), carries guest match history over, and signs out.
///
/// Passwords are never stored by the app: the Firebase SDK keeps the session
/// and the OS password manager offers to save credentials via autofill.
abstract interface class AccountRepository {
  /// Current Firebase identity snapshot, or `null` when signed out /
  /// unsupported platform.
  AccountInfo? get currentAccount;

  /// Waits for the SDK to restore the persisted user (async on Web) and
  /// returns its snapshot, or `null` when none is stored.
  Future<AccountInfo?> restoreAccount();

  /// Called while still a guest, before any account flow: remembers the
  /// guest's ID token in memory (proof of ownership for a later import) and
  /// returns how many completed matches the guest played.
  Future<Either<Failure, int>> prepareUpgrade();

  /// Creates an email + password account. With [keepGuestHistory] the guest
  /// is upgraded in place (`linkWithCredential`, same UID); otherwise a new
  /// UID is created and guest data stays orphaned. Registers [nickname] and
  /// sends the verification email.
  Future<Either<Failure, AccountAuthOutcome>> registerWithEmail({
    required String email,
    required String password,
    required String nickname,
    required bool keepGuestHistory,
  });

  /// Signs into an existing email + password account.
  Future<Either<Failure, AccountAuthOutcome>> signInWithEmail({
    required String email,
    required String password,
  });

  /// Google / Apple: with [keepGuestHistory] links the provider to the guest
  /// UID; if the provider account already exists, signs into it and imports
  /// the guest history (consent already given). Without it, plain sign-in.
  Future<Either<Failure, AccountAuthOutcome>> signInWithSocial({
    required SocialProvider provider,
    required bool keepGuestHistory,
  });

  /// Imports the remembered guest history into the signed-in account
  /// (`POST /profiles/merge-guest`). When the account still needs a nickname
  /// the import is deferred and runs inside [completeRegistration]. Returns
  /// the number of moved matches (`0` when deferred or nothing to move).
  Future<Either<Failure, int>> importGuestHistory();

  /// Forgets the remembered guest token so the import is never offered again.
  void discardGuestImport();

  /// Registers [nickname] for the signed-in account (`POST /profiles/register`)
  /// and runs a deferred guest import if one was accepted.
  Future<Either<Failure, GuestProfile>> completeRegistration(String nickname);

  Future<Either<Failure, NicknameAvailability>> checkNickname(String nickname);

  Future<Either<Failure, Unit>> sendPasswordReset(String email);

  Future<Either<Failure, Unit>> resendEmailVerification();

  /// Disconnects global Realtime, signs out of Firebase (and Google), and
  /// clears the cached profile; the next bootstrap creates a new guest.
  Future<Either<Failure, Unit>> signOut();
}
