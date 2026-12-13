import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_state.dart';

/// Short, non-interactive hint explaining why a tap or move was ignored
/// ("Sending your move…", "Wait for your turn", "Choose a suit first").
///
/// It floats over the table and never intercepts pointers, so it cannot hide
/// or swallow the action buttons the player reaches for next. After
/// [duration] it calls [onExpired] so the bloc clears the reason.
class InputRejectionHint extends StatefulWidget {
  const InputRejectionHint({
    required this.reason,
    required this.onExpired,
    this.duration = const Duration(milliseconds: 1500),
    super.key,
  });

  final GameInputRejection reason;
  final VoidCallback onExpired;
  final Duration duration;

  @override
  State<InputRejectionHint> createState() => _InputRejectionHintState();
}

class _InputRejectionHintState extends State<InputRejectionHint> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _restartTimer();
  }

  @override
  void didUpdateWidget(InputRejectionHint oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reason != widget.reason) _restartTimer();
  }

  void _restartTimer() {
    _timer?.cancel();
    _timer = Timer(widget.duration, widget.onExpired);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: const Alignment(0, 0.2),
      child: IgnorePointer(
        child: Semantics(
          identifier: 'game_input_hint',
          liveRegion: true,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.bgPanelDark.withValues(alpha: 0.94),
              border: Border.all(color: AppColors.accentNeonCyan, width: 2),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Text(
                inputRejectionKey(widget.reason).tr(),
                textAlign: TextAlign.center,
                style: AppTypography.gameStatus(color: AppColors.textLight),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
