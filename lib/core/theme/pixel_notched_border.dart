import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';
import 'package:street_bridge/core/theme/app_spacing.dart';

/// Builds a stepped pixel-notched rectangular [Path] matching the Penpot
/// Midnight Club frame geometry (`notch` px stepped corner cutouts).
Path buildPixelNotchedPath(Rect rect, {double notch = AppSpacing.pixelNotch}) {
  final n = notch.clamp(0.0, rect.shortestSide / 3);
  final l = rect.left;
  final t = rect.top;
  final r = rect.right;
  final b = rect.bottom;

  return Path()
    ..moveTo(l + n, t)
    ..lineTo(r - n, t)
    ..lineTo(r - n, t + n)
    ..lineTo(r, t + n)
    ..lineTo(r, b - n)
    ..lineTo(r - n, b - n)
    ..lineTo(r - n, b)
    ..lineTo(l + n, b)
    ..lineTo(l + n, b - n)
    ..lineTo(l, b - n)
    ..lineTo(l, t + n)
    ..lineTo(l + n, t + n)
    ..close();
}

/// Custom [ShapeBorder] drawing Street Bridge's signature stepped pixel-notched
/// frame with optional outer neon glow.
class PixelNotchedBorder extends ShapeBorder {
  const PixelNotchedBorder({
    this.borderColor = AppColors.borderButton,
    this.strokeWidth = AppSpacing.pixelStroke,
    this.notchSize = AppSpacing.pixelNotch,
    this.glowColor,
    this.glowBlurSigma = 0,
  });

  final Color borderColor;
  final double strokeWidth;
  final double notchSize;
  final Color? glowColor;
  final double glowBlurSigma;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(strokeWidth);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return buildPixelNotchedPath(
      rect.deflate(strokeWidth),
      notch: (notchSize - strokeWidth * 0.4).clamp(1.0, notchSize),
    );
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    return buildPixelNotchedPath(rect, notch: notchSize);
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final insetRect = rect.deflate(strokeWidth / 2);
    final path = buildPixelNotchedPath(insetRect, notch: notchSize);

    if (glowColor != null && glowBlurSigma > 0) {
      final glowPaint = Paint()
        ..color = glowColor!
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 2
        ..maskFilter = MaskFilter.blur(BlurStyle.outer, glowBlurSigma);
      canvas.drawPath(path, glowPaint);
    }

    final strokePaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeJoin = StrokeJoin.miter;
    canvas.drawPath(path, strokePaint);
  }

  @override
  ShapeBorder scale(double t) {
    return PixelNotchedBorder(
      borderColor: borderColor,
      strokeWidth: strokeWidth * t,
      notchSize: notchSize * t,
      glowColor: glowColor,
      glowBlurSigma: glowBlurSigma * t,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is PixelNotchedBorder &&
            other.borderColor == borderColor &&
            other.strokeWidth == strokeWidth &&
            other.notchSize == notchSize &&
            other.glowColor == glowColor &&
            other.glowBlurSigma == glowBlurSigma);
  }

  @override
  int get hashCode => Object.hash(
    borderColor,
    strokeWidth,
    notchSize,
    glowColor,
    glowBlurSigma,
  );
}
