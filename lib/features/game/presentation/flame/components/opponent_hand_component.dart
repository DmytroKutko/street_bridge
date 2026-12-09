import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/features/game/presentation/flame/table_assets.dart';
import 'package:street_bridge/features/game/presentation/flame/table_layout_metrics.dart';

/// Renders an opponent's neatly fanned `card_back.png` hand at Top, Left, or
/// Right around the table, with a subtle neon halo when that opponent is active.
final class OpponentHandComponent extends PositionComponent {
  OpponentHandComponent({
    required this.slot,
    required this.assets,
    required TableLayoutMetrics metrics,
  }) : _cardSize = metrics.opponentCardSize.clone(),
       super(
         position: metrics.anchorForOpponentSlot(slot).clone(),
         anchor: Anchor.center,
         priority: 12,
       ) {
    _rebuildCachedShapes();
  }

  final OpponentSlot slot;
  final TableAssets assets;
  Vector2 _cardSize;
  int _cardCount = 0;
  bool _isActiveTurn = false;
  bool _isVisible = false;

  static final Paint _activeHaloPaint = Paint()
    ..color = const Color(0x5538BDF8)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
  static final Paint _fallbackBackPaint = Paint()..color = AppColors.surfaceHud;
  static final Paint _fallbackBorderPaint = Paint()
    ..color = AppColors.borderHud
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.4;

  late RRect _cardBackRRect;
  final Vector2 _cardDrawPos = Vector2.zero();

  void _rebuildCachedShapes() {
    _cardBackRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        -_cardSize.x * 0.5,
        -_cardSize.y * 0.5,
        _cardSize.x,
        _cardSize.y,
      ),
      const Radius.circular(4),
    );
    _cardDrawPos.setValues(-_cardSize.x * 0.5, -_cardSize.y * 0.5);
  }

  void updateLayout(TableLayoutMetrics metrics) {
    position.setFrom(metrics.anchorForOpponentSlot(slot));
    _cardSize = metrics.opponentCardSize.clone();
    _rebuildCachedShapes();
  }

  void updateOpponentState({
    required int cardCount,
    required bool isActiveTurn,
    required bool visible,
  }) {
    _cardCount = cardCount;
    _isActiveTurn = isActiveTurn;
    _isVisible = visible;
  }

  double get _baseOrientationAngle => switch (slot) {
    OpponentSlot.top => 0.0,
    OpponentSlot.left => math.pi * 0.12,
    OpponentSlot.right => -math.pi * 0.12,
  };

  @override
  void render(Canvas canvas) {
    if (!_isVisible || _cardCount <= 0) return;

    final visibleCards = _cardCount.clamp(1, 9);
    if (_isActiveTurn) {
      canvas.drawCircle(Offset.zero, _cardSize.x * 1.1, _activeHaloPaint);
    }

    canvas
      ..save()
      ..rotate(_baseOrientationAngle);

    final spread = math.min(visibleCards * 11.0, 78);
    final maxFanAngle = math.min(0.42, visibleCards * 0.065);
    final sprite = assets.cardBack;

    for (var i = 0; i < visibleCards; i += 1) {
      final t = visibleCards == 1 ? 0.5 : i / (visibleCards - 1);
      final centered = (t - 0.5) * 2.0; // -1 .. +1
      final x = centered * (spread * 0.5);
      final y = (centered * centered) * 4.5;
      final rot = centered * maxFanAngle * 0.5;

      canvas
        ..save()
        ..translate(x, y)
        ..rotate(rot);
      if (sprite != null) {
        sprite.render(canvas, position: _cardDrawPos, size: _cardSize);
      } else {
        canvas
          ..drawRRect(_cardBackRRect, _fallbackBackPaint)
          ..drawRRect(_cardBackRRect, _fallbackBorderPaint);
      }
      canvas.restore();
    }

    canvas.restore();
  }
}
