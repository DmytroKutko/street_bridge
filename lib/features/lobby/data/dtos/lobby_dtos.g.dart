// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lobby_dtos.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SeatedPlayerDto _$SeatedPlayerDtoFromJson(Map<String, dynamic> json) =>
    SeatedPlayerDto(
      seatIndex: (json['seat_index'] as num).toInt(),
      userId: json['user_id'] as String,
      displayName: json['display_name'] as String,
      isHost: json['is_host'] as bool,
      tableLosses: (json['table_losses'] as num).toInt(),
      isConnected: json['is_connected'] as bool,
      joinedAt: json['joined_at'] as String,
      isBot: json['is_bot'] as bool? ?? false,
    );

Map<String, dynamic> _$SeatedPlayerDtoToJson(SeatedPlayerDto instance) =>
    <String, dynamic>{
      'seat_index': instance.seatIndex,
      'user_id': instance.userId,
      'display_name': instance.displayName,
      'is_host': instance.isHost,
      'table_losses': instance.tableLosses,
      'is_connected': instance.isConnected,
      'joined_at': instance.joinedAt,
      'is_bot': instance.isBot,
    };

TableInviteDto _$TableInviteDtoFromJson(Map<String, dynamic> json) =>
    TableInviteDto(
      inviteId: json['invite_id'] as String,
      tableId: json['table_id'] as String,
      inviterUserId: json['inviter_user_id'] as String,
      inviterDisplayName: json['inviter_display_name'] as String,
      inviteeUserId: json['invitee_user_id'] as String,
      inviteeDisplayName: json['invitee_display_name'] as String,
      status: json['status'] as String,
      createdAt: json['created_at'] as String,
      expiresAt: json['expires_at'] as String,
    );

Map<String, dynamic> _$TableInviteDtoToJson(TableInviteDto instance) =>
    <String, dynamic>{
      'invite_id': instance.inviteId,
      'table_id': instance.tableId,
      'inviter_user_id': instance.inviterUserId,
      'inviter_display_name': instance.inviterDisplayName,
      'invitee_user_id': instance.inviteeUserId,
      'invitee_display_name': instance.inviteeDisplayName,
      'status': instance.status,
      'created_at': instance.createdAt,
      'expires_at': instance.expiresAt,
    };

TableLobbyDto _$TableLobbyDtoFromJson(Map<String, dynamic> json) =>
    TableLobbyDto(
      tableId: json['table_id'] as String,
      hostUserId: json['host_user_id'] as String,
      status: json['status'] as String,
      maxPlayers: (json['max_players'] as num).toInt(),
      players: (json['players'] as List<dynamic>)
          .map((e) => SeatedPlayerDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      pendingInvites: (json['pending_invites'] as List<dynamic>)
          .map((e) => TableInviteDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      updatedAt: json['updated_at'] as String,
      activeMatchId: json['active_match_id'] as String?,
    );

Map<String, dynamic> _$TableLobbyDtoToJson(
  TableLobbyDto instance,
) => <String, dynamic>{
  'table_id': instance.tableId,
  'host_user_id': instance.hostUserId,
  'status': instance.status,
  'max_players': instance.maxPlayers,
  'players': instance.players.map((e) => e.toJson()).toList(),
  'pending_invites': instance.pendingInvites.map((e) => e.toJson()).toList(),
  'active_match_id': instance.activeMatchId,
  'updated_at': instance.updatedAt,
};
