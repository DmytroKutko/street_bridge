import 'package:freezed_annotation/freezed_annotation.dart';

part 'account_auth_outcome.freezed.dart';

/// Result of a successful registration or sign-in from the guest session.
@freezed
abstract class AccountAuthOutcome with _$AccountAuthOutcome {
  const factory AccountAuthOutcome({
    /// The account has no registered profile yet: a nickname must be chosen
    /// (`POST /profiles/register`) before entering the game.
    required bool needsNickname,

    /// The user signed into a different, existing UID while the previous
    /// guest had match history and no import decision was taken yet, so the
    /// one-time "add guest matches?" prompt must be shown.
    required bool canOfferGuestImport,

    /// Completed matches the previous guest played (`0` when unknown/none).
    @Default(0) int guestMatchCount,
  }) = _AccountAuthOutcome;
}
