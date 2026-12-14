import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/widgets/procedural_card_widget.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/game/presentation/widgets/card_names.dart';

/// Suit chosen with the Jack on top of the discard pile: the suit glyph in its
/// card colour on a card-face tile, so it reads on the dark felt at any size.
class DeclaredSuitBadge extends StatelessWidget {
  const DeclaredSuitBadge({required this.suit, this.size = 34, super.key});

  final CardSuit suit;

  /// Edge length of the square tile.
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'game_declared_suit',
      label: 'game.declared_suit'.tr(namedArgs: {'suit': suitName(suit)}),
      value: suit.wireValue,
      child: ExcludeSemantics(
        child: Container(
          key: ValueKey<String>('game_declared_suit_${suit.wireValue}'),
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.cardFace,
            borderRadius: BorderRadius.circular(size * 0.2),
            border: Border.all(color: AppColors.accentNeonTube, width: 2),
            boxShadow: [
              BoxShadow(
                color: AppColors.accentNeonTube.withValues(alpha: 0.44),
                blurRadius: 8,
              ),
            ],
          ),
          child: SuitSvgIcon(suitWire: suit.wireValue, size: size * 0.62),
        ),
      ),
    );
  }
}
