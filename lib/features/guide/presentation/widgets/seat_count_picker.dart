import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/theme/pixel_notched_border.dart';
import 'package:street_bridge/features/game/domain/rules/deck_rules.dart';
import 'package:street_bridge/features/guide/presentation/widgets/guide_figure.dart';

/// Switches the examples of the 7 and ace chapters between table sizes.
class SeatCountPicker extends StatelessWidget {
  const SeatCountPicker({
    required this.idPrefix,
    required this.seatCount,
    required this.onChanged,
    super.key,
  });

  /// The picker appears in several chapters, so identifiers are
  /// `<idPrefix>_players_<count>`.
  final String idPrefix;
  final int seatCount;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.spaceBetween,
      children: [
        GuideCaption('guide.seat_picker'.tr()),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var count = minPlayers; count <= maxPlayers; count += 1)
              Padding(
                padding: EdgeInsets.only(
                  left: count == minPlayers ? 0 : AppSpacing.xs,
                ),
                child: _SeatCountOption(
                  id: '${idPrefix}_players_$count',
                  count: count,
                  isSelected: count == seatCount,
                  onTap: () => onChanged(count),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _SeatCountOption extends StatelessWidget {
  const _SeatCountOption({
    required this.id,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  final String id;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: id,
      button: true,
      inMutuallyExclusiveGroup: true,
      selected: isSelected,
      label: '$count',
      onTap: onTap,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          key: ValueKey<String>(id),
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            width: 48,
            height: 44,
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              color: isSelected
                  ? AppColors.surfaceButtonHover
                  : AppColors.surfaceButton,
              shape: PixelNotchedBorder(
                borderColor: isSelected
                    ? AppColors.accentNeonCyan
                    : AppColors.borderButton,
                strokeWidth: AppSpacing.pixelStrokeSm,
                notchSize: AppSpacing.pixelNotchSm,
              ),
            ),
            child: Text(
              '$count',
              textScaler: TextScaler.noScaling,
              style: AppTypography.gameButton(
                fontSize: 17,
                color: isSelected ? AppColors.textLight : AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
