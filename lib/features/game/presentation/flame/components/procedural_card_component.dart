import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame_svg/flame_svg.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/game/presentation/flame/components/procedural_card_paints.dart';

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
    _basePosition.setFrom(position);
    _startPosition.setFrom(position);
    _targetPosition.setFrom(position);
    _startAngle = angle;
    _targetAngle = angle;
    _rebuildGeometryCache();
  }

  static const double _animDuration = 0.18;

  final PlayingCard card;
  final Svg? suitSvg;
  final bool isInteractive;
  final void Function(PlayingCard card)? onCardTapped;

  bool isPlayable;
  bool isSelected;
  bool isDimmed;
  int? orderBadge;
  bool _isHovered = false;
  final Vector2 _basePosition = Vector2.zero();
  final Vector2 _startPosition = Vector2.zero();
  final Vector2 _targetPosition = Vector2.zero();
  double _startAngle = 0;
  double _targetAngle = 0;
  double _animElapsed = _animDuration;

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
    final rankFontSize = (card.rank == CardRank.ten ? 20.5 : 23.5) * scale;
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
    _badgeRadius = 11.0 * badgeScale;
    _badgeCenter = Offset(size.x * 0.5, -_badgeRadius * 0.55);
    _badgeTextPaint = TextPaint(
      style: TextStyle(
        fontFamily: 'JetBrains Mono',
        fontWeight: FontWeight.w700,
        fontSize: 12.0 * badgeScale,
        color: AppColors.bgRoomDeep,
        height: 1,
      ),
    );

    _cornerRankPos = Vector2(6.5 * scale, 5.0 * scale);
    _cornerSuitSize = Vector2.all(16.0 * scale);
    _cornerSuitPos = Vector2(6.5 * scale, rankFontSize + 6.5 * scale);
    _centerSuitSize = Vector2.all(44.0 * scale);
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
    if (!playable || dimmed) {
      _isHovered = false;
    }
    if (newSize != null && (newSize.x != size.x || newSize.y != size.y)) {
      size.setFrom(newSize);
      _rebuildGeometryCache();
    }
  }

  /// Clears any transient mouse hover state (e.g. when hand cards reflow).
  void clearHover() {
    _isHovered = false;
  }

  /// Smoothly animates this card to its target fan slot (`180ms`, `Curves.easeOutCubic`)
  /// using deterministic zero-allocation interpolation so rapid hand updates
  /// always converge to exact uniform fan spacing with zero drift.
  void animateToSlot(
    Vector2 targetPosition,
    double targetAngle, {
    bool instant = false,
  }) {
    _basePosition.setFrom(targetPosition);
    final hoverOffset =
        (_isHovered && isInteractive && isPlayable && !isSelected) ? -8.0 : 0.0;
    final nextTargetX = _basePosition.x;
    final nextTargetY = _basePosition.y + hoverOffset;

    if (instant) {
      position.setValues(nextTargetX, nextTargetY);
      angle = targetAngle;
      _startPosition.setValues(nextTargetX, nextTargetY);
      _targetPosition.setValues(nextTargetX, nextTargetY);
      _startAngle = targetAngle;
      _targetAngle = targetAngle;
      _animElapsed = _animDuration;
      return;
    }

    if ((_targetPosition.x - nextTargetX).abs() < 0.01 &&
        (_targetPosition.y - nextTargetY).abs() < 0.01 &&
        (_targetAngle - targetAngle).abs() < 0.0005) {
      return;
    }

    _startPosition.setFrom(position);
    _targetPosition.setValues(nextTargetX, nextTargetY);
    _startAngle = angle;
    _targetAngle = targetAngle;
    _animElapsed = 0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_animElapsed < _animDuration) {
      _animElapsed = math.min(_animElapsed + dt, _animDuration);
      final t = Curves.easeOutCubic.transform(_animElapsed / _animDuration);
      position.setValues(
        _startPosition.x + (_targetPosition.x - _startPosition.x) * t,
        _startPosition.y + (_targetPosition.y - _startPosition.y) * t,
      );
      angle = _startAngle + (_targetAngle - _startAngle) * t;
    } else if (position.x != _targetPosition.x ||
        position.y != _targetPosition.y ||
        angle != _targetAngle) {
      position.setFrom(_targetPosition);
      angle = _targetAngle;
    }
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (!isInteractive) return;
    onCardTapped?.call(card);
    event.handled = true;
  }

  @override
  void onHoverEnter() {
    if (!isInteractive) return;
    _isHovered = true;
    animateToSlot(_basePosition, _targetAngle);
  }

  @override
  void onHoverExit() {
    if (!isInteractive) return;
    _isHovered = false;
    animateToSlot(_basePosition, _targetAngle);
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
