// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'session_context_dtos.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SessionProfileDto _$SessionProfileDtoFromJson(Map<String, dynamic> json) =>
    SessionProfileDto(
      userId: json['user_id'] as String,
      guestCode: json['guest_code'] as String,
      displayName: json['display_name'] as String,
      createdAt: json['created_at'] as String,
    );

Map<String, dynamic> _$SessionProfileDtoToJson(SessionProfileDto instance) =>
    <String, dynamic>{
      'user_id': instance.userId,
      'guest_code': instance.guestCode,
      'display_name': instance.displayName,
      'created_at': instance.createdAt,
    };

ActiveMatchPauseInfoDto _$ActiveMatchPauseInfoDtoFromJson(
  Map<String, dynamic> json,
) => ActiveMatchPauseInfoDto(
  disconnectedUserIds: (json['disconnected_user_ids'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
  disconnectedDisplayNames:
      (json['disconnected_display_names'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
  pausedAt: json['paused_at'] as String,
  pauseExpiresAt: json['pause_expires_at'] as String,
  graceWindowSeconds: (json['grace_window_seconds'] as num).toInt(),
  timeoutSeconds: (json['timeout_seconds'] as num).toInt(),
);

Map<String, dynamic> _$ActiveMatchPauseInfoDtoToJson(
  ActiveMatchPauseInfoDto instance,
) => <String, dynamic>{
  'disconnected_user_ids': instance.disconnectedUserIds,
  'disconnected_display_names': instance.disconnectedDisplayNames,
  'paused_at': instance.pausedAt,
  'pause_expires_at': instance.pauseExpiresAt,
  'grace_window_seconds': instance.graceWindowSeconds,
  'timeout_seconds': instance.timeoutSeconds,
};

ActiveMatchSummaryDto _$ActiveMatchSummaryDtoFromJson(
  Map<String, dynamic> json,
) => ActiveMatchSummaryDto(
  matchId: json['match_id'] as String,
  tableId: json['table_id'] as String,
  matchNumber: (json['match_number'] as num).toInt(),
  status: json['status'] as String,
  stateVersion: (json['state_version'] as num).toInt(),
  canReconnect: json['can_reconnect'] as bool,
  pauseState: json['pause_state'] == null
      ? null
      : ActiveMatchPauseInfoDto.fromJson(
          json['pause_state'] as Map<String, dynamic>,
        ),
);

Map<String, dynamic> _$ActiveMatchSummaryDtoToJson(
  ActiveMatchSummaryDto instance,
) => <String, dynamic>{
  'match_id': instance.matchId,
  'table_id': instance.tableId,
  'match_number': instance.matchNumber,
  'status': instance.status,
  'state_version': instance.stateVersion,
  'pause_state': instance.pauseState?.toJson(),
  'can_reconnect': instance.canReconnect,
};

CurrentSessionContextDto _$CurrentSessionContextDtoFromJson(
  Map<String, dynamic> json,
) => CurrentSessionContextDto(
  profile: SessionProfileDto.fromJson(json['profile'] as Map<String, dynamic>),
  pendingInvites: (json['pending_invites'] as List<dynamic>)
      .map((e) => TableInviteDto.fromJson(e as Map<String, dynamic>))
      .toList(),
  activeTable: json['active_table'] == null
      ? null
      : TableLobbyDto.fromJson(json['active_table'] as Map<String, dynamic>),
  activeMatch: json['active_match'] == null
      ? null
      : ActiveMatchSummaryDto.fromJson(
          json['active_match'] as Map<String, dynamic>,
        ),
);

Map<String, dynamic> _$CurrentSessionContextDtoToJson(
  CurrentSessionContextDto instance,
) => <String, dynamic>{
  'profile': instance.profile.toJson(),
  'active_table': instance.activeTable?.toJson(),
  'active_match': instance.activeMatch?.toJson(),
  'pending_invites': instance.pendingInvites.map((e) => e.toJson()).toList(),
};
