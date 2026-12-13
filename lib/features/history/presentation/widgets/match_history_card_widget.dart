import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/bot_icon.dart';
import 'package:street_bridge/core/widgets/pixel_panel.dart';
import 'package:street_bridge/features/history/domain/entities/match_history_record.dart';

/// Midnight Club pixel-notched card rendering a single completed (`±125`) match.
class MatchHistoryCardWidget extends StatelessWidget {
  const MatchHistoryCardWidget({required this.record, super.key});

  final MatchHistoryRecord record;

  static String _formatTimestamp(DateTime timestamp) {
    final local = timestamp.toLocal();
    final year = local.year.toString().padLeft(4, '0');
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$year-$month-$day $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return PixelPanel(
      padding: const EdgeInsets.all(AppSpacing.md),
      notchSize: AppSpacing.pixelNotchSm,
      strokeWidth: AppSpacing.pixelStrokeSm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _HistoryCardHeader(
            matchNumber: record.matchNumber,
            isInstantNegativeWin: record.isInstantNegativeWin,
            withBots: record.withBots,
            formattedTime: _formatTimestamp(record.finishedAt),
          ),
          const SizedBox(height: AppSpacing.sm),
          const Divider(height: 1, color: AppColors.borderHud),
          const SizedBox(height: AppSpacing.xs),
          for (final player in record.players)
            _HistoryPlayerRow(player: player),
        ],
      ),
    );
  }
}

class _HistoryCardHeader extends StatelessWidget {
  const _HistoryCardHeader({
    required this.matchNumber,
    required this.isInstantNegativeWin,
    required this.withBots,
    required this.formattedTime,
  });

  final int matchNumber;
  final bool isInstantNegativeWin;
  final bool withBots;
  final String formattedTime;

  @override
  Widget build(BuildContext context) {
    final badgeColor = isInstantNegativeWin
        ? AppColors.statusOnline
        : AppColors.statusWarning;
    final badgeLabel = isInstantNegativeWin
        ? 'history.instant_negative_win'.tr()
        : 'history.score_over_limit'.tr();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'history.match_number'.tr(
                  namedArgs: {'number': '$matchNumber'},
                ),
                style: AppTypography.gameHud(
                  fontSize: 17,
                  color: AppColors.textLight,
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                formattedTime,
                style: AppTypography.mono(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _HistoryBadge(label: badgeLabel, color: badgeColor, fontSize: 12),
            if (withBots) ...[
              const SizedBox(height: AppSpacing.xxs),
              Semantics(
                identifier: 'history_with_bots_badge',
                container: true,
                child: _HistoryBadge(
                  label: 'history.with_bots'.tr(),
                  color: AppColors.accentTextCyan,
                  fontSize: 11,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _HistoryPlayerRow extends StatelessWidget {
  const _HistoryPlayerRow({required this.player});

  final MatchHistoryPlayerSummary player;

  @override
  Widget build(BuildContext context) {
    final nameColor = player.isWinner
        ? AppColors.statusOnline
        : player.isLoser
        ? AppColors.statusError
        : AppColors.accentTextCyan;
    final tagLabel = player.isWinner
        ? 'history.winner_tag'.tr()
        : player.isLoser
        ? 'history.loser_tag'.tr()
        : null;
    final tagColor = player.isWinner
        ? AppColors.statusOnline
        : AppColors.statusError;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
      child: Row(
        children: [
          if (player.isBot) ...[
            BotIcon(semanticsLabel: 'lobby.bot_label'.tr(), size: 15),
            const SizedBox(width: AppSpacing.xxs),
          ],
          Expanded(
            child: Text(
              player.displayName,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.gameHud(fontSize: 15, color: nameColor),
            ),
          ),
          if (tagLabel != null) ...[
            const SizedBox(width: AppSpacing.xs),
            _HistoryBadge(label: tagLabel, color: tagColor, fontSize: 10),
          ],
          const SizedBox(width: AppSpacing.sm),
          Text(
            'history.points_short'.tr(
              namedArgs: {'score': '${player.finalMatchScore}'},
            ),
            style: AppTypography.mono(
              color: player.isLoser
                  ? AppColors.statusError
                  : AppColors.textLight,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          SizedBox(
            width: 40,
            child: Text(
              'game.losses_short'.tr(
                namedArgs: {'count': '${player.tableLossesAfter}'},
              ),
              textAlign: TextAlign.end,
              style: AppTypography.mono(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryBadge extends StatelessWidget {
  const _HistoryBadge({
    required this.label,
    required this.color,
    required this.fontSize,
  });

  final String label;
  final Color color;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceHud,
        border: Border.all(color: color),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: 2,
        ),
        child: Text(
          label,
          style: AppTypography.gameStatus(fontSize: fontSize, color: color),
        ),
      ),
    );
  }
}
