import 'package:freezed_annotation/freezed_annotation.dart';

part 'match_pause_state.freezed.dart';

/// Server-authoritative disconnect pause state (`public.matches` pause columns).
@freezed
abstract class MatchPauseState with _$MatchPauseState {
  const factory MatchPauseState({
    required List<String> disconnectedUserIds,
    required List<String> disconnectedDisplayNames,
    required DateTime pausedAt,
    required DateTime pauseExpiresAt,
    @Default(15) int graceWindowSeconds,
    @Default(120) int timeoutSeconds,
  }) = _MatchPauseState;
}
