import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/responsive/responsive_layout.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/features/game/domain/rules/legal_turn_finder.dart';
import 'package:street_bridge/features/game/presentation/bloc/game_state.dart';
import 'package:street_bridge/features/game/presentation/flame/table_layout_metrics.dart';
import 'package:street_bridge/features/game/presentation/widgets/active_match_hud_sections.dart';
import 'package:street_bridge/features/game/presentation/widgets/discard_pile_overlay.dart';
import 'package:street_bridge/features/game/presentation/widgets/player_score_pill.dart';
import 'package:street_bridge/features/game/presentation/widgets/turn_action_bar.dart';

/// Non-blocking Midnight Club Flutter HUD rendered above the interactive Flame canvas.
class ActiveMatchHud extends StatelessWidget {
  const ActiveMatchHud({
    required this.gameState,
    required this.sfxEnabled,
    required this.onToggleSfx,
    required this.onLeaveConfirmed,
    required this.onPlayTurn,
    required this.onClearDraft,
    required this.onDrawCard,
    required this.onPassTurn,
    required this.onDiscardTapped,
    required this.onLastMoveExpired,
    super.key,
  });

  final GameState gameState;
  final bool sfxEnabled;
  final VoidCallback onToggleSfx;
  final VoidCallback onLeaveConfirmed;
  final VoidCallback onPlayTurn;
  final VoidCallback onClearDraft;
  final VoidCallback onDrawCard;
  final VoidCallback onPassTurn;
  final VoidCallback onDiscardTapped;
  final VoidCallback onLastMoveExpired;

  @override
  Widget build(BuildContext context) {
    final mpView = gameState.playerView;
    if (mpView == null) return const SizedBox.shrink();

    final view = mpView.view;
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    final isPhone = formFactorForWidth(size.width).isPhone;
    final metrics = TableLayoutMetrics.compute(
      Vector2(size.width, size.height),
    );
    final selfSeat = mpView.viewerSeat;
    final activeSeat = view.activeSeatIndex != null
        ? mpView.seatByIndex(view.activeSeatIndex!)
        : null;
    final turnLabel = gameState.isMyTurn
        ? 'game.your_turn'.tr()
        : activeSeat != null
        ? 'game.waiting_turn'.tr(namedArgs: {'player': activeSeat.displayName})
        : null;

    final slots = computeOpponentSlots(view.players, view.viewerSeatIndex);
    // Only search the hand while Draw / Pass is actually on offer this turn.
    final offersDrawOrPass = gameState.canDraw || gameState.canPass;
    final noLegalTurn = offersDrawOrPass && !hasAnyLegalTurn(view);
    final actionBarBottom = math.max<double>(
      metrics.actionBarBottomOffset,
      padding.bottom + 10,
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        for (final seat in view.players)
          if (slots.containsKey(seat.seatIndex))
            PositionedOpponentPill(
              slot: slots[seat.seatIndex]!,
              seat: seat,
              mpView: mpView,
              presentUserIds: gameState.presentUserIds,
              metrics: metrics,
            ),
        DiscardPileOverlay(
          metrics: metrics,
          view: view,
          lastMove: gameState.lastMoveOnDiscard,
          isLastMoveVisible: gameState.isLastMoveVisible,
          onDiscardTapped: onDiscardTapped,
          onLastMoveExpired: onLastMoveExpired,
        ),
        SafeArea(
          bottom: false,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                top: AppSpacing.xs,
                left: AppSpacing.sm,
                right: AppSpacing.sm,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (selfSeat != null)
                      Expanded(
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: PlayerScorePill(
                            displayName: selfSeat.displayName,
                            cardCount: view.hand.length,
                            matchScore:
                                view.matchScores[selfSeat.seatIndex] ?? 0,
                            tableLosses:
                                view.tableLosses[selfSeat.seatIndex] ?? 0,
                            isActiveTurn: gameState.isMyTurn,
                            isConnected: !gameState.isNetworkUnstable,
                            isSelf: true,
                            compact: isPhone,
                            turnBadgeLabel: turnLabel,
                          ),
                        ),
                      )
                    else
                      const Spacer(),
                    const SizedBox(width: AppSpacing.xs),
                    HudTopControlsRow(
                      sfxEnabled: sfxEnabled,
                      isHost: mpView.isViewerHost,
                      onToggleSfx: onToggleSfx,
                      onLeaveConfirmed: onLeaveConfirmed,
                    ),
                  ],
                ),
              ),
              if (gameState.isMyTurn && view.uncoveredSixPending)
                Positioned(
                  top: isPhone ? 84 : 74,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Center(
                      child: UncoveredSixHint(
                        label: 'game.uncovered_six_hint'.tr(),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: actionBarBottom,
          child: TurnActionBar(
            isMyTurn: gameState.isMyTurn,
            isPhone: isPhone,
            useStackedLayout: metrics.useStackedActionBar,
            draftCount: gameState.draftTurn.selectedCards.length,
            canCommit: gameState.draftTurn.canCommit,
            canDraw: gameState.canDraw,
            canPass: gameState.canPass,
            hintDraw: gameState.canDraw && noLegalTurn,
            hintPass: gameState.canPass && noLegalTurn,
            clusterButtonSize: Size(
              metrics.actionClusterButtonSize.x,
              metrics.actionClusterButtonSize.y,
            ),
            isSubmitting: gameState.isSubmittingMove,
            onPlayTurn: onPlayTurn,
            onClearDraft: onClearDraft,
            onDrawCard: onDrawCard,
            onPassTurn: onPassTurn,
          ),
        ),
      ],
    );
  }
}
