// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'nickname_availability_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

NicknameAvailabilityDto _$NicknameAvailabilityDtoFromJson(
  Map<String, dynamic> json,
) => NicknameAvailabilityDto(
  displayName: json['display_name'] as String,
  available: json['available'] as bool,
  reason: json['reason'] as String?,
);

Map<String, dynamic> _$NicknameAvailabilityDtoToJson(
  NicknameAvailabilityDto instance,
) => <String, dynamic>{
  'display_name': instance.displayName,
  'available': instance.available,
  'reason': instance.reason,
};
