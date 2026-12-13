import 'dart:async';

import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/game/domain/usecases/compute_draft_turn_use_case.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_reducer.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_state.dart';

/// Manages per-player 15-second disconnect grace timers and the 1-second pause tick.
final class GameTimerCoordinator {
  GameTimerCoordinator({
    required this.graceDuration,
    required this.pauseTickInterval,
  });

  final Duration graceDuration;
  final Duration pauseTickInterval;

  final Map<String, Timer> _graceTimers = <String, Timer>{};
  Timer? _pauseTimer;
  Timer? _roundContinueTimer;
  bool autoAbortTriggered = false;

  void startGraceTimer(String userId, void Function() onExpired) {
    _graceTimers[userId]?.cancel();
    _graceTimers[userId] = Timer(graceDuration, () {
      _graceTimers.remove(userId);
      onExpired();
    });
  }

  void cancelGraceTimer(String userId) {
    _graceTimers.remove(userId)?.cancel();
  }

  void syncPauseTimer({
    required bool isPaused,
    required void Function() onTick,
  }) {
    if (isPaused) {
      autoAbortTriggered = false;
      _pauseTimer ??= Timer.periodic(pauseTickInterval, (_) => onTick());
    } else {
      _pauseTimer?.cancel();
      _pauseTimer = null;
      autoAbortTriggered = false;
    }
  }

  /// Runs the 1-second round results countdown while the gate is open.
  void syncRoundContinueTimer({
    required bool isAwaiting,
    required void Function() onTick,
  }) {
    if (isAwaiting) {
      _roundContinueTimer ??= Timer.periodic(
        pauseTickInterval,
        (_) => onTick(),
      );
    } else {
      _roundContinueTimer?.cancel();
      _roundContinueTimer = null;
    }
  }

  void cancelAll() {
    for (final timer in _graceTimers.values) {
      timer.cancel();
    }
    _graceTimers.clear();
    _pauseTimer?.cancel();
    _pauseTimer = null;
    _roundContinueTimer?.cancel();
    _roundContinueTimer = null;
    autoAbortTriggered = false;
  }
}

/// Computes the next draft state on tapping [card], or returns `null` if invalid.
GameState? reduceCardTap({
  required GameState state,
  required PlayingCard card,
  required ComputeDraftTurnUseCase computeDraft,
}) {
  final view = state.playerView;
  if (view == null ||
      !state.isMyTurn ||
      state.isSubmittingMove ||
      state.pendingSuitPicker) {
    return null;
  }

  final selected = state.draftTurn.selectedCards;
  final idx = selected.indexOf(card);
  late final List<PlayingCard> nextSelected;

  if (idx >= 0) {
    // Tapping last selected card deselects LIFO; earlier selected truncates after it.
    nextSelected = idx == selected.length - 1
        ? selected.sublist(0, selected.length - 1)
        : selected.sublist(0, idx + 1);
  } else if (state.draftTurn.selectableNextCards.contains(card)) {
    nextSelected = <PlayingCard>[...selected, card];
  } else {
    return null;
  }

  return state.copyWith(
    draftTurn: computeDraftTurn(computeDraft, view, nextSelected),
    failure: null,
  );
}
