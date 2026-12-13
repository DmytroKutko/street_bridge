// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'guest_profile_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

GuestProfileDto _$GuestProfileDtoFromJson(Map<String, dynamic> json) =>
    GuestProfileDto(
      userId: json['user_id'] as String,
      guestCode: json['guest_code'] as String,
      displayName: json['display_name'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      accountType: json['account_type'] == null
          ? AccountType.guest
          : AccountType.fromWire(json['account_type'] as String?),
    );

Map<String, dynamic> _$GuestProfileDtoToJson(GuestProfileDto instance) =>
    <String, dynamic>{
      'user_id': instance.userId,
      'guest_code': instance.guestCode,
      'display_name': instance.displayName,
      'created_at': instance.createdAt.toIso8601String(),
      'account_type': GuestProfileDto._accountTypeToWire(instance.accountType),
    };
