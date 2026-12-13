import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/core/widgets/pixel_panel.dart';
import 'package:street_bridge/features/game/domain/entities/multiplayer_player_view.dart';
import 'package:street_bridge/features/game/presentation/widgets/match_standings_row.dart';
import 'package:street_bridge/features/game/presentation/widgets/round_result_cards.dart';

/// Standings modal shown when a match ends via `±125` rules (`Match #N Finished`).
class MatchFinishedOverlay extends StatelessWidget {
  const MatchFinishedOverlay({
    required this.playerView,
    required this.isSubmitting,
    this.onPlayAgain,
    this.onCloseTable,
    this.onLeaveTable,
    this.onKickPlayer,
    super.key,
  });

  final MultiplayerPlayerView playerView;
  final bool isSubmitting;
  final VoidCallback? onPlayAgain;
  final VoidCallback? onCloseTable;
  final VoidCallback? onLeaveTable;
  final void Function(String userId)? onKickPlayer;

  @override
  Widget build(BuildContext context) {
    final view = playerView.view;
    final matchNum = view.matchNumber ?? 1;
    final isHost = playerView.isViewerHost;
    final sorted = [...view.players]
      ..sort(
        (a, b) => (view.matchScores[a.seatIndex] ?? 0).compareTo(
          view.matchScores[b.seatIndex] ?? 0,
        ),
      );
    final canPlayAgain = view.players.length >= 2 && !isSubmitting;
    final isInstantNegWin = view.matchScores.values.any((s) => s < -125);

    return PixelModalBackdrop(
      maxWidth: 520,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _MatchCompletePill(matchNumber: matchNum),
          const SizedBox(height: AppSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'match_end.title'
                  .tr(namedArgs: {'number': '$matchNum'})
                  .toUpperCase(),
              style: AppTypography.modalTitle(),
              textAlign: TextAlign.center,
              maxLines: 1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            (isInstantNegWin
                    ? 'match_end.instant_negative_win'
                    : 'match_end.score_over_limit')
                .tr(),
            style: AppTypography.body(fontSize: 13),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.md),
          for (var i = 0; i < sorted.length; i += 1) ...[
            MatchStandingsRow(
              rank: i + 1,
              seat: sorted[i],
              score: view.matchScores[sorted[i].seatIndex] ?? 0,
              losses: view.tableLosses[sorted[i].seatIndex] ?? 0,
              isHostSeat: sorted[i].userId == view.hostUserId,
              isWinner: view.winnerSeatIndex == sorted[i].seatIndex,
              isLoser: view.loserSeatIndices.contains(sorted[i].seatIndex),
              canKick:
                  isHost &&
                  sorted[i].userId != view.hostUserId &&
                  onKickPlayer != null,
              onKick: onKickPlayer == null
                  ? null
                  : () => onKickPlayer!(sorted[i].userId),
              cards: view.roundEnd == null
                  ? null
                  : RoundResultCards(
                      summary: view.roundEnd!,
                      seatIndex: sorted[i].seatIndex,
                    ),
            ),
            if (i < sorted.length - 1) const SizedBox(height: AppSpacing.xs),
          ],
          const SizedBox(height: AppSpacing.lg),
          if (isHost)
            _HostFinishedFooter(
              canPlayAgain: canPlayAgain,
              isSubmitting: isSubmitting,
              onCloseTable: onCloseTable,
              onPlayAgain: onPlayAgain,
            )
          else
            _GuestFinishedFooter(
              isSubmitting: isSubmitting,
              onLeaveTable: onLeaveTable,
            ),
        ],
      ),
    );
  }
}

class _MatchCompletePill extends StatelessWidget {
  const _MatchCompletePill({required this.matchNumber});

  final int matchNumber;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFF102B22),
        border: Border.all(color: AppColors.statusOnline, width: 1.4),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: 3,
        ),
        child: Text(
          'match_end.complete_tag'
              .tr(namedArgs: {'number': '$matchNumber'})
              .toUpperCase(),
          style: AppTypography.mono(
            fontSize: 11,
            color: AppColors.statusOnline,
          ),
        ),
      ),
    );
  }
}

class _HostFinishedFooter extends StatelessWidget {
  const _HostFinishedFooter({
    required this.canPlayAgain,
    required this.isSubmitting,
    this.onCloseTable,
    this.onPlayAgain,
  });

  final bool canPlayAgain;
  final bool isSubmitting;
  final VoidCallback? onCloseTable;
  final VoidCallback? onPlayAgain;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: PixelButton(
            semanticsId: 'match_close_table_button',
            label: 'match_end.close_table'.tr(),
            variant: PixelButtonVariant.danger,
            height: 46,
            fontSize: 15,
            expand: true,
            onPressed: isSubmitting ? null : onCloseTable,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: PixelButton(
            semanticsId: 'match_play_again_button',
            label: 'match_end.play_again'.tr(),
            variant: PixelButtonVariant.primary,
            height: 46,
            fontSize: 15,
            expand: true,
            isLoading: isSubmitting,
            onPressed: canPlayAgain ? onPlayAgain : null,
          ),
        ),
      ],
    );
  }
}

class _GuestFinishedFooter extends StatelessWidget {
  const _GuestFinishedFooter({required this.isSubmitting, this.onLeaveTable});

  final bool isSubmitting;
  final VoidCallback? onLeaveTable;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'match_end.waiting_host_rematch'.tr(),
          style: AppTypography.body(fontSize: 13.5),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.sm),
        PixelButton(
          semanticsId: 'match_leave_table_button',
          label: 'match_end.leave_table'.tr(),
          variant: PixelButtonVariant.danger,
          height: 44,
          fontSize: 15,
          expand: true,
          onPressed: isSubmitting ? null : onLeaveTable,
        ),
      ],
    );
  }
}
