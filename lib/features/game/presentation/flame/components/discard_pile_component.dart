import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/game/presentation/flame/components/procedural_card_component.dart';
import 'package:street_bridge/features/game/presentation/flame/table_assets.dart';
import 'package:street_bridge/features/game/presentation/flame/table_layout_metrics.dart';

/// Center discard pile displaying subtle layered under-cards and the crisp top
/// procedural card. The declared-suit badge and the tap target for the last
/// move live in the Flutter `DiscardPileOverlay` above the canvas.
final class DiscardPileComponent extends PositionComponent {
  DiscardPileComponent({
    required this.assets,
    required TableLayoutMetrics metrics,
  }) : _cardSize = metrics.discardCardSize.clone(),
       super(
         position: metrics.discardPos.clone(),
         size: metrics.discardCardSize.clone(),
         anchor: Anchor.center,
         priority: 20,
       ) {
    _rebuildCachedShapes();
  }

  final TableAssets assets;
  Vector2 _cardSize;
  PlayingCard? _topCard;
  bool _isVisible = false;
  ProceduralCardComponent? _topCardComponent;

  static final Paint _underCardPaint = Paint()..color = const Color(0xFFDDE3EB);
  static final Paint _underCardBorder = Paint()
    ..color = AppColors.cardBorderDefault
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6;

  late RRect _underCardRect;

  void _rebuildCachedShapes() {
    final scale = _cardSize.x / 120.0;
    _underCardRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, _cardSize.x, _cardSize.y),
      Radius.circular(8.0 * scale),
    );
  }

  void updateLayout(TableLayoutMetrics metrics) {
    position.setFrom(metrics.discardPos);
    _cardSize = metrics.discardCardSize.clone();
    size.setFrom(_cardSize);
    _rebuildCachedShapes();
    final topCard = _topCardComponent;
    // The card eases back to its slot every frame, so the slot itself moves.
    topCard?.animateToSlot(_cardSize * 0.5, topCard.angle, instant: true);
    topCard?.updateVisuals(
      playable: false,
      selected: false,
      dimmed: false,
      badge: null,
      newSize: _cardSize,
    );
  }

  void updateDiscardState({
    required PlayingCard? topCard,
    required bool visible,
  }) {
    _isVisible = visible;

    if (_topCard != topCard) {
      _topCard = topCard;
      _topCardComponent?.removeFromParent();
      _topCardComponent = null;
      if (topCard != null) {
        final nextCard = ProceduralCardComponent(
          card: topCard,
          cardSize: _cardSize,
          suitSvg: assets.suitSvgs[topCard.suit],
          isInteractive: false,
          position: Vector2(_cardSize.x * 0.5, _cardSize.y * 0.5),
          angle: ((topCard.rank.index % 3) - 1) * 0.035,
          priority: 2,
        );
        _topCardComponent = nextCard;
        addNow(nextCard);
      }
    }
  }

  /// Subtle landing scale pop (`1.08 → 1.0`) when a played card hits the pile.
  void pulseLanding() {
    final top = _topCardComponent;
    if (top == null) return;
    top.children.whereType<ScaleEffect>().toList().forEach(
      (e) => e.removeFromParent(),
    );
    top.scale.setValues(1.08, 1.08);
    top.addNow(
      ScaleEffect.to(
        Vector2.all(1),
        EffectController(duration: 0.16, curve: Curves.easeOutCubic),
      ),
    );
  }

  @override
  void render(Canvas canvas) {
    if (!_isVisible || _topCard == null) return;

    // Subtle fanned under-cards for physical pile depth.
    canvas
      ..save()
      ..translate(-5, 3)
      ..rotate(-0.075)
      ..drawRRect(_underCardRect, _underCardPaint)
      ..drawRRect(_underCardRect, _underCardBorder)
      ..restore()
      ..save()
      ..translate(5, 2)
      ..rotate(0.06)
      ..drawRRect(_underCardRect, _underCardPaint)
      ..drawRRect(_underCardRect, _underCardBorder)
      ..restore();
  }
}
