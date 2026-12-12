import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/features/game/presentation/flame/table_assets.dart';
import 'package:street_bridge/features/game/presentation/flame/table_layout_metrics.dart';

/// Renders the Midnight Club room background (`game_room_bg.jpg`) and switches
/// smoothly between `table_empty`, `table_2_players`, `table_3_players`, and
/// `table_4_players` artwork centered inside the responsive viewport.
final class TableBackgroundComponent extends Component {
  TableBackgroundComponent({
    required this.assets,
    required TableLayoutMetrics metrics,
  }) : super(priority: 0) {
    _metrics = metrics;
    _recomputeGeometry();
  }

  final TableAssets assets;
  late TableLayoutMetrics _metrics;
  int _playerCount = 0;

  static final Paint _fallbackRoomPaint = Paint()
    ..color = const Color(0xFF0C1421);
  static final Paint _fallbackFeltPaint = Paint()
    ..color = const Color(0xFF15385A);
  static final Paint _fallbackRimPaint = Paint()
    ..color = const Color(0xFF5C3A21)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 10;
  static final Paint _vignettePaint = Paint()..color = const Color(0x33060B16);

  /// Normalized vertical position of the wall-to-floor baseboard in `game_room_bg.jpg`.
  static const double _roomBaseboardNormY = 0.396;

  late Rect _viewportRect;
  late Rect _fallbackOval;
  final Vector2 _bgPos = Vector2.zero();
  final Vector2 _bgSize = Vector2.zero();
  final Vector2 _tablePos = Vector2.zero();
  final Vector2 _tableSize = Vector2.zero();

  void updateLayout(TableLayoutMetrics metrics) {
    _metrics = metrics;
    _recomputeGeometry();
  }

  void setPlayerCount(int count) {
    if (_playerCount == count) return;
    _playerCount = count;
    _recomputeTableGeometry();
  }

  void _recomputeGeometry() {
    final vp = _metrics.viewportSize;
    _viewportRect = Rect.fromLTWH(0, 0, vp.x, vp.y);
    _fallbackOval = _metrics.feltRect;

    final bg = assets.roomBg;
    if (bg != null) {
      final src = bg.srcSize;
      // Align the room's wall-to-floor baseboard directly behind the top
      // opponent's shoulders across Phone, Tablet, and Web so the opponent
      // always looks seated near the back wall instead of floating on open tiles.
      final targetBaseboardY =
          _metrics.tableSpriteTopLeft.y + _metrics.tableSize.y * 0.30;
      final floorHeightNeeded = math.max<double>(1, vp.y - targetBaseboardY);
      final drawHForFloor = floorHeightNeeded / (1.0 - _roomBaseboardNormY);
      final scale = math.max(vp.x / src.x, drawHForFloor / src.y);
      final drawW = src.x * scale;
      final drawH = src.y * scale;
      final bgY = math.min<double>(
        targetBaseboardY - drawH * _roomBaseboardNormY,
        vp.y - drawH,
      );
      _bgPos.setValues((vp.x - drawW) * 0.5, bgY);
      _bgSize.setValues(drawW, drawH);
    }

    _recomputeTableGeometry();
  }

  void _recomputeTableGeometry() {
    _tablePos.setFrom(_metrics.tableSpriteTopLeft);
    _tableSize.setFrom(_metrics.tableSize);
  }

  @override
  void render(Canvas canvas) {
    canvas.drawRect(_viewportRect, _fallbackRoomPaint);
    assets.roomBg?.render(canvas, position: _bgPos, size: _bgSize);
    canvas.drawRect(_viewportRect, _vignettePaint);

    final tableSprite = assets.tableForPlayerCount(_playerCount);
    if (tableSprite != null) {
      tableSprite.render(canvas, position: _tablePos, size: _tableSize);
    } else {
      canvas
        ..drawOval(_fallbackOval, _fallbackFeltPaint)
        ..drawOval(_fallbackOval, _fallbackRimPaint);
    }
  }
}
