import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/game/presentation/flame/components/procedural_card_component.dart';
import 'package:street_bridge/features/game/presentation/flame/table_assets.dart';
import 'package:street_bridge/features/game/presentation/flame/table_layout_metrics.dart';

/// Center discard pile displaying subtle layered under-cards, the crisp top
/// procedural card, and a compact declared-suit indicator only when a Jack
/// overrides the active suit.
final class DiscardPileComponent extends PositionComponent {
  DiscardPileComponent({
    required this.assets,
    required TableLayoutMetrics metrics,
  }) : _cardSize = metrics.discardCardSize.clone(),
       _suitPillOffset = metrics.suitPillPos - metrics.discardPos,
       _isPhone = metrics.isPhone,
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
  Vector2 _suitPillOffset;
  bool _isPhone;
  PlayingCard? _topCard;
  CardSuit? _activeSuit;
  CardRank? _topRank;
  bool _isVisible = false;
  ProceduralCardComponent? _topCardComponent;
  String _jackSuitLabel = '';

  static final Paint _underCardPaint = Paint()..color = const Color(0xFFDDE3EB);
  static final Paint _underCardBorder = Paint()
    ..color = AppColors.cardBorderDefault
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6;
  static final Paint _pillBgPaint = Paint()..color = AppColors.surfaceHud;
  static final Paint _pillBorderJack = Paint()
    ..color = AppColors.accentNeonTube
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0;

  final TextPaint _suitTextPaint = TextPaint(
    style: const TextStyle(
      fontFamily: 'Science Gothic',
      fontWeight: FontWeight.w600,
      fontSize: 12,
      letterSpacing: 0.8,
      color: AppColors.accentTextCyan,
      height: 1,
    ),
  );

  late RRect _underCardRect;
  late RRect _suitPillRect;
  late Vector2 _suitPillCenter;

  void _rebuildCachedShapes() {
    final scale = _cardSize.x / 120.0;
    _underCardRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, _cardSize.x, _cardSize.y),
      Radius.circular(8.0 * scale),
    );
    final pillW = _isPhone ? 96.0 : 112.0;
    const pillH = 24.0;
    final pillCenterX = _cardSize.x * 0.5 + _suitPillOffset.x;
    final pillCenterY = _cardSize.y * 0.5 + _suitPillOffset.y;
    _suitPillRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(pillCenterX, pillCenterY),
        width: pillW,
        height: pillH,
      ),
      const Radius.circular(4),
    );
    _suitPillCenter = Vector2(pillCenterX, pillCenterY);
  }

  void updateLayout(TableLayoutMetrics metrics) {
    position.setFrom(metrics.discardPos);
    _cardSize = metrics.discardCardSize.clone();
    _suitPillOffset = metrics.suitPillPos - metrics.discardPos;
    _isPhone = metrics.isPhone;
    size.setFrom(_cardSize);
    _rebuildCachedShapes();
    _topCardComponent?.position.setValues(_cardSize.x * 0.5, _cardSize.y * 0.5);
    _topCardComponent?.updateVisuals(
      playable: false,
      selected: false,
      dimmed: false,
      badge: null,
      newSize: _cardSize,
    );
  }

  void updateDiscardState({
    required PlayingCard? topCard,
    required CardSuit? activeSuit,
    required CardRank? topRank,
    required int consecutiveSameRankCount,
    required bool visible,
  }) {
    _isVisible = visible;
    _activeSuit = activeSuit;
    _topRank = topRank;

    // Only show a declared-suit pill when a Jack is on top so regular cards
    // remain visually uncluttered (their suit & rank are already on the card).
    _jackSuitLabel = (_topRank == CardRank.jack && _activeSuit != null)
        ? _activeSuit!.wireValue.toUpperCase()
        : '';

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

    if (_jackSuitLabel.isNotEmpty) {
      canvas
        ..drawRRect(_suitPillRect, _pillBgPaint)
        ..drawRRect(_suitPillRect, _pillBorderJack);
      _suitTextPaint.render(
        canvas,
        _jackSuitLabel,
        _suitPillCenter,
        anchor: Anchor.center,
      );
    }
  }
}
