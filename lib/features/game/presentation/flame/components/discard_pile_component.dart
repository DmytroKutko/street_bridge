import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/features/game/domain/rules/game_rules.dart';
import 'package:street_bridge/features/game/presentation/flame/components/procedural_card_component.dart';
import 'package:street_bridge/features/game/presentation/flame/table_assets.dart';
import 'package:street_bridge/features/game/presentation/flame/table_layout_metrics.dart';

/// Center discard pile displaying subtle layered under-cards, the crisp top
/// procedural card, active suit/rank neon pill, and `×2`/`×3`/`BRIDGE!` badge.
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
  CardSuit? _activeSuit;
  CardRank? _topRank;
  int _consecutiveCount = 0;
  bool _isVisible = false;
  ProceduralCardComponent? _topCardComponent;
  String _suitPillText = '';
  String _chainBadgeText = '';

  static final Paint _underCardPaint = Paint()..color = const Color(0xFFDDE3EB);
  static final Paint _underCardBorder = Paint()
    ..color = AppColors.cardBorderDefault
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6;
  static final Paint _pillBgPaint = Paint()..color = AppColors.surfaceHud;
  static final Paint _pillBorderCyan = Paint()
    ..color = AppColors.accentNeonCyan
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.8;
  static final Paint _pillBorderJack = Paint()
    ..color = AppColors.accentNeonTube
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.4;
  static final Paint _chainBgPaint = Paint()..color = AppColors.bgPanelDark;
  static final Paint _chainBorderPaint = Paint()
    ..color = AppColors.statusWarning
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.8;

  final TextPaint _suitTextPaint = TextPaint(
    style: const TextStyle(
      fontFamily: 'Science Gothic',
      fontWeight: FontWeight.w600,
      fontSize: 12.5,
      letterSpacing: 0.8,
      color: AppColors.accentTextCyan,
      height: 1,
    ),
  );
  final TextPaint _chainTextPaint = TextPaint(
    style: const TextStyle(
      fontFamily: 'JetBrains Mono',
      fontWeight: FontWeight.w700,
      fontSize: 12,
      color: AppColors.statusWarning,
      height: 1,
    ),
  );

  late RRect _underCardRect;
  late RRect _suitPillRect;
  late Vector2 _suitPillCenter;
  late RRect _chainBadgeRect;
  late Vector2 _chainBadgeCenter;

  void _rebuildCachedShapes() {
    final scale = _cardSize.x / 120.0;
    _underCardRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, _cardSize.x, _cardSize.y),
      Radius.circular(8.0 * scale),
    );
    const pillW = 148.0;
    const pillH = 26.0;
    final pillY = _cardSize.y + 12.0;
    final pillX = (_cardSize.x - pillW) * 0.5;
    _suitPillRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(pillX, pillY, pillW, pillH),
      const Radius.circular(4),
    );
    _suitPillCenter = Vector2(_cardSize.x * 0.5, pillY + pillH * 0.5);

    const chainW = 68.0;
    const chainH = 22.0;
    final chainX = (_cardSize.x - chainW) * 0.5;
    _chainBadgeRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(chainX, -28, chainW, chainH),
      const Radius.circular(4),
    );
    _chainBadgeCenter = Vector2(_cardSize.x * 0.5, -28 + chainH * 0.5);
  }

  void updateLayout(TableLayoutMetrics metrics) {
    position.setFrom(metrics.discardPos);
    _cardSize = metrics.discardCardSize.clone();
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
    _consecutiveCount = consecutiveSameRankCount;

    final suitName = activeSuit?.wireValue.toUpperCase() ?? '';
    final rankName = topRank?.wireValue ?? '';
    _suitPillText = suitName.isNotEmpty && rankName.isNotEmpty
        ? '$suitName • $rankName'
        : suitName;
    _chainBadgeText = consecutiveSameRankCount >= 4
        ? 'BRIDGE!'
        : consecutiveSameRankCount >= 2
        ? '×$consecutiveSameRankCount'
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

    if (_suitPillText.isNotEmpty) {
      final isJackDeclared = _topRank == CardRank.jack && _activeSuit != null;
      canvas
        ..drawRRect(_suitPillRect, _pillBgPaint)
        ..drawRRect(
          _suitPillRect,
          isJackDeclared ? _pillBorderJack : _pillBorderCyan,
        );
      _suitTextPaint.render(
        canvas,
        _suitPillText,
        _suitPillCenter,
        anchor: Anchor.center,
      );
    }

    if (_consecutiveCount >= 2 && _chainBadgeText.isNotEmpty) {
      canvas
        ..drawRRect(_chainBadgeRect, _chainBgPaint)
        ..drawRRect(_chainBadgeRect, _chainBorderPaint);
      _chainTextPaint.render(
        canvas,
        _chainBadgeText,
        _chainBadgeCenter,
        anchor: Anchor.center,
      );
    }
  }
}
