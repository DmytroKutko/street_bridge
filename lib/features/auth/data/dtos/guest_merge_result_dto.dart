import 'package:json_annotation/json_annotation.dart';

part 'guest_merge_result_dto.g.dart';

/// Wire DTO for `POST /functions/v1/profiles/merge-guest`.
@JsonSerializable(fieldRename: FieldRename.snake)
final class GuestMergeResultDto {
  const GuestMergeResultDto({
    required this.merged,
    required this.alreadyMerged,
    required this.movedMatches,
  });

  factory GuestMergeResultDto.fromJson(Map<String, dynamic> json) =>
      _$GuestMergeResultDtoFromJson(json);

  final bool merged;
  final bool alreadyMerged;
  final int movedMatches;

  Map<String, dynamic> toJson() => _$GuestMergeResultDtoToJson(this);
}
