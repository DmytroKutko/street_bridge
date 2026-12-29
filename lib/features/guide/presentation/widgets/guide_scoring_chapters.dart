import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_card_row.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_cards.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_chapter.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_figure.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_score_line.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_seat_outcomes.dart';

class BridgeChapter extends StatelessWidget {
  const BridgeChapter({super.key});

  @override
  Widget build(BuildContext context) {
    return GuideChapter(
      suit: CardSuit.clubs,
      title: 'guide.bridge.title'.tr(),
      paragraphs: [
        'guide.bridge.rule'.tr(),
        'guide.bridge.opening'.tr(),
        'guide.bridge.count'.tr(),
      ],
      figure: GuideFigure(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: GuideCaption(guideSeatName(0))),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(child: GuideCaption(guideSeatName(1))),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  for (final cards in const [
                    'Q:spades Q:hearts',
                    'Q:diamonds Q:clubs',
                  ]) ...[
                    if (cards.startsWith('Q:d'))
                      const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: GuideCardRow(
                        cards: guideCards(cards),
                        cardWidth: 70,
                        showOrder: false,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  'game.bridge_banner'.tr(),
                  style: AppTypography.gameDisplay(
                    color: AppColors.accentNeonTube,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Card prices (taken from the rules engine), a worked example and the bonus
/// for finishing on jacks.
class PointsChapter extends StatelessWidget {
  const PointsChapter({super.key});

  @override
  Widget build(BuildContext context) {
    final leftInHand = guideCards('K:spades A:hearts 7:clubs J:diamonds');
    final lastMove = guideCards('J:spades J:diamonds');
    return GuideChapter(
      suit: CardSuit.diamonds,
      title: 'guide.points.title'.tr(),
      paragraphs: ['guide.points.end'.tr(), 'guide.points.jack'.tr()],
      figure: GuideFigure(
        children: [
          Column(
            children: [
              for (final cards in const [
                '6:spades 7:hearts 8:clubs 9:diamonds',
                '10:hearts Q:spades K:diamonds',
                'A:clubs',
                'J:hearts',
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
                  child: GuideCardLine(
                    cards: guideCards(cards),
                    value: '${cardPoints(guideCards(cards).first.rank)}',
                  ),
                ),
            ],
          ),
          _PointsExample(
            label: 'guide.points.example'.tr(),
            cards: leftInHand,
            sum:
                '${leftInHand.map((card) => card.penaltyPoints).join(' + ')} '
                '= ${handPoints(leftInHand)}',
          ),
          _PointsExample(
            label: 'guide.points.jack_finish'.tr(),
            cards: lastMove,
            sum: '−${jackFinishBonusPerCard * lastMove.length}',
            color: AppColors.statusOnline,
          ),
        ],
      ),
    );
  }
}

class _PointsExample extends StatelessWidget {
  const _PointsExample({
    required this.label,
    required this.cards,
    required this.sum,
    this.color = AppColors.textLight,
  });

  final String label;
  final List<PlayingCard> cards;
  final String sum;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GuideCaption(label),
        const SizedBox(height: AppSpacing.xs),
        GuideCardRow(cards: cards, cardWidth: 56, showOrder: false),
        const SizedBox(height: AppSpacing.sm),
        Text(
          sum,
          style: AppTypography.mono(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}

class LimitChapter extends StatelessWidget {
  const LimitChapter({super.key});

  @override
  Widget build(BuildContext context) {
    return GuideChapter(
      suit: CardSuit.hearts,
      title: 'guide.limit.title'.tr(),
      paragraphs: ['guide.limit.carry'.tr(), 'guide.limit.losses'.tr()],
      figure: const GuideFigure(children: [GuideScoreLine()]),
    );
  }
}
