import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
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

  static final Paint _fallbackRoomPaint = Paint()..color = AppColors.bgRoomDeep;
  static final Paint _fallbackFeltPaint = Paint()
    ..color = const Color(0xFF15385A);
  static final Paint _fallbackRimPaint = Paint()
    ..color = const Color(0xFF5C3A21)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 10;
  static final Paint _vignettePaint = Paint()..color = const Color(0x33060B16);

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
    _fallbackOval = Rect.fromCenter(
      center: Offset(_metrics.tableCenter.x, _metrics.tableCenter.y),
      width: _metrics.tableSize.x * 0.78,
      height: _metrics.tableSize.y * 0.72,
    );

    final bg = assets.roomBg;
    if (bg != null) {
      final src = bg.srcSize;
      final scale = math.max(vp.x / src.x, vp.y / src.y);
      final drawW = src.x * scale;
      final drawH = src.y * scale;
      _bgPos.setValues((vp.x - drawW) * 0.5, (vp.y - drawH) * 0.5);
      _bgSize.setValues(drawW, drawH);
    }

    _recomputeTableGeometry();
  }

  void _recomputeTableGeometry() {
    final tableSprite = assets.tableForPlayerCount(_playerCount);
    if (tableSprite != null) {
      final src = tableSprite.srcSize;
      final aspect = src.x / math.max(1.0, src.y);
      final targetW = _metrics.tableSize.x;
      final targetH = targetW / aspect;
      _tablePos.setValues(
        _metrics.tableCenter.x - targetW * 0.5,
        _metrics.tableCenter.y - targetH * 0.5,
      );
      _tableSize.setValues(targetW, targetH);
    }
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
