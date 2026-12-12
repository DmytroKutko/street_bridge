import 'package:json_annotation/json_annotation.dart';
import 'package:street_bridge/features/auth/domain/entities/guest_profile.dart';

part 'guest_profile_dto.g.dart';

/// Wire DTO for `POST /functions/v1/profiles/ensure` response payloads.
@JsonSerializable(fieldRename: FieldRename.snake)
final class GuestProfileDto {
  const GuestProfileDto({
    required this.userId,
    required this.guestCode,
    required this.displayName,
    required this.createdAt,
  });

  factory GuestProfileDto.fromJson(Map<String, dynamic> json) =>
      _$GuestProfileDtoFromJson(json);

  factory GuestProfileDto.fromEntity(GuestProfile entity) => GuestProfileDto(
    userId: entity.userId,
    guestCode: entity.guestCode,
    displayName: entity.displayName,
    createdAt: entity.createdAt.toUtc(),
  );

  final String userId;
  final String guestCode;
  final String displayName;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => _$GuestProfileDtoToJson(this);

  GuestProfile toEntity() => GuestProfile(
    userId: userId,
    guestCode: guestCode,
    displayName: displayName,
    createdAt: createdAt.toUtc(),
  );
}
