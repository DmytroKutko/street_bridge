import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/core/theme/app_typography.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';

/// Bottom gameplay action controls (`Pass Turn`, `Clear`, `Draw`, `Play Turn`)
/// positioned cleanly above the lifted hand on Phone/Portrait Tablet and
/// flanking the hand on Landscape Tablet and Desktop.
class TurnActionBar extends StatelessWidget {
  const TurnActionBar({
    required this.isMyTurn,
    required this.isPhone,
    required this.useStackedLayout,
    required this.draftCount,
    required this.canCommit,
    required this.canDraw,
    required this.canPass,
    required this.isSubmitting,
    required this.onPlayTurn,
    required this.onClearDraft,
    required this.onDrawCard,
    required this.onPassTurn,
    super.key,
  });

  final bool isMyTurn;
  final bool isPhone;
  final bool useStackedLayout;
  final int draftCount;
  final bool canCommit;
  final bool canDraw;
  final bool canPass;
  final bool isSubmitting;
  final VoidCallback onPlayTurn;
  final VoidCallback onClearDraft;
  final VoidCallback onDrawCard;
  final VoidCallback onPassTurn;

  @override
  Widget build(BuildContext context) {
    if (!isMyTurn) return const SizedBox.shrink();

    final playLabel = draftCount > 0
        ? 'game.play_turn_count'.tr(namedArgs: {'count': '$draftCount'})
        : 'game.play_turn'.tr();
    final clearBtn = draftCount > 0
        ? PixelButton(
            semanticsId: 'game_clear_draft_button',
            label: '${'game.clear'.tr()} ($draftCount)',
            height: isPhone ? 32 : 42,
            fontSize: isPhone ? 13 : 15,
            compact: isPhone,
            onPressed: isSubmitting ? null : onClearDraft,
          )
        : null;
    final drawBtn = canDraw && !isSubmitting
        ? PixelButton(
            semanticsId: 'game_draw_card_button',
            label: 'game.draw'.tr(),
            height: isPhone ? 32 : 42,
            fontSize: isPhone ? 13 : 15,
            compact: isPhone,
            onPressed: onDrawCard,
          )
        : null;
    final passBtn = PixelButton(
      semanticsId: 'game_pass_turn_button',
      label: 'game.pass_turn'.tr(),
      height: isPhone ? 44 : 56,
      fontSize: isPhone ? 15 : 19,
      compact: isPhone,
      expand: useStackedLayout,
      onPressed: canPass && !isSubmitting ? onPassTurn : null,
    );
    final playBtn = PixelButton(
      semanticsId: 'game_play_turn_button',
      label: playLabel,
      variant: PixelButtonVariant.primary,
      height: isPhone ? 44 : 56,
      fontSize: isPhone ? 15 : 19,
      compact: isPhone,
      expand: useStackedLayout,
      isLoading: isSubmitting,
      onPressed: canCommit && !isSubmitting ? onPlayTurn : null,
    );

    if (useStackedLayout) {
      return Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: isPhone ? double.infinity : 540,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (clearBtn != null || drawBtn != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        clearBtn ?? const SizedBox.shrink(),
                        drawBtn ?? const SizedBox.shrink(),
                      ],
                    ),
                  ),
                Row(
                  children: [
                    Expanded(child: passBtn),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: playBtn),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (clearBtn != null) ...[
                clearBtn,
                const SizedBox(height: AppSpacing.xs),
              ],
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 184),
                child: passBtn,
              ),
            ],
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (drawBtn != null) ...[
                drawBtn,
                const SizedBox(height: AppSpacing.xs),
              ] else if (draftCount > 1) ...[
                Text(
                  'Order: 1 → $draftCount',
                  style: AppTypography.mono(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
              ],
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 184),
                child: playBtn,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
