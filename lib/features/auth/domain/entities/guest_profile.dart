import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:street_bridge/features/auth/domain/entities/account_type.dart';

part 'guest_profile.freezed.dart';

/// Pure-Dart player profile provisioned by `POST /profiles/ensure` or
/// `POST /profiles/register`.
///
/// Historically guest-only; registered accounts reuse the same shape with a
/// chosen nickname in [displayName] and keep their 4-digit [guestCode] so they
/// stay findable through invite digit search.
@freezed
abstract class GuestProfile with _$GuestProfile {
  const factory GuestProfile({
    required String userId,
    required String guestCode,
    required String displayName,
    required DateTime createdAt,
    @Default(AccountType.guest) AccountType accountType,
  }) = _GuestProfile;

  const GuestProfile._();

  bool get isRegistered => accountType == AccountType.registered;
}
