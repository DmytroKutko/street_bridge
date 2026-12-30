import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/features/game/domain/rules/scoring_rules.dart';

/// Score axis from an instant win to a lost match, with its three outcomes.
class GuideScoreLine extends StatelessWidget {
  const GuideScoreLine({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ExcludeSemantics(child: _ScoreAxis()),
        const SizedBox(height: AppSpacing.md),
        _ScoreOutcome(
          color: AppColors.statusError,
          title: 'guide.limit.over'.tr(),
          body: 'guide.limit.over_body'.tr(),
        ),
        _ScoreOutcome(
          color: AppColors.accentNeonCyan,
          title: 'guide.limit.exact'.tr(),
          body: 'guide.limit.exact_body'.tr(),
        ),
        _ScoreOutcome(
          color: AppColors.statusOnline,
          title: 'guide.limit.below'.tr(),
          body: 'guide.limit.below_body'.tr(),
        ),
      ],
    );
  }
}

class _ScoreAxis extends StatelessWidget {
  const _ScoreAxis();

  @override
  Widget build(BuildContext context) {
    final label = AppTypography.mono(color: AppColors.textSecondary);
    return Column(
      children: [
        const SizedBox(
          height: 14,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: ColoredBox(color: AppColors.statusOnline)),
              _AxisTick(color: AppColors.textLight),
              Expanded(
                flex: 2,
                child: ColoredBox(color: AppColors.surfaceAvatarBg),
              ),
              _AxisTick(color: AppColors.textSecondary),
              Expanded(
                flex: 2,
                child: ColoredBox(color: AppColors.surfaceAvatarBg),
              ),
              _AxisTick(color: AppColors.accentNeonCyan),
              Expanded(child: ColoredBox(color: AppColors.statusError)),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        // Thirds put each label right under its tick.
        Row(
          children: [
            for (final value in ['−$matchScoreLimit', '0', '$matchScoreLimit'])
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: label,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _AxisTick extends StatelessWidget {
  const _AxisTick({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) =>
      SizedBox(width: 4, child: ColoredBox(color: color));
}

class _ScoreOutcome extends StatelessWidget {
  const _ScoreOutcome({
    required this.color,
    required this.title,
    required this.body,
  });

  final Color color;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.sm),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: color, width: 4)),
          ),
          child: Padding(
            padding: const EdgeInsets.only(left: AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.gameHud(color: AppColors.textLight),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(body, style: AppTypography.body()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
