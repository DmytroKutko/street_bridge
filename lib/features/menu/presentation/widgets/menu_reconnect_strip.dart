import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/core/widgets/pixel_panel.dart';
import 'package:street_bridge/core/widgets/player_status_dot.dart';
import 'package:street_bridge/features/lobby/domain/entities/session_context.dart';

/// Contextual amber reconnect strip displayed ONLY when the player has an
/// active or paused match eligible for resumption.
class MenuReconnectStrip extends StatefulWidget {
  const MenuReconnectStrip({
    required this.activeMatch,
    required this.isBusy,
    required this.isPhone,
    required this.onReconnect,
    required this.onLeaveMatch,
    super.key,
  });

  final ActiveMatchSummary activeMatch;
  final bool isBusy;
  final bool isPhone;
  final VoidCallback onReconnect;
  final VoidCallback onLeaveMatch;

  @override
  State<MenuReconnectStrip> createState() => _MenuReconnectStripState();
}

class _MenuReconnectStripState extends State<MenuReconnectStrip> {
  Timer? _countdownTimer;
  Duration? _remaining;

  @override
  void initState() {
    super.initState();
    _syncRemaining();
    _startTimerIfNeeded();
  }

  @override
  void didUpdateWidget(covariant MenuReconnectStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeMatch.pauseState?.pauseExpiresAt !=
        widget.activeMatch.pauseState?.pauseExpiresAt) {
      _countdownTimer?.cancel();
      _syncRemaining();
      _startTimerIfNeeded();
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _startTimerIfNeeded() {
    if (widget.activeMatch.pauseState == null) {
      return;
    }
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        return;
      }
      setState(_syncRemaining);
    });
  }

  void _syncRemaining() {
    final expiresAt = widget.activeMatch.pauseState?.pauseExpiresAt;
    if (expiresAt == null) {
      _remaining = null;
      return;
    }
    final diff = expiresAt.difference(DateTime.now().toUtc());
    _remaining = diff.isNegative ? Duration.zero : diff;
  }

  String _formatCountdown(Duration duration) {
    final totalSeconds = duration.inSeconds.clamp(0, 3599);
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final countdown = _remaining;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: widget.isPhone ? 340 : 480),
      child: PixelPanel(
        padding: EdgeInsets.all(widget.isPhone ? AppSpacing.sm : AppSpacing.md),
        borderColor: AppColors.statusWarning,
        strokeWidth: AppSpacing.pixelStrokeSm,
        notchSize: AppSpacing.pixelNotchSm,
        glowColor: AppColors.statusWarning.withValues(alpha: 0.28),
        glowBlurSigma: 10,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const PlayerStatusDot(kind: StatusDotKind.warning, size: 9),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    'main_menu.paused_banner'.tr().toUpperCase(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.gameHud(
                      fontSize: widget.isPhone ? 13 : 15,
                      color: AppColors.textLight,
                    ),
                  ),
                ),
                if (countdown != null) ...[
                  const SizedBox(width: AppSpacing.xs),
                  _CountdownBadge(text: _formatCountdown(countdown)),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: PixelButton(
                    semanticsId: 'menu_reconnect_button',
                    label: 'main_menu.reconnect'.tr(),
                    variant: PixelButtonVariant.primary,
                    compact: true,
                    expand: true,
                    height: 44,
                    fontSize: widget.isPhone ? 14 : 16,
                    isLoading: widget.isBusy,
                    onPressed: widget.isBusy ? null : widget.onReconnect,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: PixelButton(
                    semanticsId: 'menu_leave_paused_button',
                    label: 'main_menu.leave_match'.tr(),
                    variant: PixelButtonVariant.danger,
                    compact: true,
                    expand: true,
                    height: 44,
                    fontSize: widget.isPhone ? 14 : 16,
                    onPressed: widget.isBusy ? null : widget.onLeaveMatch,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CountdownBadge extends StatelessWidget {
  const _CountdownBadge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.bgRoomDeep,
        border: Border.fromBorderSide(
          BorderSide(color: AppColors.statusWarning, width: 1.5),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xxs,
        ),
        child: Text(
          text,
          style: AppTypography.mono(
            fontSize: 12,
            color: AppColors.statusWarning,
          ),
        ),
      ),
    );
  }
}
