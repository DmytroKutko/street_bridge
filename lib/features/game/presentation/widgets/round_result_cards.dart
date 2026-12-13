import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/procedural_card_widget.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';

/// Cards line under a player in the round/match results: the cards left in
/// hand (penalty basis) or, for the player who emptied their hand, the cards
/// of their final move in play order labelled «Last move».
class RoundResultCards extends StatelessWidget {
  const RoundResultCards({
    required this.summary,
    required this.seatIndex,
    super.key,
  });

  final RoundEndedEvent summary;
  final int seatIndex;

  @override
  Widget build(BuildContext context) {
    final lastMove = summary.finisherSeatIndex == seatIndex
        ? summary.finisherLastMove
        : null;
    final cards = lastMove ?? summary.finalHands[seatIndex] ?? const [];
    final isLastMove = lastMove != null;

    return Semantics(
      identifier: isLastMove
          ? 'round_result_last_move_$seatIndex'
          : 'round_result_hand_$seatIndex',
      label: cards
          .map((c) => '${c.rank.wireValue} ${c.suit.wireValue}')
          .join(', '),
      child: Wrap(
        spacing: 3,
        runSpacing: 3,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (isLastMove)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.xs),
              child: Text(
                'game.round_last_move'.tr().toUpperCase(),
                style: AppTypography.mono(
                  fontSize: 10,
                  color: AppColors.accentNeonTube,
                ),
              ),
            ),
          if (cards.isEmpty)
            Text(
              'game.round_no_cards_left'.tr(),
              style: AppTypography.mono(
                fontSize: 11,
                color: AppColors.textMuted,
              ),
            ),
          for (final card in cards) _MiniCard(card: card),
        ],
      ),
    );
  }
}

class _MiniCard extends StatelessWidget {
  const _MiniCard({required this.card});

  final PlayingCard card;

  @override
  Widget build(BuildContext context) {
    final isRed =
        card.suit == CardSuit.hearts || card.suit == CardSuit.diamonds;
    final color = isRed ? AppColors.cardSuitRed : AppColors.cardSuitBlack;
    return Container(
      width: 26,
      height: 34,
      decoration: BoxDecoration(
        color: AppColors.cardFace,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: AppColors.cardBorderDefault),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            card.rank.wireValue,
            style: AppTypography.cardRank(fontSize: 11, color: color),
          ),
          SuitSvgIcon(suitWire: card.suit.wireValue, size: 11),
        ],
      ),
    );
  }
}
