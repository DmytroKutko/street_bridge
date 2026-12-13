import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/events.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/features/game/presentation/flame/table_assets.dart';
import 'package:street_bridge/features/game/presentation/flame/table_labels.dart';
import 'package:street_bridge/features/game/presentation/flame/table_layout_metrics.dart';

/// Isometric draw pile (`card_deck.png`) with live remaining count pill,
/// pulsing cyan border when drawable, and tactile tap callback.
final class DrawDeckComponent extends PositionComponent with TapCallbacks {
  DrawDeckComponent({
    required this.assets,
    required TableLayoutMetrics metrics,
    required this.labels,
    this.onDrawDeckTapped,
  }) : _isPhone = metrics.isPhone,
       super(
         position: metrics.drawDeckPos.clone(),
         size: metrics.drawDeckSize.clone(),
         anchor: Anchor.center,
         priority: 15,
       ) {
    _rebuildCachedRects();
  }

  final TableAssets assets;
  final TableLabels labels;
  final VoidCallback? onDrawDeckTapped;

  int _cardCount = 0;
  bool _isVisible = false;
  bool _isDrawable = false;
  bool _isPhone;
  double _pulseTime = 0;
  String _labelText = '0';

  final Paint _pulseGlowPaint = Paint()
    ..color = AppColors.accentNeonCyan
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.6
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
  static final Paint _pillBgPaint = Paint()..color = AppColors.surfaceHud;
  static final Paint _pillBorderPaint = Paint()
    ..color = AppColors.borderHud
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6;
  static final Paint _pillActiveBorderPaint = Paint()
    ..color = AppColors.accentNeonCyan
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0;
  static final Paint _fallbackDeckPaint = Paint()
    ..color = AppColors.surfaceAvatarBg;

  final TextPaint _countTextPaint = TextPaint(
    style: const TextStyle(
      fontFamily: 'JetBrains Mono',
      fontWeight: FontWeight.w700,
      fontSize: 12,
      color: AppColors.accentTextCyan,
      height: 1,
    ),
  );

  late RRect _deckRRect;
  late RRect _pillRRect;
  late Vector2 _pillCenter;
  final Vector2 _zeroVec = Vector2.zero();

  void _rebuildCachedRects() {
    _deckRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(-4, -4, size.x + 8, size.y + 8),
      const Radius.circular(8),
    );
    final pillW = _isPhone ? 44.0 : 84.0;
    final pillH = _isPhone ? 20.0 : 22.0;
    final pillY = size.y + (_isPhone ? 4.0 : 6.0);
    final pillX = (size.x - pillW) * 0.5;
    _pillRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(pillX, pillY, pillW, pillH),
      const Radius.circular(4),
    );
    _pillCenter = Vector2(size.x * 0.5, pillY + pillH * 0.5);
  }

  void updateLayout(TableLayoutMetrics metrics) {
    _isPhone = metrics.isPhone;
    position.setFrom(metrics.drawDeckPos);
    size.setFrom(metrics.drawDeckSize);
    _rebuildCachedRects();
    _updateLabelText();
  }

  void updateDeckState({
    required int cardCount,
    required bool visible,
    required bool drawable,
  }) {
    _cardCount = cardCount;
    _isVisible = visible;
    _isDrawable = drawable;
    _updateLabelText();
  }

  void _updateLabelText() {
    _labelText = _isPhone ? '$_cardCount' : labels.deckCards(_cardCount);
  }

  /// Gentle bounce animation on `DeckReshuffledEvent`.
  void triggerReshufflePulse() {
    children.whereType<ScaleEffect>().toList().forEach(
      (e) => e.removeFromParent(),
    );
    addNow(
      SequenceEffect([
        ScaleEffect.to(
          Vector2.all(1.12),
          EffectController(duration: 0.14, curve: Curves.easeOutCubic),
        ),
        ScaleEffect.to(
          Vector2.all(1),
          EffectController(duration: 0.2, curve: Curves.easeOutCubic),
        ),
      ]),
    );
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_isDrawable && _isVisible) {
      _pulseTime += dt * 3.4;
      final alpha = 0.45 + 0.45 * math.sin(_pulseTime);
      _pulseGlowPaint.color = AppColors.accentNeonCyan.withValues(alpha: alpha);
    }
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (!_isVisible || !_isDrawable) return;
    addNow(
      SequenceEffect([
        ScaleEffect.to(
          Vector2.all(0.92),
          EffectController(duration: 0.08, curve: Curves.easeOut),
        ),
        ScaleEffect.to(
          Vector2.all(1),
          EffectController(duration: 0.12, curve: Curves.easeOutCubic),
        ),
      ]),
    );
    onDrawDeckTapped?.call();
    event.handled = true;
  }

  @override
  void render(Canvas canvas) {
    if (!_isVisible) return;

    if (_isDrawable) {
      canvas.drawRRect(_deckRRect, _pulseGlowPaint);
    }

    final sprite = assets.cardDeck;
    if (sprite != null && _cardCount > 0) {
      sprite.render(canvas, position: _zeroVec, size: size);
    } else if (_cardCount > 0) {
      canvas.drawRRect(_deckRRect, _fallbackDeckPaint);
    }

    canvas
      ..drawRRect(_pillRRect, _pillBgPaint)
      ..drawRRect(
        _pillRRect,
        _isDrawable ? _pillActiveBorderPaint : _pillBorderPaint,
      );
    _countTextPaint.render(
      canvas,
      _labelText,
      _pillCenter,
      anchor: Anchor.center,
    );
  }
}
