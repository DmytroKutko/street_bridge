import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/core/widgets/pixel_panel.dart';
import 'package:street_bridge/features/game/domain/entities/multiplayer_player_view.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/game/presentation/flame/table_layout_metrics.dart';
import 'package:street_bridge/features/game/presentation/widgets/leave_match_confirm_modal.dart';
import 'package:street_bridge/features/game/presentation/widgets/player_score_pill.dart';
import 'package:street_bridge/gen/assets.gen.dart';

/// Top-right compact SFX toggle and Leave Table control cluster.
class HudTopControlsRow extends StatelessWidget {
  const HudTopControlsRow({
    required this.sfxEnabled,
    required this.isHost,
    required this.onToggleSfx,
    required this.onLeaveConfirmed,
    super.key,
  });

  final bool sfxEnabled;
  final bool isHost;
  final VoidCallback onToggleSfx;
  final VoidCallback onLeaveConfirmed;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PixelButton(
          semanticsId: 'game_sfx_toggle_button',
          label: sfxEnabled ? 'SFX' : 'OFF',
          height: 40,
          fontSize: 13,
          compact: true,
          variant: sfxEnabled
              ? PixelButtonVariant.secondary
              : PixelButtonVariant.warning,
          onPressed: onToggleSfx,
        ),
        const SizedBox(width: AppSpacing.xs),
        PixelButton(
          semanticsId: 'game_leave_button',
          label: '',
          height: 40,
          fontSize: 13,
          compact: true,
          leading: Assets.icons.iconExit.svg(
            width: 18,
            height: 18,
            colorFilter: const ColorFilter.mode(
              AppColors.accentTextCyan,
              BlendMode.srcIn,
            ),
          ),
          onPressed: () => _openLeaveDialog(context),
        ),
      ],
    );
  }

  Future<void> _openLeaveDialog(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: Colors.transparent,
      builder: (_) => LeaveMatchConfirmModal(isHost: isHost),
    );
    if (confirmed == true) {
      onLeaveConfirmed();
    }
  }
}

/// Positions an opponent [PlayerScorePill] cleanly over their clockwise seat.
class PositionedOpponentPill extends StatelessWidget {
  const PositionedOpponentPill({
    required this.slot,
    required this.seat,
    required this.mpView,
    required this.presentUserIds,
    required this.isPhone,
    required this.viewportHeight,
    super.key,
  });

  final OpponentSlot slot;
  final SanitizedSeatSummary seat;
  final MultiplayerPlayerView mpView;
  final Set<String> presentUserIds;
  final bool isPhone;
  final double viewportHeight;

  @override
  Widget build(BuildContext context) {
    final view = mpView.view;
    final pill = IgnorePointer(
      child: PlayerScorePill(
        displayName: seat.displayName,
        cardCount: seat.cardCount,
        matchScore: view.matchScores[seat.seatIndex] ?? 0,
        tableLosses: view.tableLosses[seat.seatIndex] ?? 0,
        isActiveTurn: view.activeSeatIndex == seat.seatIndex,
        isConnected:
            presentUserIds.isEmpty || presentUserIds.contains(seat.userId),
        compact: isPhone,
      ),
    );

    return switch (slot) {
      OpponentSlot.top => Positioned(
        top: isPhone ? viewportHeight * 0.14 : 74,
        left: 0,
        right: 0,
        child: Center(child: pill),
      ),
      OpponentSlot.left => Positioned(
        top: isPhone ? viewportHeight * 0.24 : viewportHeight * 0.28,
        left: AppSpacing.sm,
        child: pill,
      ),
      OpponentSlot.right => Positioned(
        top: isPhone ? viewportHeight * 0.24 : viewportHeight * 0.28,
        right: AppSpacing.sm,
        child: pill,
      ),
    };
  }
}

/// Amber reminder chip shown when the active player must cover an uncovered 6.
class UncoveredSixHint extends StatelessWidget {
  const UncoveredSixHint({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return PixelPanel(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 6,
      ),
      borderColor: AppColors.statusWarning,
      strokeWidth: AppSpacing.pixelStrokeSm,
      notchSize: AppSpacing.pixelNotchSm,
      child: Text(
        label,
        style: AppTypography.gameStatus(
          fontSize: 12.5,
          color: AppColors.statusWarning,
        ),
      ),
    );
  }
}
