import 'package:freezed_annotation/freezed_annotation.dart';

part 'match_history_record.freezed.dart';

/// Per-player standings snapshot captured when a match completes (`±125`).
@freezed
abstract class MatchHistoryPlayerSummary with _$MatchHistoryPlayerSummary {
  const factory MatchHistoryPlayerSummary({
    required int seatIndex,
    required String userId,
    required String displayName,
    required int finalMatchScore,
    required int tableLossesAfter,
    required bool isWinner,
    required bool isLoser,
  }) = _MatchHistoryPlayerSummary;
}

/// Completed (`±125`) Street Bridge match record stored in `public.match_history`.
@freezed
abstract class MatchHistoryRecord with _$MatchHistoryRecord {
  const factory MatchHistoryRecord({
    required String id,
    required String tableId,
    required String matchId,
    required int matchNumber,
    required String endReason,
    required List<MatchHistoryPlayerSummary> players,
    required DateTime finishedAt,
  }) = _MatchHistoryRecord;

  const MatchHistoryRecord._();

  /// `true` when the match concluded via instant victory (`score < -125`).
  bool get isInstantNegativeWin => endReason == 'instant_negative_win';
}
