import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';

/// Relative table position of an opponent seat clockwise from the local viewer.
enum OpponentSlot { left, top, right }

/// Maps each opponent `seatIndex` to its clockwise [OpponentSlot] around the table.
Map<int, OpponentSlot> computeOpponentSlots(
  List<SanitizedSeatSummary> players,
  int viewerSeatIndex,
) {
  final orderedSeats = [...players]
    ..sort((a, b) => a.seatIndex.compareTo(b.seatIndex));
  final viewerPos = orderedSeats.indexWhere(
    (seat) => seat.seatIndex == viewerSeatIndex,
  );
  if (viewerPos < 0 || orderedSeats.length < 2) {
    return const <int, OpponentSlot>{};
  }

  final clockwiseOpponents = <SanitizedSeatSummary>[];
  for (var offset = 1; offset < orderedSeats.length; offset += 1) {
    clockwiseOpponents.add(
      orderedSeats[(viewerPos + offset) % orderedSeats.length],
    );
  }

  final slots = switch (clockwiseOpponents.length) {
    1 => const [OpponentSlot.top],
    2 => const [OpponentSlot.left, OpponentSlot.right],
    _ => const [OpponentSlot.left, OpponentSlot.top, OpponentSlot.right],
  };

  final result = <int, OpponentSlot>{};
  for (var i = 0; i < clockwiseOpponents.length && i < slots.length; i += 1) {
    result[clockwiseOpponents[i].seatIndex] = slots[i];
  }
  return Map<int, OpponentSlot>.unmodifiable(result);
}

/// Responsive Flame canvas anchor positions and card dimensions across
/// Phone (`<600`), Tablet Portrait (`600-1024`), Tablet Landscape, and Desktop.
final class TableLayoutMetrics {
  const TableLayoutMetrics({
    required this.viewportSize,
    required this.isPhone,
    required this.isPortrait,
    required this.tableCenter,
    required this.tableSize,
    required this.drawDeckPos,
    required this.drawDeckSize,
    required this.discardPos,
    required this.discardCardSize,
    required this.handCenter,
    required this.handCardSize,
    required this.handMaxSpreadWidth,
    required this.opponentCardSize,
    required this.opponentTopAnchor,
    required this.opponentLeftAnchor,
    required this.opponentRightAnchor,
  });

  factory TableLayoutMetrics.compute(Vector2 viewportSize) {
    final w = math.max<double>(320, viewportSize.x);
    final h = math.max<double>(480, viewportSize.y);
    final isPhone = w < 600;
    final isPortrait = h > w;

    // Preserve 120:164 (~0.7317) procedural card aspect ratio everywhere.
    const cardRatio = 120 / 164;
    final handCardW = isPhone
        ? (w * 0.195).clamp(64.0, 82.0)
        : isPortrait
        ? (w * 0.125).clamp(84.0, 104.0)
        : (math.min(w, h * 1.45) * 0.088).clamp(82.0, 112.0);
    final handCardH = handCardW / cardRatio;

    final discardCardW = isPhone
        ? (handCardW * 0.96).clamp(62.0, 80.0)
        : (handCardW * 0.98).clamp(78.0, 108.0);
    final discardCardH = discardCardW / cardRatio;

    final oppCardW = isPhone ? 34.0 : 46.0;
    final oppCardH = oppCardW / cardRatio;

    final tableCenterY = isPhone
        ? h * 0.455
        : isPortrait
        ? h * 0.47
        : h * 0.49;
    final tableW = isPhone
        ? w * 0.95
        : isPortrait
        ? w * 0.88
        : math.min(w * 0.68, h * 1.08);
    final tableH = tableW * 0.68;

    final drawDeckW = isPhone ? 56.0 : 78.0;
    final drawDeckH = drawDeckW * 0.86;
    final drawDeckPos = isPhone
        ? Vector2(w * 0.31, tableCenterY + tableH * 0.16)
        : Vector2(w * 0.5 - tableW * 0.24, tableCenterY + tableH * 0.21);

    final discardPos = Vector2(w * 0.5, tableCenterY - (isPhone ? 4 : 12));

    final handCenterY = isPhone
        ? h - handCardH * 0.56 - 18
        : h - handCardH * 0.55 - 24;
    final handMaxSpread = isPhone ? w * 0.88 : math.min<double>(w * 0.48, 620);

    final opponentTop = Vector2(w * 0.5, tableCenterY - tableH * 0.48);
    final opponentLeft = Vector2(
      isPhone ? w * 0.17 : math.max<double>(96, w * 0.5 - tableW * 0.47),
      tableCenterY - (isPhone ? tableH * 0.08 : tableH * 0.04),
    );
    final opponentRight = Vector2(
      isPhone ? w * 0.83 : math.min<double>(w - 96, w * 0.5 + tableW * 0.47),
      tableCenterY - (isPhone ? tableH * 0.08 : tableH * 0.04),
    );

    return TableLayoutMetrics(
      viewportSize: Vector2(w, h),
      isPhone: isPhone,
      isPortrait: isPortrait,
      tableCenter: Vector2(w * 0.5, tableCenterY),
      tableSize: Vector2(tableW, tableH),
      drawDeckPos: drawDeckPos,
      drawDeckSize: Vector2(drawDeckW, drawDeckH),
      discardPos: discardPos,
      discardCardSize: Vector2(discardCardW, discardCardH),
      handCenter: Vector2(w * 0.5, handCenterY),
      handCardSize: Vector2(handCardW, handCardH),
      handMaxSpreadWidth: handMaxSpread,
      opponentCardSize: Vector2(oppCardW, oppCardH),
      opponentTopAnchor: opponentTop,
      opponentLeftAnchor: opponentLeft,
      opponentRightAnchor: opponentRight,
    );
  }

  final Vector2 viewportSize;
  final bool isPhone;
  final bool isPortrait;
  final Vector2 tableCenter;
  final Vector2 tableSize;
  final Vector2 drawDeckPos;
  final Vector2 drawDeckSize;
  final Vector2 discardPos;
  final Vector2 discardCardSize;
  final Vector2 handCenter;
  final Vector2 handCardSize;
  final double handMaxSpreadWidth;
  final Vector2 opponentCardSize;
  final Vector2 opponentTopAnchor;
  final Vector2 opponentLeftAnchor;
  final Vector2 opponentRightAnchor;

  Vector2 anchorForOpponentSlot(OpponentSlot slot) => switch (slot) {
    OpponentSlot.top => opponentTopAnchor,
    OpponentSlot.left => opponentLeftAnchor,
    OpponentSlot.right => opponentRightAnchor,
  };
}
