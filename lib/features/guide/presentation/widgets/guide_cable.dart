import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:street_bridge/core/theme/app_colors.dart';

/// Runs the neon cable behind [child], [inset] px from its left edge.
///
/// The cable is dark below the reading line and lights up above it as the
/// guide scrolls. Neighbouring list items paint their own piece, so the
/// guide stays a lazy list and still shows one continuous line.
class GuideCable extends StatelessWidget {
  const GuideCable({required this.inset, required this.child, super.key});

  final double inset;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scrollable = Scrollable.of(context);
    return CustomPaint(
      painter: _CablePainter(
        inset: inset,
        itemContext: context,
        scrollable: scrollable,
      ),
      child: child,
    );
  }
}

class _CablePainter extends CustomPainter {
  _CablePainter({
    required this.inset,
    required this.itemContext,
    required this.scrollable,
  }) : super(repaint: scrollable.position);

  /// Part of the viewport height above which the cable is lit.
  static const double _readingLine = 0.6;

  final double inset;
  final BuildContext itemContext;
  final ScrollableState scrollable;

  double _litHeight(Size size) {
    final item = itemContext.findRenderObject();
    final viewport = scrollable.context.findRenderObject();
    if (item is! RenderBox || viewport is! RenderBox) return 0;
    final top = item.localToGlobal(Offset.zero, ancestor: viewport).dy;
    final position = scrollable.position;
    // The last chapter cannot reach the reading line, so the line itself
    // slides to the bottom over the final stretch of the scroll.
    final remaining = position.maxScrollExtent - position.pixels;
    final tail = viewport.size.height * (1 - _readingLine);
    final line = viewport.size.height - math.min(math.max(remaining, 0), tail);
    return (line - top).clamp(0.0, size.height);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final lit = _litHeight(size);
    final cable = Paint()
      ..color = AppColors.surfaceAvatarBg
      ..strokeWidth = 3;
    if (lit < size.height) {
      canvas.drawLine(Offset(inset, lit), Offset(inset, size.height), cable);
    }
    if (lit <= 0) return;
    final from = Offset(inset, 0);
    final to = Offset(inset, lit);
    canvas
      ..drawLine(
        from,
        to,
        Paint()
          ..color = AppColors.accentNeonCyan.withValues(alpha: 0.18)
          ..strokeWidth = 11,
      )
      ..drawLine(from, to, cable..color = AppColors.accentNeonCyan);
  }

  @override
  bool shouldRepaint(_CablePainter oldDelegate) =>
      oldDelegate.inset != inset || oldDelegate.scrollable != scrollable;
}
