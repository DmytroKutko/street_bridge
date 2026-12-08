import 'package:freezed_annotation/freezed_annotation.dart';

part 'guest_profile.freezed.dart';

/// Pure-Dart anonymous guest identity provisioned by `POST /profiles/ensure`.
@freezed
abstract class GuestProfile with _$GuestProfile {
  const factory GuestProfile({
    required String userId,
    required String guestCode,
    required String displayName,
    required DateTime createdAt,
  }) = _GuestProfile;
}
