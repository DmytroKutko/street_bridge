import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/core/widgets/pixel_panel.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/game/presentation/widgets/round_result_cards.dart';

/// Centered Midnight Club round completion modal displaying round winner/reason,
/// score deltas with the cards left in every hand (or the finisher's last
/// move), special bonuses (`-20` Jack / exact `125` reset), and a `Continue`
/// button that confirms the results on the server. After confirming it shows
/// who is still reading the results and the AFK auto-continue countdown; the
/// next round is dealt only once the server received every confirmation.
class RoundSummaryBanner extends StatelessWidget {
  const RoundSummaryBanner({
    required this.summary,
    required this.players,
    required this.onContinue,
    this.confirmedSeatIndices = const <int>[],
    this.hasConfirmed = false,
    this.isConfirming = false,
    this.remainingSeconds = 0,
    super.key,
  });

  final RoundEndedEvent summary;
  final List<SanitizedSeatSummary> players;
  final VoidCallback onContinue;
  final List<int> confirmedSeatIndices;
  final bool hasConfirmed;
  final bool isConfirming;
  final int remainingSeconds;

  String _playerName(int? seatIndex) {
    if (seatIndex == null) return '';
    for (final seat in players) {
      if (seat.seatIndex == seatIndex) return seat.displayName;
    }
    return 'game.seat_fallback'.tr(namedArgs: {'number': '${seatIndex + 1}'});
  }

  String get _reasonText => switch (summary.reason) {
    RoundEndReason.emptyHand => 'game.round_reason_empty_hand'.tr(
      namedArgs: {'player': _playerName(summary.finisherSeatIndex)},
    ),
    RoundEndReason.bridge => 'game.round_reason_bridge'.tr(),
    RoundEndReason.deckExhausted => 'game.round_reason_deck_exhausted'.tr(),
  };

  List<String> get _pendingNames => [
    for (final seat in players)
      if (!confirmedSeatIndices.contains(seat.seatIndex)) seat.displayName,
  ];

  @override
  Widget build(BuildContext context) {
    final isBridge = summary.reason == RoundEndReason.bridge;
    final jackBonusPoints = summary.trailingJackCount * 20;
    final hasReset125 = summary.resetToZeroSeatIndices.isNotEmpty;

    return PixelModalBackdrop(
      maxWidth: 400,
      borderColor: isBridge
          ? AppColors.statusWarning
          : AppColors.accentNeonCyan,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'game.round_summary'
                  .tr(namedArgs: {'round': '${summary.roundNumber}'})
                  .toUpperCase(),
              style: AppTypography.modalTitle(
                color: isBridge ? AppColors.statusWarning : AppColors.textLight,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            _reasonText,
            style: AppTypography.body(color: AppColors.textLight),
            textAlign: TextAlign.center,
          ),
          if (jackBonusPoints > 0) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'game.jack_bonus'.tr(namedArgs: {'points': '$jackBonusPoints'}),
              style: AppTypography.mono(
                fontSize: 13,
                color: AppColors.statusOnline,
              ),
              textAlign: TextAlign.center,
            ),
          ],
          if (hasReset125) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'game.reset_125'.tr(),
              style: AppTypography.mono(
                fontSize: 13,
                color: AppColors.accentNeonTube,
              ),
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          for (final seat in players) ...[
            _RoundPlayerDeltaRow(
              displayName: seat.displayName,
              delta: summary.roundScoreDeltas[seat.seatIndex] ?? 0,
              totalScore: summary.updatedMatchScores[seat.seatIndex] ?? 0,
              isFinisher: summary.finisherSeatIndex == seat.seatIndex,
              cards: RoundResultCards(
                summary: summary,
                seatIndex: seat.seatIndex,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          const SizedBox(height: AppSpacing.md),
          if (hasConfirmed) ...[
            _WaitingForPlayers(names: _pendingNames),
            const SizedBox(height: AppSpacing.xs),
          ],
          if (remainingSeconds > 0) ...[
            Semantics(
              identifier: 'round_summary_countdown',
              child: Text(
                'game.round_auto_continue'.tr(
                  namedArgs: {'seconds': '$remainingSeconds'},
                ),
                style: AppTypography.mono(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          PixelButton(
            label: hasConfirmed
                ? 'game.round_continue_waiting'.tr()
                : 'common.actions.continue'.tr(),
            semanticsId: 'round_summary_continue_button',
            variant: PixelButtonVariant.primary,
            height: 48,
            fontSize: 18,
            expand: true,
            isLoading: isConfirming,
            onPressed: hasConfirmed || isConfirming ? null : onContinue,
          ),
        ],
      ),
    );
  }
}

class _WaitingForPlayers extends StatelessWidget {
  const _WaitingForPlayers({required this.names});

  final List<String> names;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'round_summary_waiting_label',
      child: Text(
        'game.round_waiting_for'.tr(namedArgs: {'players': names.join(', ')}),
        style: AppTypography.body(color: AppColors.accentNeonTube),
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _RoundPlayerDeltaRow extends StatelessWidget {
  const _RoundPlayerDeltaRow({
    required this.displayName,
    required this.delta,
    required this.totalScore,
    required this.isFinisher,
    required this.cards,
  });

  final String displayName;
  final int delta;
  final int totalScore;
  final bool isFinisher;
  final Widget cards;

  @override
  Widget build(BuildContext context) {
    final deltaText = delta > 0 ? '+$delta' : '$delta';
    final deltaColor = delta < 0
        ? AppColors.statusOnline
        : delta > 0
        ? AppColors.statusWarning
        : AppColors.textSecondary;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceModalRow,
        border: Border.all(
          color: isFinisher ? AppColors.accentNeonCyan : AppColors.borderHud,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _deltaLine(deltaText, deltaColor),
            const SizedBox(height: 4),
            cards,
          ],
        ),
      ),
    );
  }

  Widget _deltaLine(String deltaText, Color deltaColor) {
    return Row(
      children: [
        Expanded(
          child: Text(
            displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.gameHud(
              fontSize: 14,
              color: isFinisher
                  ? AppColors.accentNeonTube
                  : AppColors.textLight,
            ),
          ),
        ),
        Text(
          deltaText,
          style: AppTypography.mono(fontSize: 13, color: deltaColor),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          '$totalScore / 125',
          style: AppTypography.mono(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
