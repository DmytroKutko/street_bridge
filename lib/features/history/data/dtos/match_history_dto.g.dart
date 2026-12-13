// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'match_history_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MatchHistoryPlayerSummaryDto _$MatchHistoryPlayerSummaryDtoFromJson(
  Map<String, dynamic> json,
) => MatchHistoryPlayerSummaryDto(
  seatIndex: (json['seat_index'] as num).toInt(),
  userId: json['user_id'] as String,
  displayName: json['display_name'] as String,
  finalMatchScore: (json['final_match_score'] as num).toInt(),
  tableLossesAfter: (json['table_losses_after'] as num).toInt(),
  isWinner: json['is_winner'] as bool,
  isLoser: json['is_loser'] as bool,
  isBot: json['is_bot'] as bool? ?? false,
);

Map<String, dynamic> _$MatchHistoryPlayerSummaryDtoToJson(
  MatchHistoryPlayerSummaryDto instance,
) => <String, dynamic>{
  'seat_index': instance.seatIndex,
  'user_id': instance.userId,
  'display_name': instance.displayName,
  'final_match_score': instance.finalMatchScore,
  'table_losses_after': instance.tableLossesAfter,
  'is_winner': instance.isWinner,
  'is_loser': instance.isLoser,
  'is_bot': instance.isBot,
};

MatchHistorySummaryDto _$MatchHistorySummaryDtoFromJson(
  Map<String, dynamic> json,
) => MatchHistorySummaryDto(
  matchNumber: (json['match_number'] as num).toInt(),
  endReason: json['end_reason'] as String,
  players: (json['players'] as List<dynamic>)
      .map(
        (e) => MatchHistoryPlayerSummaryDto.fromJson(e as Map<String, dynamic>),
      )
      .toList(),
  withBots: json['with_bots'] as bool? ?? false,
);

Map<String, dynamic> _$MatchHistorySummaryDtoToJson(
  MatchHistorySummaryDto instance,
) => <String, dynamic>{
  'match_number': instance.matchNumber,
  'end_reason': instance.endReason,
  'players': instance.players.map((e) => e.toJson()).toList(),
  'with_bots': instance.withBots,
};

MatchHistoryDto _$MatchHistoryDtoFromJson(Map<String, dynamic> json) =>
    MatchHistoryDto(
      id: json['id'] as String,
      tableId: json['table_id'] as String,
      summary: MatchHistorySummaryDto.fromJson(
        _readSummaryJson(json, 'summary') as Map<String, dynamic>,
      ),
      finishedAt: DateTime.parse(json['finished_at'] as String),
      matchId: json['match_id'] as String?,
    );

Map<String, dynamic> _$MatchHistoryDtoToJson(MatchHistoryDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'table_id': instance.tableId,
      'match_id': instance.matchId,
      'summary': instance.summary.toJson(),
      'finished_at': instance.finishedAt.toIso8601String(),
    };
