import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/features/game/domain/rules/rules_types.dart';
import 'package:street_bridge/features/guide/domain/turn_example.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_card_row.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_figure.dart';
import 'package:street_bridge/gen/assets.gen.dart';

/// Localized name of a clockwise [seat] counted from the reader.
String guideSeatName(int seat) => switch (seat) {
  0 => 'guide.seats.you'.tr(),
  1 => 'guide.seats.neighbour'.tr(),
  _ => 'guide.seats.player'.tr(namedArgs: {'number': '${seat + 1}'}),
};

/// A move and what it does to everyone at the table.
///
/// The outcome is computed by the game's own rules ([playTurnExample]).
class GuideMoveCase extends StatelessWidget {
  const GuideMoveCase({
    required this.cards,
    required this.seatCount,
    this.title,
    this.caption,
    super.key,
  });

  final List<PlayingCard> cards;
  final int seatCount;
  final String? title;

  /// Replaces the automatic "who plays next" line.
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    final outcomes = playTurnExample(seatCount: seatCount, cards: cards);
    final next = outcomes.firstWhere((seat) => seat.playsNext).seatIndex;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null) ...[
          GuideCaption(title),
          const SizedBox(height: AppSpacing.xs),
        ],
        GuideCardRow(cards: cards, cardWidth: 60),
        const SizedBox(height: AppSpacing.sm),
        for (final outcome in outcomes) _SeatLine(outcome: outcome),
        const SizedBox(height: AppSpacing.xs),
        GuideCaption(
          caption ??
              (next == 0
                  ? 'guide.seats.again_caption'.tr()
                  : 'guide.seats.next_caption'.tr(
                      namedArgs: {'player': guideSeatName(next)},
                    )),
        ),
      ],
    );
  }
}

class _SeatLine extends StatelessWidget {
  const _SeatLine({required this.outcome});

  final SeatOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final isYou = outcome.seatIndex == 0;
    return MergeSemantics(
      child: Container(
        margin: const EdgeInsets.only(top: AppSpacing.xxs),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: outcome.playsNext
              ? AppColors.surfaceButtonHover
              : AppColors.surfaceModalRow,
          border: Border(
            left: BorderSide(
              width: 3,
              color: outcome.playsNext
                  ? AppColors.accentNeonCyan
                  : AppColors.surfaceAvatarBg,
            ),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  guideSeatName(outcome.seatIndex),
                  maxLines: 1,
                  style: AppTypography.gameHud(
                    fontSize: 14,
                    color: outcome.isSkipped
                        ? AppColors.textSecondary
                        : AppColors.textLight,
                  ),
                ),
              ),
            ),
            Flexible(
              flex: 2,
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xxs,
                children: [
                  if (outcome.drawnCards > 0)
                    _DrawnCards(count: outcome.drawnCards),
                  if (outcome.isSkipped)
                    _SeatNote(
                      'guide.seats.skips'.tr(),
                      color: AppColors.textSecondary,
                    ),
                  if (outcome.playsNext)
                    _SeatNote(
                      isYou
                          ? 'guide.seats.again'.tr()
                          : 'guide.seats.next'.tr(),
                      color: AppColors.accentNeonTube,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SeatNote extends StatelessWidget {
  const _SeatNote(this.text, {required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: AppTypography.body(fontSize: 14, color: color));
}

class _DrawnCards extends StatelessWidget {
  const _DrawnCards({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Assets.images.cardBack.image(
          width: 13,
          height: 18,
          excludeFromSemantics: true,
        ),
        const SizedBox(width: AppSpacing.xxs),
        Flexible(
          child: _SeatNote(
            'guide.seats.draws'.plural(count, name: 'count'),
            color: AppColors.statusWarning,
          ),
        ),
      ],
    );
  }
}
