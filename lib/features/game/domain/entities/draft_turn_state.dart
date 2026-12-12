import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';

part 'draft_turn_state.freezed.dart';

/// Local atomic turn draft state computed instantaneously via `domain/rules/`.
@freezed
abstract class DraftTurnState with _$DraftTurnState {
  const factory DraftTurnState({
    @Default(<PlayingCard>[]) List<PlayingCard> selectedCards,
    @Default(<PlayingCard>{}) Set<PlayingCard> selectableNextCards,
    @Default(false) bool canCommit,
    @Default(false) bool requiresSuitSelection,
  }) = _DraftTurnState;

  const DraftTurnState._();

  /// Returns the 1-based sequence order badge for [card], or `null` if unselected.
  int? orderOf(PlayingCard card) {
    final index = selectedCards.indexOf(card);
    return index >= 0 ? index + 1 : null;
  }

  /// True when [card] is currently in the local ordered draft sequence.
  bool isSelected(PlayingCard card) => selectedCards.contains(card);

  /// True when [card] can legally be appended next to the draft.
  bool isSelectableNext(PlayingCard card) => selectableNextCards.contains(card);
}
