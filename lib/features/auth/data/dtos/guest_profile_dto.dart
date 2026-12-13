import 'package:json_annotation/json_annotation.dart';
import 'package:street_bridge/features/auth/domain/entities/account_type.dart';
import 'package:street_bridge/features/auth/domain/entities/guest_profile.dart';

part 'guest_profile_dto.g.dart';

/// Wire DTO for `POST /functions/v1/profiles/{ensure,register}` payloads.
///
/// `account_type` is optional so local caches written before registered
/// accounts existed still decode (as guests).
@JsonSerializable(fieldRename: FieldRename.snake)
final class GuestProfileDto {
  const GuestProfileDto({
    required this.userId,
    required this.guestCode,
    required this.displayName,
    required this.createdAt,
    this.accountType = AccountType.guest,
  });

  factory GuestProfileDto.fromJson(Map<String, dynamic> json) =>
      _$GuestProfileDtoFromJson(json);

  factory GuestProfileDto.fromEntity(GuestProfile entity) => GuestProfileDto(
    userId: entity.userId,
    guestCode: entity.guestCode,
    displayName: entity.displayName,
    createdAt: entity.createdAt.toUtc(),
    accountType: entity.accountType,
  );

  final String userId;
  final String guestCode;
  final String displayName;
  final DateTime createdAt;

  @JsonKey(fromJson: AccountType.fromWire, toJson: _accountTypeToWire)
  final AccountType accountType;

  Map<String, dynamic> toJson() => _$GuestProfileDtoToJson(this);

  GuestProfile toEntity() => GuestProfile(
    userId: userId,
    guestCode: guestCode,
    displayName: displayName,
    createdAt: createdAt.toUtc(),
    accountType: accountType,
  );

  static String _accountTypeToWire(AccountType type) => type.name;
}
