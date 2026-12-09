import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/painting.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/gen/assets.gen.dart';

/// Atmospheric 60 FPS Midnight Club Flame backdrop rendered behind `MainMenuScreen`.
///
/// Displays `main_menu_bg.jpg` scaled to cover the viewport, a subtle breathing
/// neon cyan lamp vignette glow, and 18 softly drifting ambient cyan dust motes.
/// All paints, shaders, rects, color LUTs, and particle arrays are pre-allocated
/// outside `update()` and `render()`.
final class MainMenuBackdropGame extends FlameGame {
  static const int _moteCount = 18;
  static const int _alphaLutSize = 64;

  final Paint _bgPaint = Paint()..filterQuality = FilterQuality.medium;
  final Paint _vignettePaint = Paint();
  final Paint _glowPaint = Paint();
  final Paint _motePaint = Paint()..style = PaintingStyle.fill;

  final Float64List _moteX = Float64List(_moteCount);
  final Float64List _moteY = Float64List(_moteCount);
  final Float64List _moteVx = Float64List(_moteCount);
  final Float64List _moteVy = Float64List(_moteCount);
  final Float64List _moteRadius = Float64List(_moteCount);
  final Float64List _motePhase = Float64List(_moteCount);

  final List<Color> _glowAlphaLut = List<Color>.generate(_alphaLutSize, (
    index,
  ) {
    final t = index / (_alphaLutSize - 1);
    final alpha = (0.06 + t * 0.14).clamp(0.0, 1.0);
    return AppColors.accentNeonCyan.withValues(alpha: alpha);
  }, growable: false);
  final List<Color> _moteColorLut = List<Color>.generate(_alphaLutSize, (
    index,
  ) {
    final t = index / (_alphaLutSize - 1);
    final alpha = (0.14 + t * 0.46).clamp(0.0, 1.0);
    return AppColors.accentNeonTube.withValues(alpha: alpha);
  }, growable: false);

  ui.Image? _backgroundImage;
  Rect _srcRect = Rect.zero;
  Rect _dstRect = Rect.zero;
  bool _motesInitialized = false;
  double _elapsed = 0;

  @override
  Color backgroundColor() => AppColors.bgRoomDeep;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    images.prefix = '';
    try {
      _backgroundImage = await images.load(Assets.images.mainMenuBg.path);
    } on Object {
      _backgroundImage = null;
    }

    if (size.x > 0 && size.y > 0) {
      _rebuildViewportCaches(size.x, size.y);
    }
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (size.x > 0 && size.y > 0) {
      _rebuildViewportCaches(size.x, size.y);
    }
  }

  void _rebuildViewportCaches(double width, double height) {
    _dstRect = Rect.fromLTWH(0, 0, width, height);

    final image = _backgroundImage;
    if (image != null) {
      final imgW = image.width.toDouble();
      final imgH = image.height.toDouble();
      final imgAspect = imgW / imgH;
      final viewAspect = width / height;
      if (viewAspect > imgAspect) {
        final srcH = imgW / viewAspect;
        final srcY = (imgH - srcH) * 0.5;
        _srcRect = Rect.fromLTWH(0, srcY, imgW, srcH);
      } else {
        final srcW = imgH * viewAspect;
        // Bias crop slightly left on portrait phones so the hanging lamp & card
        // table stay centered behind the Midnight Club menu panel.
        final srcX = (imgW - srcW) * 0.28;
        _srcRect = Rect.fromLTWH(srcX, 0, srcW, imgH);
      }
    }

    final maxDim = math.max(width, height);
    _vignettePaint.shader = ui.Gradient.radial(
      Offset(width * 0.5, height * 0.46),
      maxDim * 0.72,
      [
        AppColors.bgRoomDeep.withValues(alpha: 0.08),
        AppColors.bgRoomDeep.withValues(alpha: 0.45),
        AppColors.bgRoomDeep.withValues(alpha: 0.86),
      ],
      const <double>[0, 0.58, 1],
    );

    final glowCenterX = width < 600 ? width * 0.5 : width * 0.24;
    final glowCenterY = height * 0.40;
    _glowPaint.shader = ui.Gradient.radial(
      Offset(glowCenterX, glowCenterY),
      maxDim * 0.46,
      [
        AppColors.accentNeonCyan.withValues(alpha: 0.55),
        AppColors.accentNeonCyan.withValues(alpha: 0.14),
        AppColors.accentNeonCyan.withValues(alpha: 0),
      ],
      const <double>[0, 0.45, 1],
    );

    if (!_motesInitialized) {
      _seedMotes(width, height);
      _motesInitialized = true;
    } else {
      for (var i = 0; i < _moteCount; i++) {
        _moteX[i] = _moteX[i] % width;
        _moteY[i] = _moteY[i] % height;
      }
    }
  }

  void _seedMotes(double width, double height) {
    final rng = math.Random(4207);
    for (var i = 0; i < _moteCount; i++) {
      _moteX[i] = rng.nextDouble() * width;
      _moteY[i] = rng.nextDouble() * height;
      _moteVx[i] = (rng.nextDouble() - 0.5) * 14.0;
      _moteVy[i] = -6.0 - rng.nextDouble() * 14.0;
      _moteRadius[i] = 1.1 + rng.nextDouble() * 1.9;
      _motePhase[i] = rng.nextDouble() * math.pi * 2;
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    final clampedDt = dt > 0.1 ? 0.1 : dt;
    _elapsed += clampedDt;

    if (!_motesInitialized || size.x <= 0 || size.y <= 0) {
      return;
    }

    final width = size.x;
    final height = size.y;
    for (var i = 0; i < _moteCount; i++) {
      var nextX = _moteX[i] + _moteVx[i] * clampedDt;
      var nextY = _moteY[i] + _moteVy[i] * clampedDt;

      if (nextX < -4) {
        nextX = width + 4;
      } else if (nextX > width + 4) {
        nextX = -4;
      }
      if (nextY < -4) {
        nextY = height + 4;
      } else if (nextY > height + 4) {
        nextY = -4;
      }

      _moteX[i] = nextX;
      _moteY[i] = nextY;
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (size.x <= 0 || size.y <= 0) {
      return;
    }

    final image = _backgroundImage;
    if (image != null) {
      canvas.drawImageRect(image, _srcRect, _dstRect, _bgPaint);
    }

    final pulse = 0.5 + 0.5 * math.sin(_elapsed * 1.15);
    final glowIndex = (pulse * (_alphaLutSize - 1)).round();
    _glowPaint.color = _glowAlphaLut[glowIndex];
    canvas
      ..drawRect(_dstRect, _glowPaint)
      ..drawRect(_dstRect, _vignettePaint);

    if (!_motesInitialized) {
      return;
    }
    for (var i = 0; i < _moteCount; i++) {
      final shimmer = 0.5 + 0.5 * math.sin(_elapsed * 1.6 + _motePhase[i]);
      final colorIdx = (shimmer * (_alphaLutSize - 1)).round();
      _motePaint.color = _moteColorLut[colorIdx];
      canvas.drawCircle(
        Offset(_moteX[i], _moteY[i]),
        _moteRadius[i],
        _motePaint,
      );
    }
  }
}
