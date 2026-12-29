import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/pixel_panel.dart';
import 'package:street_bridge/features/game/domain/rules/rules_types.dart';
import 'package:street_bridge/features/game/presentation/widgets/card_names.dart';
import 'package:street_bridge/features/game/presentation/widgets/mini_card.dart';

/// Panel with one or more examples separated by thin lines.
class GuideFigure extends StatelessWidget {
  const GuideFigure({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final isPhone = MediaQuery.sizeOf(context).width < 600;
    return PixelPanel(
      padding: EdgeInsets.all(isPhone ? AppSpacing.md : AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, child) in children.indexed) ...[
            if (index > 0)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: SizedBox(
                  height: 1,
                  child: ColoredBox(color: AppColors.surfaceAvatarBg),
                ),
              ),
            child,
          ],
        ],
      ),
    );
  }
}

/// Small label above or below an example.
class GuideCaption extends StatelessWidget {
  const GuideCaption(this.text, {this.color, super.key});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: AppTypography.body(
      fontSize: 14,
      color: color ?? AppColors.textPrimary,
    ),
  );
}

/// Line of mini cards with an explanation and an optional [value] on the
/// right.
class GuideCardLine extends StatelessWidget {
  const GuideCardLine({
    required this.cards,
    this.text,
    this.value,
    this.valueColor = AppColors.textLight,
    this.isDimmed = false,
    super.key,
  });

  final List<PlayingCard> cards;
  final String? text;
  final String? value;
  final Color valueColor;
  final bool isDimmed;

  @override
  Widget build(BuildContext context) {
    final text = this.text;
    final value = this.value;
    return MergeSemantics(
      child: Row(
        children: [
          Opacity(
            opacity: isDimmed ? 0.45 : 1,
            child: Semantics(
              label: cardNames(cards),
              excludeSemantics: true,
              child: MediaQuery.withNoTextScaling(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final (index, card) in cards.indexed) ...[
                      if (index > 0) const SizedBox(width: AppSpacing.xxs),
                      MiniCard(card: card, scale: 1.2),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: text == null
                ? const SizedBox.shrink()
                : Text(
                    text,
                    style: AppTypography.body(
                      color: isDimmed
                          ? AppColors.textSecondary
                          : AppColors.textLight,
                    ),
                  ),
          ),
          if (value != null)
            Text(
              value,
              style: AppTypography.mono(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: valueColor,
              ),
            ),
        ],
      ),
    );
  }
}
