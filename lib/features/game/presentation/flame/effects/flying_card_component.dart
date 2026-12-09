import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame_svg/flame_svg.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';

/// Smoothly animated card gliding along a quadratic arc (`Curves.easeOutCubic`)
/// with rotation & scale interpolation and zero per-frame allocations.
final class FlyingCardComponent extends PositionComponent {
  FlyingCardComponent({
    required Vector2 from,
    required Vector2 to,
    required Vector2 cardSize,
    this.card,
    this.cardBackSprite,
    this.suitSvg,
    this.durationSeconds = 0.28,
    this.arcHeight = 36.0,
    this.startAngle = -0.14,
    this.endAngle = 0.04,
    this.startScale = 0.78,
    this.endScale = 1.0,
    this.onArrived,
  }) : _from = from.clone(),
       _to = to.clone(),
       _control = Vector2(
         (from.x + to.x) * 0.5,
         math.min(from.y, to.y) - arcHeight,
       ),
       super(
         position: from.clone(),
         size: cardSize.clone(),
         angle: startAngle,
         anchor: Anchor.center,
         priority: 80,
       ) {
    scale.setValues(startScale, startScale);
    _rebuildCachedGeometry();
  }

  final PlayingCard? card;
  final Sprite? cardBackSprite;
  final Svg? suitSvg;
  final double durationSeconds;
  final double arcHeight;
  final double startAngle;
  final double endAngle;
  final double startScale;
  final double endScale;
  final VoidCallback? onArrived;

  final Vector2 _from;
  final Vector2 _to;
  final Vector2 _control;
  double _elapsed = 0;

  static final Paint _facePaint = Paint()..color = AppColors.cardFace;
  static final Paint _borderPaint = Paint()
    ..color = AppColors.accentNeonCyan
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0;
  static final Paint _backFallbackPaint = Paint()..color = AppColors.surfaceHud;
  static final Paint _shadowPaint = Paint()
    ..color = const Color(0x66060B16)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);

  late RRect _cardRRect;
  late TextPaint _rankPaint;
  late Vector2 _cornerRankPos;
  late Vector2 _centerSuitPos;
  late Vector2 _centerSuitSize;
  final Vector2 _zero = Vector2.zero();

  void _rebuildCachedGeometry() {
    final s = size.x / 120.0;
    _cardRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.x, size.y),
      Radius.circular(8.0 * s),
    );
    final c = card;
    final isRed =
        c != null && (c.suit == CardSuit.hearts || c.suit == CardSuit.diamonds);
    _rankPaint = TextPaint(
      style: TextStyle(
        fontFamily: 'Roboto',
        fontWeight: FontWeight.w700,
        fontSize: 20.0 * s,
        color: isRed ? AppColors.cardSuitRed : AppColors.cardSuitBlack,
        height: 1,
      ),
    );
    _cornerRankPos = Vector2(7.0 * s, 6.0 * s);
    _centerSuitSize = Vector2.all(42.0 * s);
    _centerSuitPos = Vector2(
      (size.x - _centerSuitSize.x) * 0.5,
      (size.y - _centerSuitSize.y) * 0.5,
    );
  }

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
    final rawT = (_elapsed / durationSeconds).clamp(0.0, 1.0);
    final t = Curves.easeOutCubic.transform(rawT);
    final inv = 1.0 - t;

    // Quadratic Bezier interpolation: B(t) = (1-t)^2 P0 + 2(1-t)t P1 + t^2 P2.
    final x = inv * inv * _from.x + 2 * inv * t * _control.x + t * t * _to.x;
    final y = inv * inv * _from.y + 2 * inv * t * _control.y + t * t * _to.y;
    position.setValues(x, y);
    angle = startAngle + (endAngle - startAngle) * t;
    final currentScale = startScale + (endScale - startScale) * t;
    scale.setValues(currentScale, currentScale);

    if (rawT >= 1.0) {
      onArrived?.call();
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    canvas.drawRRect(_cardRRect, _shadowPaint);
    final c = card;
    if (c == null) {
      final back = cardBackSprite;
      if (back != null) {
        back.render(canvas, position: _zero, size: size);
      } else {
        canvas
          ..drawRRect(_cardRRect, _backFallbackPaint)
          ..drawRRect(_cardRRect, _borderPaint);
      }
      return;
    }

    canvas.drawRRect(_cardRRect, _facePaint);
    _rankPaint.render(canvas, c.rank.wireValue, _cornerRankPos);
    suitSvg?.renderPosition(canvas, _centerSuitPos, _centerSuitSize);
    canvas.drawRRect(_cardRRect, _borderPaint);
  }
}

/// Sleek floating neon badge (`+1`, `+2`, `+4`, `BRIDGE!`) rising and fading out.
final class FloatingDeltaBadgeComponent extends PositionComponent {
  FloatingDeltaBadgeComponent({
    required this.label,
    required Vector2 origin,
    this.accentColor = AppColors.accentNeonCyan,
    this.durationSeconds = 0.9,
  }) : _startY = origin.y,
       super(position: origin.clone(), anchor: Anchor.center, priority: 95) {
    _bgPaint = Paint()..color = AppColors.bgPanelDark;
    _borderPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    _textPaint = TextPaint(
      style: TextStyle(
        fontFamily: 'JetBrains Mono',
        fontWeight: FontWeight.w700,
        fontSize: 15,
        color: accentColor,
        height: 1,
      ),
    );
    final width = math.max<double>(54, label.length * 11.5 + 22);
    _pillRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: width, height: 28),
      const Radius.circular(6),
    );
  }

  final String label;
  final Color accentColor;
  final double durationSeconds;
  final double _startY;

  late final Paint _bgPaint;
  late final Paint _borderPaint;
  late final TextPaint _textPaint;
  late final RRect _pillRect;
  final Vector2 _zero = Vector2.zero();
  double _elapsed = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
    final t = (_elapsed / durationSeconds).clamp(0.0, 1.0);
    final eased = Curves.easeOutCubic.transform(t);
    position.y = _startY - 34.0 * eased;
    final alpha = t < 0.65 ? 1.0 : (1.0 - (t - 0.65) / 0.35).clamp(0.0, 1.0);
    _bgPaint.color = AppColors.bgPanelDark.withValues(alpha: alpha * 0.92);
    _borderPaint.color = accentColor.withValues(alpha: alpha);
    if (t >= 1.0) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    canvas
      ..drawRRect(_pillRect, _bgPaint)
      ..drawRRect(_pillRect, _borderPaint);
    _textPaint.render(canvas, label, _zero, anchor: Anchor.center);
  }
}
