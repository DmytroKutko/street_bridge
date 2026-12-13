// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'guest_merge_result_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

GuestMergeResultDto _$GuestMergeResultDtoFromJson(Map<String, dynamic> json) =>
    GuestMergeResultDto(
      merged: json['merged'] as bool,
      alreadyMerged: json['already_merged'] as bool,
      movedMatches: (json['moved_matches'] as num).toInt(),
    );

Map<String, dynamic> _$GuestMergeResultDtoToJson(
  GuestMergeResultDto instance,
) => <String, dynamic>{
  'merged': instance.merged,
  'already_merged': instance.alreadyMerged,
  'moved_matches': instance.movedMatches,
};
