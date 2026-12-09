import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/events.dart';
import 'package:flame_svg/flame_svg.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/game/presentation/flame/components/procedural_card_paints.dart';
import 'package:street_bridge/features/game/presentation/flame/table_assets.dart';

/// Procedural 36-card Street Bridge playing card rendered in Flame with zero
/// per-frame allocations (`120 × 164` aspect ratio, warm ivory face, vector suit
/// SVGs, neon cyan playable/selected highlights, and floating order badge).
final class ProceduralCardComponent extends PositionComponent
    with TapCallbacks, HoverCallbacks {
  ProceduralCardComponent({
    required this.card,
    required Vector2 cardSize,
    this.suitSvg,
    this.isInteractive = true,
    this.isPlayable = false,
    this.isSelected = false,
    this.isDimmed = false,
    this.orderBadge,
    this.onCardTapped,
    super.position,
    super.angle,
    super.priority,
  }) : super(size: cardSize.clone(), anchor: Anchor.center) {
    _rebuildGeometryCache();
  }

  final PlayingCard card;
  final Svg? suitSvg;
  final bool isInteractive;
  final void Function(PlayingCard card)? onCardTapped;

  bool isPlayable;
  bool isSelected;
  bool isDimmed;
  int? orderBadge;
  bool _isHovered = false;
  Vector2 _basePosition = Vector2.zero();

  late RRect _cardRRect;
  late RRect _shadowRRect;
  late TextPaint _rankTextPaint;
  late TextPaint _badgeTextPaint;
  late Vector2 _cornerSuitSize;
  late Vector2 _centerSuitSize;
  late Vector2 _cornerSuitPos;
  late Vector2 _centerSuitPos;
  late Vector2 _cornerRankPos;
  late Offset _badgeCenter;
  late double _badgeRadius;

  bool get _isRed =>
      card.suit == CardSuit.hearts || card.suit == CardSuit.diamonds;

  void _rebuildGeometryCache() {
    final scale = size.x / 120.0;
    final radius = Radius.circular(8.0 * scale);
    _cardRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.x, size.y),
      radius,
    );
    _shadowRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 3.0 * scale, size.x, size.y),
      radius,
    );

    final inkColor = _isRed ? AppColors.cardSuitRed : AppColors.cardSuitBlack;
    final rankFontSize = (card.rank == CardRank.ten ? 18.5 : 21.0) * scale;
    _rankTextPaint = TextPaint(
      style: TextStyle(
        fontFamily: 'Roboto',
        fontWeight: FontWeight.w700,
        fontSize: rankFontSize,
        color: inkColor,
        height: 1,
      ),
    );

    final badgeScale = scale.clamp(0.75, 1.25);
    _badgeRadius = 11.5 * badgeScale;
    _badgeCenter = Offset(size.x * 0.5, -_badgeRadius * 0.55);
    _badgeTextPaint = TextPaint(
      style: TextStyle(
        fontFamily: 'JetBrains Mono',
        fontWeight: FontWeight.w700,
        fontSize: 12.5 * badgeScale,
        color: AppColors.bgRoomDeep,
        height: 1,
      ),
    );

    _cornerRankPos = Vector2(7.0 * scale, 5.5 * scale);
    _cornerSuitSize = Vector2.all(14.5 * scale);
    _cornerSuitPos = Vector2(7.0 * scale, rankFontSize + 7.5 * scale);
    _centerSuitSize = Vector2.all(46.0 * scale);
    _centerSuitPos = Vector2(
      (size.x - _centerSuitSize.x) * 0.5,
      (size.y - _centerSuitSize.y) * 0.5,
    );
  }

  /// Updates visual flags and optional card size without recreating the component.
  void updateVisuals({
    required bool playable,
    required bool selected,
    required bool dimmed,
    required int? badge,
    Vector2? newSize,
  }) {
    isPlayable = playable;
    isSelected = selected;
    isDimmed = dimmed;
    orderBadge = badge;
    if (newSize != null && (newSize.x != size.x || newSize.y != size.y)) {
      size.setFrom(newSize);
      _rebuildGeometryCache();
    }
  }

  /// Smoothly animates this card to its target fan slot (`180ms`, `Curves.easeOutCubic`).
  void animateToSlot(
    Vector2 targetPosition,
    double targetAngle, {
    bool instant = false,
  }) {
    _basePosition = targetPosition.clone();
    final liftedTarget = _effectiveTargetPosition();

    children.whereType<MoveToEffect>().toList().forEach(
      (e) => e.removeFromParent(),
    );
    children.whereType<RotateEffect>().toList().forEach(
      (e) => e.removeFromParent(),
    );

    if (instant) {
      position.setFrom(liftedTarget);
      angle = targetAngle;
      return;
    }

    addNow(
      MoveToEffect(
        liftedTarget,
        EffectController(duration: 0.18, curve: Curves.easeOutCubic),
      ),
    );
    addNow(
      RotateEffect.to(
        targetAngle,
        EffectController(duration: 0.18, curve: Curves.easeOutCubic),
      ),
    );
  }

  Vector2 _effectiveTargetPosition() {
    final hoverOffset = (_isHovered && isInteractive && !isSelected)
        ? -8.0
        : 0.0;
    return Vector2(_basePosition.x, _basePosition.y + hoverOffset);
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (!isInteractive) return;
    onCardTapped?.call(card);
    event.handled = true;
  }

  @override
  void onHoverEnter() {
    if (!isInteractive) return;
    _isHovered = true;
    animateToSlot(_basePosition, angle);
  }

  @override
  void onHoverExit() {
    if (!isInteractive) return;
    _isHovered = false;
    animateToSlot(_basePosition, angle);
  }

  @override
  void render(Canvas canvas) {
    if (isSelected) {
      canvas.drawRRect(_cardRRect, ProceduralCardPaints.selectedGlow);
    } else if (isPlayable) {
      canvas.drawRRect(_cardRRect, ProceduralCardPaints.playableGlow);
    } else {
      canvas.drawRRect(_shadowRRect, ProceduralCardPaints.shadow);
    }

    canvas.drawRRect(_cardRRect, ProceduralCardPaints.face);

    _rankTextPaint.render(canvas, card.rank.wireValue, _cornerRankPos);
    suitSvg?.renderPosition(canvas, _cornerSuitPos, _cornerSuitSize);
    suitSvg?.renderPosition(canvas, _centerSuitPos, _centerSuitSize);

    canvas
      ..save()
      ..translate(size.x, size.y)
      ..rotate(math.pi);
    _rankTextPaint.render(canvas, card.rank.wireValue, _cornerRankPos);
    suitSvg?.renderPosition(canvas, _cornerSuitPos, _cornerSuitSize);
    canvas.restore();

    if (isDimmed) {
      canvas.drawRRect(_cardRRect, ProceduralCardPaints.dimScrim);
    }

    final borderPaint = isSelected
        ? ProceduralCardPaints.selectedBorder
        : isPlayable
        ? ProceduralCardPaints.playableBorder
        : ProceduralCardPaints.defaultBorder;
    canvas.drawRRect(_cardRRect, borderPaint);

    final badge = orderBadge;
    if (badge != null) {
      canvas
        ..drawCircle(_badgeCenter, _badgeRadius, ProceduralCardPaints.badgeFill)
        ..drawCircle(
          _badgeCenter,
          _badgeRadius,
          ProceduralCardPaints.badgeBorder,
        );
      _badgeTextPaint.render(
        canvas,
        '$badge',
        Vector2(_badgeCenter.dx, _badgeCenter.dy),
        anchor: Anchor.center,
      );
    }
  }
}
