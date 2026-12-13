import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/core/widgets/pixel_panel.dart';
import 'package:street_bridge/core/widgets/player_status_dot.dart';
import 'package:street_bridge/features/game/domain/entities/match_pause_state.dart';

/// Blocking modal overlay displayed while a match is paused waiting for a
/// disconnected participant to reconnect within the 2-minute server window.
class PausedMatchOverlay extends StatelessWidget {
  const PausedMatchOverlay({
    required this.pauseState,
    required this.remainingSeconds,
    required this.isSubmitting,
    required this.onEndGameNow,
    super.key,
  });

  final MatchPauseState? pauseState;
  final int remainingSeconds;
  final bool isSubmitting;
  final VoidCallback onEndGameNow;

  String get _formattedCountdown {
    final clamped = remainingSeconds < 0 ? 0 : remainingSeconds;
    final mins = (clamped ~/ 60).toString().padLeft(2, '0');
    final secs = (clamped % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  String get _disconnectedNames {
    final names = pauseState?.disconnectedDisplayNames ?? const <String>[];
    return names.isEmpty ? 'player' : names.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    return PixelModalBackdrop(
      maxWidth: 440,
      borderColor: AppColors.statusWarning,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _PauseTagPill(),
          const SizedBox(height: AppSpacing.sm),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'pause.title'.tr().toUpperCase(),
              style: AppTypography.gameDisplay(),
              textAlign: TextAlign.center,
              maxLines: 1,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _WaitingPlayerBox(
            label: 'pause.waiting_for_player'.tr(
              namedArgs: {'player': _disconnectedNames},
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _CountdownBox(formatted: _formattedCountdown),
          const SizedBox(height: AppSpacing.lg),
          PixelButton(
            semanticsId: 'pause_end_game_button',
            label: 'pause.end_game_now'.tr(),
            variant: PixelButtonVariant.danger,
            height: 48,
            fontSize: 17,
            expand: true,
            isLoading: isSubmitting,
            onPressed: isSubmitting ? null : onEndGameNow,
          ),
        ],
      ),
    );
  }
}

class _PauseTagPill extends StatelessWidget {
  const _PauseTagPill();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFF2B2112),
        border: Border.all(color: AppColors.statusWarning, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: 4,
        ),
        child: Text(
          'pause.player_disconnected'.tr().toUpperCase(),
          style: AppTypography.mono(
            fontSize: 11,
            color: AppColors.statusWarning,
          ),
        ),
      ),
    );
  }
}

class _WaitingPlayerBox extends StatelessWidget {
  const _WaitingPlayerBox({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceModalRow,
        border: Border.all(color: AppColors.statusWarning, width: 1.4),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const PlayerStatusDot(kind: StatusDotKind.warning, size: 9),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                label,
                style: AppTypography.gameHud(
                  fontSize: 14,
                  color: AppColors.textLight,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CountdownBox extends StatelessWidget {
  const _CountdownBox({required this.formatted});

  final String formatted;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.bgRoomDeep,
        border: Border.all(color: AppColors.borderHud, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.sm,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              identifier: 'pause_countdown_text',
              label: formatted,
              excludeSemantics: true,
              child: Text(
                formatted,
                key: const ValueKey<String>('pause_countdown_text'),
                style: AppTypography.mono(
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  color: AppColors.statusWarning,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'pause.auto_abort_hint'.tr(),
              style: AppTypography.body(fontSize: 11.5),
            ),
          ],
        ),
      ),
    );
  }
}
