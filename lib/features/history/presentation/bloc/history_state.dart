import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/features/history/domain/entities/match_history_record.dart';

part 'history_state.freezed.dart';

/// Lifecycle states for the completed match history feed.
enum HistoryStatus { initial, loading, success, failure }

/// Single immutable state emitted by `HistoryBloc`.
@freezed
abstract class HistoryState with _$HistoryState {
  const factory HistoryState({
    @Default(HistoryStatus.initial) HistoryStatus status,
    @Default(<MatchHistoryRecord>[]) List<MatchHistoryRecord> records,
    Failure? failure,
  }) = _HistoryState;
}
