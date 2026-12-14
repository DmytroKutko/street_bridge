import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/game/presentation/flame/table_layout_metrics.dart';
import 'package:street_bridge/features/game/presentation/widgets/declared_suit_badge.dart';
import 'package:street_bridge/features/game/presentation/widgets/last_move_panel.dart';

/// Flutter layer over the Flame discard pile: the tap target on the top card,
/// the declared-suit badge under a Jack, and the non-blocking «Last move»
/// panel above the pile.
///
/// Everything except the tap target ignores pointers, and the panel sits
/// above the pile, so the hand, the draw deck and the action buttons stay
/// reachable while it is open.
class DiscardPileOverlay extends StatelessWidget {
  const DiscardPileOverlay({
    required this.metrics,
    required this.view,
    required this.lastMove,
    required this.isLastMoveVisible,
    required this.onDiscardTapped,
    required this.onLastMoveExpired,
    super.key,
  });

  final TableLayoutMetrics metrics;
  final SanitizedPlayerView view;

  /// The play that put the top discard card down, if it is known.
  final CardsPlayedEvent? lastMove;
  final bool isLastMoveVisible;
  final VoidCallback onDiscardTapped;
  final VoidCallback onLastMoveExpired;

  @override
  Widget build(BuildContext context) {
    if (view.topDiscardCard == null) return const SizedBox.shrink();

    final cardSize = metrics.discardCardSize;
    final discardRect = Rect.fromCenter(
      center: Offset(metrics.discardPos.x, metrics.discardPos.y),
      width: cardSize.x,
      height: cardSize.y,
    );
    final declaredSuit = view.topRank == CardRank.jack ? view.activeSuit : null;
    final badgeSize = metrics.isPhone ? 28.0 : 34.0;

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fromRect(
          rect: discardRect,
          child: Semantics(
            identifier: 'game_discard_pile',
            button: true,
            label: 'game.discard_pile_hint'.tr(),
            child: GestureDetector(
              key: const ValueKey<String>('game_discard_pile'),
              behavior: HitTestBehavior.opaque,
              onTap: onDiscardTapped,
            ),
          ),
        ),
        if (declaredSuit != null)
          Positioned(
            left: metrics.suitPillPos.x - badgeSize / 2,
            top: metrics.suitPillPos.y - badgeSize / 2,
            child: IgnorePointer(
              child: DeclaredSuitBadge(suit: declaredSuit, size: badgeSize),
            ),
          ),
        if (isLastMoveVisible)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomSingleChildLayout(
                delegate: _AboveDiscardLayout(discardRect),
                child: LastMovePanel(
                  move: lastMove,
                  player: _seatOf(lastMove?.seatIndex),
                  isViewer: lastMove?.seatIndex == view.viewerSeatIndex,
                  onExpired: onLastMoveExpired,
                ),
              ),
            ),
          ),
      ],
    );
  }

  SanitizedSeatSummary? _seatOf(int? seatIndex) {
    if (seatIndex == null) return null;
    for (final seat in view.players) {
      if (seat.seatIndex == seatIndex) return seat;
    }
    return null;
  }
}

/// Centers the panel horizontally on the discard pile, just above it, kept
/// inside the viewport.
final class _AboveDiscardLayout extends SingleChildLayoutDelegate {
  const _AboveDiscardLayout(this.discardRect);

  final Rect discardRect;

  static const double _gap = AppSpacing.sm;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen().deflate(const EdgeInsets.all(_gap));

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final maxLeft = math.max(_gap, size.width - childSize.width - _gap);
    final left = (discardRect.center.dx - childSize.width / 2).clamp(
      _gap,
      maxLeft,
    );
    final top = math.max(_gap, discardRect.top - _gap - childSize.height);
    return Offset(left, top);
  }

  @override
  bool shouldRelayout(_AboveDiscardLayout oldDelegate) =>
      oldDelegate.discardRect != discardRect;
}
