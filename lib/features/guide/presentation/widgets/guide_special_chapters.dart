import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/widgets/procedural_card_widget.dart';
import 'package:street_bridge/features/game/domain/rules/rules_types.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_card_row.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_cards.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_chapter.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_figure.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_seat_outcomes.dart';
import 'package:street_bridge/features/guide/presentation/widgets/seat_count_picker.dart';

class SixChapter extends StatelessWidget {
  const SixChapter({super.key});

  @override
  Widget build(BuildContext context) {
    return GuideChapter(
      rank: CardRank.six,
      title: 'guide.six.title'.tr(),
      paragraphs: [
        'guide.six.rule'.tr(),
        'guide.six.chain'.tr(),
        'guide.six.no_cover'.tr(),
        'guide.six.bridge'.tr(),
      ],
      figure: GuideFigure(
        children: [
          _CoverCase('6:spades K:spades', 'guide.six.case_suit'.tr()),
          _CoverCase('6:spades J:hearts', 'guide.six.case_jack'.tr()),
          _CoverCase(
            '6:spades 6:diamonds 10:diamonds',
            'guide.six.case_six'.tr(),
          ),
          _CoverCase('6:spades 9:spades 9:hearts', 'guide.six.case_chain'.tr()),
          _CoverCase('6:spades', 'guide.six.case_bare'.tr(), isAllowed: false),
        ],
      ),
    );
  }
}

class _CoverCase extends StatelessWidget {
  const _CoverCase(this.cards, this.text, {this.isAllowed = true});

  final String cards;
  final String text;
  final bool isAllowed;

  @override
  Widget build(BuildContext context) {
    final color = isAllowed ? AppColors.statusOnline : AppColors.statusError;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GuideCardRow(cards: guideCards(cards), cardWidth: 56),
        const SizedBox(height: AppSpacing.xs),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(isAllowed ? Icons.check : Icons.close, size: 20, color: color),
            const SizedBox(width: AppSpacing.xs),
            Expanded(child: GuideCaption(text, color: AppColors.textLight)),
          ],
        ),
      ],
    );
  }
}

/// One to three sevens for the table size picked by the reader.
class SevenChapter extends StatelessWidget {
  const SevenChapter({
    required this.seatCount,
    required this.onSeatCountChanged,
    super.key,
  });

  final int seatCount;
  final ValueChanged<int> onSeatCountChanged;

  @override
  Widget build(BuildContext context) {
    return GuideChapter(
      rank: CardRank.seven,
      title: 'guide.seven.title'.tr(),
      paragraphs: [
        'guide.seven.rule'.tr(),
        'guide.seven.stack'.tr(),
        'guide.seven.loop'.tr(),
      ],
      figure: GuideFigure(
        children: [
          SeatCountPicker(
            idPrefix: 'rules_seven',
            seatCount: seatCount,
            onChanged: onSeatCountChanged,
          ),
          for (final cards in const [
            '7:spades',
            '7:spades 7:hearts',
            '7:spades 7:hearts 7:clubs',
          ])
            GuideMoveCase(cards: guideCards(cards), seatCount: seatCount),
        ],
      ),
    );
  }
}

class EightChapter extends StatelessWidget {
  const EightChapter({super.key});

  @override
  Widget build(BuildContext context) {
    return GuideChapter(
      rank: CardRank.eight,
      title: 'guide.eight.title'.tr(),
      paragraphs: ['guide.eight.rule'.tr(), 'guide.eight.finish'.tr()],
      figure: GuideFigure(
        children: [
          for (final cards in const [
            '8:diamonds',
            '8:diamonds 8:spades 8:hearts',
          ])
            GuideMoveCase(cards: guideCards(cards), seatCount: 3),
        ],
      ),
    );
  }
}

/// One to three aces plus the longest trick of the game: going on after
/// everyone was skipped.
class AceChapter extends StatelessWidget {
  const AceChapter({
    required this.seatCount,
    required this.onSeatCountChanged,
    super.key,
  });

  final int seatCount;
  final ValueChanged<int> onSeatCountChanged;

  @override
  Widget build(BuildContext context) {
    return GuideChapter(
      rank: CardRank.ace,
      title: 'guide.ace.title'.tr(),
      paragraphs: [
        'guide.ace.rule'.tr(),
        'guide.ace.loop'.tr(),
        'guide.ace.combo'.tr(),
      ],
      figure: GuideFigure(
        children: [
          SeatCountPicker(
            idPrefix: 'rules_ace',
            seatCount: seatCount,
            onChanged: onSeatCountChanged,
          ),
          for (final cards in const [
            'A:hearts',
            'A:hearts A:clubs',
            'A:hearts A:clubs A:spades',
          ])
            GuideMoveCase(cards: guideCards(cards), seatCount: seatCount),
          GuideMoveCase(
            title: 'guide.ace.combo_title'.tr(),
            cards: guideCards(
              '7:spades 7:hearts A:hearts A:diamonds 9:diamonds',
            ),
            seatCount: 3,
            caption: 'guide.ace.combo_caption'.tr(),
          ),
        ],
      ),
    );
  }
}

class JackChapter extends StatelessWidget {
  const JackChapter({super.key});

  @override
  Widget build(BuildContext context) {
    return GuideChapter(
      rank: CardRank.jack,
      title: 'guide.jack.title'.tr(),
      paragraphs: [
        'guide.jack.rule'.tr(),
        'guide.jack.several'.tr(),
        'guide.jack.cost'.tr(),
      ],
      figure: GuideFigure(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GuideCardRow(cards: guideCards('J:clubs'), cardWidth: 70),
              const SizedBox(height: AppSpacing.md),
              GuideCaption('guide.jack.choose'.tr()),
              const SizedBox(height: AppSpacing.xs),
              const ExcludeSemantics(child: _SuitTiles()),
            ],
          ),
        ],
      ),
    );
  }
}

/// The four suits on card-face tiles, like the declared suit at the table.
class _SuitTiles extends StatelessWidget {
  const _SuitTiles();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      children: [
        for (final suit in CardSuit.values)
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.cardFace,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: AppColors.accentNeonTube, width: 2),
            ),
            child: SuitSvgIcon(suitWire: suit.wireValue, size: 24),
          ),
      ],
    );
  }
}
