// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lobby_action_dtos.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PlayerSearchItemDto _$PlayerSearchItemDtoFromJson(Map<String, dynamic> json) =>
    PlayerSearchItemDto(
      userId: json['user_id'] as String,
      guestCode: json['guest_code'] as String,
      displayName: json['display_name'] as String,
      inTable: json['in_table'] as bool,
    );

Map<String, dynamic> _$PlayerSearchItemDtoToJson(
  PlayerSearchItemDto instance,
) => <String, dynamic>{
  'user_id': instance.userId,
  'guest_code': instance.guestCode,
  'display_name': instance.displayName,
  'in_table': instance.inTable,
};

RespondInviteResponseDto _$RespondInviteResponseDtoFromJson(
  Map<String, dynamic> json,
) => RespondInviteResponseDto(
  status: json['status'] as String,
  lobby: json['lobby'] == null
      ? null
      : TableLobbyDto.fromJson(json['lobby'] as Map<String, dynamic>),
);

Map<String, dynamic> _$RespondInviteResponseDtoToJson(
  RespondInviteResponseDto instance,
) => <String, dynamic>{
  'status': instance.status,
  'lobby': instance.lobby?.toJson(),
};

StartMatchPlayerViewRefDto _$StartMatchPlayerViewRefDtoFromJson(
  Map<String, dynamic> json,
) => StartMatchPlayerViewRefDto(
  matchId: json['match_id'] as String,
  handChannelTopic: json['hand_channel_topic'] as String?,
);

Map<String, dynamic> _$StartMatchPlayerViewRefDtoToJson(
  StartMatchPlayerViewRefDto instance,
) => <String, dynamic>{
  'match_id': instance.matchId,
  'hand_channel_topic': instance.handChannelTopic,
};

StartMatchResponseDto _$StartMatchResponseDtoFromJson(
  Map<String, dynamic> json,
) => StartMatchResponseDto(
  lobby: TableLobbyDto.fromJson(json['lobby'] as Map<String, dynamic>),
  playerView: StartMatchPlayerViewRefDto.fromJson(
    json['player_view'] as Map<String, dynamic>,
  ),
);

Map<String, dynamic> _$StartMatchResponseDtoToJson(
  StartMatchResponseDto instance,
) => <String, dynamic>{
  'lobby': instance.lobby.toJson(),
  'player_view': instance.playerView.toJson(),
};
