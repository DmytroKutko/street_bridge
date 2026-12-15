import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:street_bridge/features/game/domain/entities/multiplayer_player_view.dart';
import 'package:street_bridge/features/game/presentation/flame/table_layout_metrics.dart';
import 'package:street_bridge/features/game/presentation/widgets/player_score_pill.dart';

/// Every opponent's [PlayerScorePill], each right above its seated character.
class OpponentPills extends StatelessWidget {
  const OpponentPills({
    required this.mpView,
    required this.presentUserIds,
    required this.metrics,
    super.key,
  });

  final MultiplayerPlayerView mpView;
  final Set<String> presentUserIds;
  final TableLayoutMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final view = mpView.view;
    final slots = computeOpponentSlots(view.players, view.viewerSeatIndex);

    return IgnorePointer(
      child: CustomMultiChildLayout(
        delegate: OpponentPillsLayout(metrics),
        children: [
          for (final seat in view.players)
            if (slots[seat.seatIndex] case final slot?)
              LayoutId(
                id: slot,
                child: PlayerScorePill(
                  displayName: seat.displayName,
                  cardCount: seat.cardCount,
                  matchScore: view.matchScores[seat.seatIndex] ?? 0,
                  tableLosses: view.tableLosses[seat.seatIndex] ?? 0,
                  isActiveTurn: view.activeSeatIndex == seat.seatIndex,
                  // Bots never join Presence, yet are always connected.
                  isConnected:
                      seat.isBot ||
                      presentUserIds.isEmpty ||
                      presentUserIds.contains(seat.userId),
                  isBot: seat.isBot,
                  compact: metrics.isPhone,
                ),
              ),
        ],
      ),
    );
  }
}

/// Centers each pill on its character's head, using the pills' real sizes.
///
/// A side pill too wide for that slides outwards, away from the top opponent,
/// while staying inside the viewport; only a name that still does not fit is
/// ellipsized.
class OpponentPillsLayout extends MultiChildLayoutDelegate {
  OpponentPillsLayout(this.metrics);

  final TableLayoutMetrics metrics;

  static const double _margin = 8;
  static const double _gap = 6;

  /// How far past the middle of its head a side pill must always reach.
  static const double _headOverlap = 4;

  @override
  void performLayout(Size size) {
    final axisX = metrics.viewportSize.x / 2;
    final headDistance = metrics.opponentSideHeadDistance;
    var innerLimit = metrics.opponentSidePillInnerInset;

    if (hasChild(OpponentSlot.top)) {
      final maxWidth = metrics.opponentPillsShareRow
          ? 2 * (headDistance - _headOverlap - _gap)
          : size.width - 2 * _margin;
      final pill = layoutChild(
        OpponentSlot.top,
        BoxConstraints(maxWidth: math.max(0, maxWidth)),
      );
      positionChild(
        OpponentSlot.top,
        Offset(
          axisX - pill.width / 2,
          math.max(_margin, metrics.opponentTopPillBottomY - pill.height),
        ),
      );
      if (metrics.opponentPillsShareRow) {
        innerLimit = math.max(innerLimit, pill.width / 2 + _gap);
      }
    }

    // Distances from the table axis, so both sides mirror each other.
    final outerLimit = math.min(axisX, size.width - axisX) - _margin;
    for (final slot in const [OpponentSlot.left, OpponentSlot.right]) {
      if (!hasChild(slot)) continue;
      final pill = layoutChild(
        slot,
        BoxConstraints(maxWidth: math.max(0, outerLimit - innerLimit)),
      );
      final inner = math.max(
        innerLimit,
        math.min(headDistance - pill.width / 2, outerLimit - pill.width),
      );
      positionChild(
        slot,
        Offset(
          slot == OpponentSlot.left
              ? axisX - inner - pill.width
              : axisX + inner,
          math.max(_margin, metrics.opponentSidePillBottomY - pill.height),
        ),
      );
    }
  }

  @override
  bool shouldRelayout(OpponentPillsLayout oldDelegate) =>
      oldDelegate.metrics != metrics;
}
