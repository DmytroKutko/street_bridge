import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/widgets/pixel_button.dart';
import 'package:street_bridge/features/game/presentation/widgets/turn_action_bar_layouts.dart';

/// Bottom gameplay action controls (`Pass Turn`, `Clear`, `Draw`, `Play Turn`).
///
/// Phone / Portrait Tablet stack them above the lifted hand; Landscape Tablet
/// and Desktop dock one 2×2 cluster (`Clear | Draw` over `Pass | Play`) at the
/// bottom-right, sized by [clusterButtonSize] from `TableLayoutMetrics` so the
/// Flame hand is laid out around it. [hintDraw] / [hintPass] mark the
/// suggested action with a breathing [PixelButton.suggested] fill.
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
    this.hintDraw = false,
    this.hintPass = false,
    this.clusterButtonSize = const Size(200, 58),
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

  /// Suggest `Draw` (no legal turn exists in hand).
  final bool hintDraw;

  /// Suggest `Pass Turn` (already drawn and still no legal turn).
  final bool hintPass;

  /// Per-button size of the Landscape/Desktop cluster (ignored when stacked).
  final Size clusterButtonSize;

  @override
  Widget build(BuildContext context) {
    if (!isMyTurn) return const SizedBox.shrink();

    final playLabel = draftCount > 0
        ? 'game.play_turn_count'.tr(namedArgs: {'count': '$draftCount'})
        : 'game.play_turn'.tr();
    final showDraw = canDraw && !isSubmitting;

    if (useStackedLayout) {
      return TurnActionStack(
        isPhone: isPhone,
        clearBtn: draftCount > 0
            ? PixelButton(
                semanticsId: 'game_clear_draft_button',
                label: '${'game.clear'.tr()} ($draftCount)',
                height: isPhone ? 32 : 42,
                fontSize: isPhone ? 13 : 15,
                compact: isPhone,
                onPressed: isSubmitting ? null : onClearDraft,
              )
            : null,
        drawBtn: showDraw
            ? PixelButton(
                semanticsId: 'game_draw_card_button',
                label: 'game.draw'.tr(),
                height: isPhone ? 32 : 42,
                fontSize: isPhone ? 13 : 15,
                compact: isPhone,
                suggested: hintDraw,
                onPressed: onDrawCard,
              )
            : null,
        passBtn: PixelButton(
          semanticsId: 'game_pass_turn_button',
          label: 'game.pass_turn'.tr(),
          height: isPhone ? 44 : 56,
          fontSize: isPhone ? 15 : 19,
          compact: isPhone,
          expand: true,
          suggested: hintPass,
          onPressed: canPass && !isSubmitting ? onPassTurn : null,
        ),
        playBtn: PixelButton(
          semanticsId: 'game_play_turn_button',
          label: playLabel,
          variant: PixelButtonVariant.primary,
          height: isPhone ? 44 : 56,
          fontSize: isPhone ? 15 : 19,
          compact: isPhone,
          expand: true,
          isLoading: isSubmitting,
          onPressed: canCommit && !isSubmitting ? onPlayTurn : null,
        ),
      );
    }

    return TurnActionCluster(
      buttonSize: clusterButtonSize,
      clearBtn: draftCount > 0
          ? TurnActionClusterButton(
              size: clusterButtonSize,
              semanticsId: 'game_clear_draft_button',
              label: '${'game.clear'.tr()} ($draftCount)',
              onPressed: isSubmitting ? null : onClearDraft,
            )
          : null,
      drawBtn: showDraw
          ? TurnActionClusterButton(
              size: clusterButtonSize,
              semanticsId: 'game_draw_card_button',
              label: 'game.draw'.tr(),
              suggested: hintDraw,
              onPressed: onDrawCard,
            )
          : null,
      passBtn: TurnActionClusterButton(
        size: clusterButtonSize,
        semanticsId: 'game_pass_turn_button',
        label: 'game.pass_turn'.tr(),
        suggested: hintPass,
        onPressed: canPass && !isSubmitting ? onPassTurn : null,
      ),
      playBtn: TurnActionClusterButton(
        size: clusterButtonSize,
        semanticsId: 'game_play_turn_button',
        label: playLabel,
        variant: PixelButtonVariant.primary,
        isLoading: isSubmitting,
        onPressed: canCommit && !isSubmitting ? onPlayTurn : null,
      ),
    );
  }
}
