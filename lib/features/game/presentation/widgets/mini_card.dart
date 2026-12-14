import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/procedural_card_widget.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';

/// Tiny procedural card face (rank over suit) for result and move summaries.
class MiniCard extends StatelessWidget {
  const MiniCard({required this.card, this.scale = 1, super.key});

  final PlayingCard card;

  /// Size multiplier over the `26 × 34` base.
  final double scale;

  @override
  Widget build(BuildContext context) {
    final isRed =
        card.suit == CardSuit.hearts || card.suit == CardSuit.diamonds;
    final color = isRed ? AppColors.cardSuitRed : AppColors.cardSuitBlack;
    return Container(
      width: 26 * scale,
      height: 34 * scale,
      decoration: BoxDecoration(
        color: AppColors.cardFace,
        borderRadius: BorderRadius.circular(3 * scale),
        border: Border.all(color: AppColors.cardBorderDefault),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            card.rank.wireValue,
            style: AppTypography.cardRank(fontSize: 11 * scale, color: color),
          ),
          SuitSvgIcon(suitWire: card.suit.wireValue, size: 11 * scale),
        ],
      ),
    );
  }
}
