import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/theme/pixel_notched_border.dart';
import 'package:street_bridge/core/widgets/pixel_panel.dart';
import 'package:street_bridge/core/widgets/procedural_card_widget.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';

/// Modal shown when the local player commits a turn sequence ending in a Jack.
class JackSuitPickerModal extends StatelessWidget {
  const JackSuitPickerModal({
    required this.onSuitSelected,
    this.onDismiss,
    super.key,
  });

  final void Function(CardSuit suit) onSuitSelected;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    return PixelModalBackdrop(
      maxWidth: 440,
      onDismiss: onDismiss,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _JackTagPill(),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'game.choose_suit'.tr().toUpperCase(),
            style: AppTypography.modalTitle(),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'game.choose_suit_body'.tr(),
            style: AppTypography.body(fontSize: 13.5),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: _SuitChoiceCard(
                  suit: CardSuit.spades,
                  label: 'game.suits.spades'.tr(),
                  onTap: () => onSuitSelected(CardSuit.spades),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _SuitChoiceCard(
                  suit: CardSuit.hearts,
                  label: 'game.suits.hearts'.tr(),
                  onTap: () => onSuitSelected(CardSuit.hearts),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _SuitChoiceCard(
                  suit: CardSuit.diamonds,
                  label: 'game.suits.diamonds'.tr(),
                  onTap: () => onSuitSelected(CardSuit.diamonds),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _SuitChoiceCard(
                  suit: CardSuit.clubs,
                  label: 'game.suits.clubs'.tr(),
                  onTap: () => onSuitSelected(CardSuit.clubs),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _JackTagPill extends StatelessWidget {
  const _JackTagPill();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceHud,
        border: Border.all(color: AppColors.accentNeonCyan, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: 4,
        ),
        child: Text(
          'game.jack_played'.tr().toUpperCase(),
          style: AppTypography.mono(
            fontSize: 11,
            color: AppColors.accentNeonCyan,
          ),
        ),
      ),
    );
  }
}

class _SuitChoiceCard extends StatelessWidget {
  const _SuitChoiceCard({
    required this.suit,
    required this.label,
    required this.onTap,
  });

  final CardSuit suit;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final semanticsId = 'suit_picker_${suit.wireValue}';
    return Semantics(
      identifier: semanticsId,
      button: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: KeyedSubtree(
        key: ValueKey<String>(semanticsId),
        child: InkWell(
          onTap: onTap,
          child: DecoratedBox(
            decoration: const ShapeDecoration(
              color: AppColors.surfaceButton,
              shape: PixelNotchedBorder(
                strokeWidth: AppSpacing.pixelStrokeSm,
                notchSize: AppSpacing.pixelNotchSm,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.cardFace,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: AppColors.cardBorderDefault,
                        width: 1.5,
                      ),
                    ),
                    child: SizedBox(
                      width: 38,
                      height: 38,
                      child: Center(
                        child: SuitSvgIcon(suitWire: suit.wireValue, size: 22),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.gameButton(
                        fontSize: 16,
                        color: AppColors.textLight,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
