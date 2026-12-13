import 'package:json_annotation/json_annotation.dart';
import 'package:street_bridge/features/auth/domain/entities/nickname_availability.dart';

part 'nickname_availability_dto.g.dart';

/// Wire DTO for `GET /functions/v1/profiles/nickname-available`.
@JsonSerializable(fieldRename: FieldRename.snake)
final class NicknameAvailabilityDto {
  const NicknameAvailabilityDto({
    required this.displayName,
    required this.available,
    this.reason,
  });

  factory NicknameAvailabilityDto.fromJson(Map<String, dynamic> json) =>
      _$NicknameAvailabilityDtoFromJson(json);

  final String displayName;
  final bool available;

  /// `invalid` | `taken` | `null` (when [available]).
  final String? reason;

  Map<String, dynamic> toJson() => _$NicknameAvailabilityDtoToJson(this);

  NicknameAvailability toEntity() {
    if (available) {
      return NicknameAvailability.available;
    }
    return reason == 'taken'
        ? NicknameAvailability.taken
        : NicknameAvailability.invalid;
  }
}
