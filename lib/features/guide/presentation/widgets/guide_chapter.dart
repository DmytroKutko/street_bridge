import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/theme/pixel_notched_border.dart';
import 'package:street_bridge/core/widgets/procedural_card_widget.dart';
import 'package:street_bridge/features/game/domain/rules/rules_types.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_cable.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_layout.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_text.dart';
import 'package:street_bridge/features/guide/presentation/widgets/sticky_beside.dart';

/// One chapter of the guide: a plug on the cable, a heading, paragraphs and a
/// [figure] that moves beside the text on wide screens.
class GuideChapter extends StatelessWidget {
  const GuideChapter({
    required this.title,
    required this.paragraphs,
    required this.figure,
    this.rank,
    this.suit = CardSuit.spades,
    super.key,
  });

  final String title;
  final List<String> paragraphs;
  final Widget figure;

  /// Chapters about one card show its rank on the plug instead of [suit].
  final CardRank? rank;
  final CardSuit suit;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isPhone = width < 600;
    final isWide = width >= GuideLayout.twoColumnWidth;
    final text = _ChapterText(title: title, paragraphs: paragraphs);

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isWide
              ? GuideLayout.maxWideWidth
              : GuideLayout.maxTextWidth,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isPhone ? AppSpacing.sm : AppSpacing.lg,
          ),
          child: GuideCable(
            inset: GuideLayout.plugSize / 2,
            child: Padding(
              padding: EdgeInsets.only(bottom: isWide ? 88 : 64),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ChapterPlug(rank: rank, suit: suit),
                  SizedBox(
                    width:
                        GuideLayout.gutter(isPhone: isPhone) -
                        GuideLayout.plugSize,
                  ),
                  if (isWide) ...[
                    Expanded(
                      flex: 10,
                      child: StickyBeside(
                        topMargin: AppSpacing.xl,
                        child: text,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xxl),
                    Expanded(flex: 11, child: figure),
                  ] else
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          text,
                          const SizedBox(height: AppSpacing.lg),
                          figure,
                        ],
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

class _ChapterText extends StatelessWidget {
  const _ChapterText({required this.title, required this.paragraphs});

  final String title;
  final List<String> paragraphs;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: AppTypography.modalTitle().copyWith(
              fontSize: 24,
              height: 1.3,
              letterSpacing: 0.6,
            ),
          ),
        ),
        for (final paragraph in paragraphs)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: GuideText(paragraph),
          ),
      ],
    );
  }
}

/// Square tile the cable runs through.
class _ChapterPlug extends StatelessWidget {
  const _ChapterPlug({required this.rank, required this.suit});

  final CardRank? rank;
  final CardSuit suit;

  @override
  Widget build(BuildContext context) {
    final rank = this.rank;
    return ExcludeSemantics(
      child: Container(
        width: GuideLayout.plugSize,
        height: GuideLayout.plugSize,
        alignment: Alignment.center,
        decoration: const ShapeDecoration(
          color: AppColors.surfaceButtonHover,
          shape: PixelNotchedBorder(
            borderColor: AppColors.accentNeonCyan,
            strokeWidth: AppSpacing.pixelStrokeSm,
            notchSize: AppSpacing.pixelNotchSm,
          ),
        ),
        child: rank == null
            ? SuitSvgIcon(
                suitWire: suit.wireValue,
                size: 18,
                colorOverride: AppColors.accentNeonTube,
              )
            : Text(
                rank.wireValue,
                textScaler: TextScaler.noScaling,
                style: AppTypography.cardRank(
                  fontSize: 18,
                  color: AppColors.accentNeonTube,
                ),
              ),
      ),
    );
  }
}
