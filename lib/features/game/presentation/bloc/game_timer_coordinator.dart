import 'dart:async';

import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/game/domain/usecases/compute_draft_turn_use_case.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_reducer.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_state.dart';

/// Pacing of client-driven bot turns (`POST /game/:matchId/bot-move`): the
/// server plays one bot command per call, so these delays are the visible
/// pause between consecutive bot moves.
abstract final class BotTurnPacing {
  /// Delay before the host nudges a bot turn.
  static const Duration hostDelay = Duration(milliseconds: 1000);

  /// Delay before any other human nudges it (fallback if the host's is lost).
  static const Duration fallbackDelay = Duration(seconds: 3);

  /// Delay before re-nudging the same version after `advanced: false` or an
  /// error, so a stuck bot turn never spins faster than this.
  static const Duration retryDelay = Duration(seconds: 3);
}

/// Manages per-player 15-second disconnect grace timers, the 1-second pause
/// tick, and the bot-turn tick.
final class GameTimerCoordinator {
  GameTimerCoordinator({
    required this.graceDuration,
    required this.pauseTickInterval,
    this.botHostDelay = BotTurnPacing.hostDelay,
    this.botFallbackDelay = BotTurnPacing.fallbackDelay,
    this.botRetryDelay = BotTurnPacing.retryDelay,
  });

  final Duration graceDuration;
  final Duration pauseTickInterval;
  final Duration botHostDelay;
  final Duration botFallbackDelay;
  final Duration botRetryDelay;

  final Map<String, Timer> _graceTimers = <String, Timer>{};
  Timer? _pauseTimer;
  Timer? _roundContinueTimer;
  Timer? _botTurnTimer;
  int? _botTurnVersion;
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

  /// Arms the bot-turn tick for [version] (`null` cancels it). A version that
  /// was already armed is left alone: once its tick fired, only the tick
  /// handler re-arms it (see [scheduleBotTurn]) so retries stay throttled.
  void syncBotTurnTimer({
    required int? version,
    required Duration delay,
    required void Function(int version) onTick,
  }) {
    if (version == null) {
      cancelBotTurnTimer();
      return;
    }
    if (version == _botTurnVersion) return;
    scheduleBotTurn(version: version, delay: delay, onTick: onTick);
  }

  /// (Re)arms the bot-turn tick for [version] after [delay].
  void scheduleBotTurn({
    required int version,
    required Duration delay,
    required void Function(int version) onTick,
  }) {
    _botTurnTimer?.cancel();
    _botTurnVersion = version;
    _botTurnTimer = Timer(delay, () {
      _botTurnTimer = null;
      onTick(version);
    });
  }

  void cancelBotTurnTimer() {
    _botTurnTimer?.cancel();
    _botTurnTimer = null;
    _botTurnVersion = null;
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
    cancelBotTurnTimer();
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
