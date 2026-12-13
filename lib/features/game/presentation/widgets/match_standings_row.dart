import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/bot_icon.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';

/// Single ranked player row inside `MatchFinishedOverlay`.
class MatchStandingsRow extends StatelessWidget {
  const MatchStandingsRow({
    required this.rank,
    required this.seat,
    required this.score,
    required this.losses,
    required this.isHostSeat,
    required this.isWinner,
    required this.isLoser,
    required this.canKick,
    this.onKick,
    this.cards,
    super.key,
  });

  final int rank;
  final SanitizedSeatSummary seat;
  final int score;
  final int losses;
  final bool isHostSeat;
  final bool isWinner;
  final bool isLoser;
  final bool canKick;
  final VoidCallback? onKick;

  /// Final round cards line (remaining hand or the finisher's last move).
  final Widget? cards;

  @override
  Widget build(BuildContext context) {
    final borderColor = isLoser
        ? AppColors.statusError
        : isWinner
        ? AppColors.statusOnline
        : AppColors.borderHud;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceModalRow,
        border: Border.all(color: borderColor, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: 8,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _scoreLine(),
            if (cards != null) ...[const SizedBox(height: 4), cards!],
          ],
        ),
      ),
    );
  }

  Widget _scoreLine() {
    final rankColor = isWinner
        ? AppColors.statusOnline
        : AppColors.textSecondary;
    return Row(
      children: [
        Text(
          '#$rank',
          style: AppTypography.mono(fontSize: 13, color: rankColor),
        ),
        const SizedBox(width: AppSpacing.xs),
        if (seat.isBot) ...[
          BotIcon(semanticsLabel: 'lobby.bot_label'.tr(), size: 14),
          const SizedBox(width: 4),
        ],
        Expanded(
          child: Text(
            seat.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.gameHud(
              fontSize: 14.5,
              color: AppColors.textLight,
            ),
          ),
        ),
        if (isHostSeat)
          _StatusChip(
            label: 'lobby.host_badge'.tr(),
            color: AppColors.accentNeonCyan,
          ),
        if (isLoser)
          _StatusChip(
            label: 'match_end.loser'.tr(),
            color: AppColors.statusError,
          ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          'history.points_short'.tr(namedArgs: {'score': '$score'}),
          style: AppTypography.mono(
            fontSize: 13,
            color: isLoser
                ? AppColors.statusError
                : isWinner
                ? AppColors.statusOnline
                : AppColors.accentTextCyan,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          'game.losses_short'.tr(namedArgs: {'count': '$losses'}),
          style: AppTypography.mono(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
        if (canKick) ...[
          const SizedBox(width: AppSpacing.xs),
          PixelButton(
            semanticsId: 'lobby_kick_player_${seat.seatIndex}',
            label: (seat.isBot ? 'lobby.remove_bot' : 'lobby.kick').tr(),
            variant: PixelButtonVariant.danger,
            height: 28,
            fontSize: 11.5,
            compact: true,
            onPressed: onKick,
          ),
        ],
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: DecoratedBox(
        decoration: BoxDecoration(border: Border.all(color: color, width: 1.2)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
          child: Text(
            label,
            style: AppTypography.mono(fontSize: 10, color: color),
          ),
        ),
      ),
    );
  }
}
