import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/error/failures.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/core/widgets/pixel_panel.dart';
import 'package:street_bridge/features/history/domain/entities/match_history_record.dart';

/// Realistic placeholder records rendered inside `Skeletonizer` while loading.
final List<MatchHistoryRecord> matchHistorySkeletonRecords = List.generate(
  3,
  (index) => MatchHistoryRecord(
    id: 'skeleton-$index',
    tableId: 'table-placeholder',
    matchId: 'match-placeholder',
    matchNumber: index + 1,
    endReason: 'score_over_limit',
    finishedAt: DateTime.utc(2026, 12, 8, 12),
    players: const [
      MatchHistoryPlayerSummary(
        seatIndex: 0,
        userId: 'uid-0',
        displayName: 'Guest_4821',
        finalMatchScore: 45,
        tableLossesAfter: 0,
        isWinner: true,
        isLoser: false,
      ),
      MatchHistoryPlayerSummary(
        seatIndex: 1,
        userId: 'uid-1',
        displayName: 'Guest_9102',
        finalMatchScore: 140,
        tableLossesAfter: 1,
        isWinner: false,
        isLoser: true,
      ),
    ],
  ),
);

/// Empty state card shown when no completed (`±125`) matches exist yet.
class MatchHistoryEmptyWidget extends StatelessWidget {
  const MatchHistoryEmptyWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: PixelPanel(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'history.empty_title'.tr(),
                  textAlign: TextAlign.center,
                  style: AppTypography.modalTitle(
                    color: AppColors.accentTextCyan,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'history.empty_state'.tr(),
                  textAlign: TextAlign.center,
                  style: AppTypography.body(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Error card shown when history cannot be fetched and no local cache exists.
class MatchHistoryErrorWidget extends StatelessWidget {
  const MatchHistoryErrorWidget({
    required this.failure,
    required this.onRetry,
    super.key,
  });

  final Failure? failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final message = failure?.message.isNotEmpty == true
        ? failure!.message
        : 'common.errors.generic'.tr();

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: PixelPanel(
          borderColor: AppColors.statusError,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppTypography.body(),
              ),
              const SizedBox(height: AppSpacing.md),
              PixelButton(
                semanticsId: 'history_retry_button',
                label: 'common.actions.retry'.tr(),
                variant: PixelButtonVariant.primary,
                onPressed: onRetry,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
