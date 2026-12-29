import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/features/game/domain/rules/rules_types.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_card_row.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_cards.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_chapter.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_figure.dart';
import 'package:street_bridge/gen/assets.gen.dart';

/// How a match runs, from the deal to the 125 limit.
class GoalChapter extends StatelessWidget {
  const GoalChapter({super.key});

  @override
  Widget build(BuildContext context) {
    return GuideChapter(
      title: 'guide.goal.title'.tr(),
      paragraphs: [
        'guide.goal.deal'.tr(),
        'guide.goal.opening'.tr(),
        'guide.goal.flow'.tr(),
        'guide.goal.lead'.tr(),
      ],
      figure: GuideFigure(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GuideCaption('guide.goal.table_label'.tr()),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Assets.images.cardDeck.image(
                    height: 96,
                    excludeFromSemantics: true,
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  Flexible(
                    child: GuideCardRow(
                      cards: guideCards('9:hearts'),
                      cardWidth: 70,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GuideCaption('guide.goal.hand_label'.tr()),
              const SizedBox(height: AppSpacing.sm),
              GuideCardRow(
                cards: guideCards(
                  '6:clubs 9:clubs J:spades K:hearts A:diamonds',
                ),
                cardWidth: 70,
                showOrder: false,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Which cards may be played, and drawing or passing.
class TurnChapter extends StatelessWidget {
  const TurnChapter({super.key});

  @override
  Widget build(BuildContext context) {
    return GuideChapter(
      suit: CardSuit.hearts,
      title: 'guide.turn.title'.tr(),
      paragraphs: [
        'guide.turn.match'.tr(),
        'guide.turn.chain'.tr(),
        'guide.turn.draw'.tr(),
        'guide.turn.reshuffle'.tr(),
      ],
      figure: GuideFigure(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GuideCaption('guide.goal.table_label'.tr()),
              const SizedBox(height: AppSpacing.sm),
              GuideCardRow(cards: guideCards('9:hearts'), cardWidth: 70),
              const SizedBox(height: AppSpacing.md),
              GuideCardLine(
                cards: guideCards('9:clubs'),
                text: 'guide.turn.same_rank'.tr(),
              ),
              const SizedBox(height: AppSpacing.xs),
              GuideCardLine(
                cards: guideCards('K:hearts'),
                text: 'guide.turn.same_suit'.tr(),
              ),
              const SizedBox(height: AppSpacing.xs),
              GuideCardLine(
                cards: guideCards('J:spades'),
                text: 'guide.turn.any_jack'.tr(),
              ),
              const SizedBox(height: AppSpacing.xs),
              GuideCardLine(
                cards: guideCards('8:spades'),
                text: 'guide.turn.no_match'.tr(),
                isDimmed: true,
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GuideCardRow(cards: guideCards('K:hearts K:spades')),
              const SizedBox(height: AppSpacing.sm),
              GuideCaption('guide.turn.chain_caption'.tr()),
            ],
          ),
        ],
      ),
    );
  }
}

/// One line per card effect, for a quick look between games.
class OverviewChapter extends StatelessWidget {
  const OverviewChapter({super.key});

  @override
  Widget build(BuildContext context) {
    return GuideChapter(
      suit: CardSuit.diamonds,
      title: 'guide.overview.title'.tr(),
      paragraphs: ['guide.overview.body'.tr()],
      figure: GuideFigure(
        children: [
          GuideCardLine(
            cards: guideCards('6:hearts'),
            text: 'guide.overview.six'.tr(),
          ),
          GuideCardLine(
            cards: guideCards('7:spades'),
            text: 'guide.overview.seven'.tr(),
          ),
          GuideCardLine(
            cards: guideCards('8:diamonds'),
            text: 'guide.overview.eight'.tr(),
          ),
          GuideCardLine(
            cards: guideCards('A:clubs'),
            text: 'guide.overview.ace'.tr(),
          ),
          GuideCardLine(
            cards: guideCards('J:hearts'),
            text: 'guide.overview.jack'.tr(),
          ),
          GuideCardLine(
            cards: guideCards('9:spades 10:hearts Q:clubs K:diamonds'),
            text: 'guide.overview.quiet'.tr(),
          ),
        ],
      ),
    );
  }
}
