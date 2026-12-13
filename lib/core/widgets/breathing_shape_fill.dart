import 'package:flutter/material.dart';

/// Paints [shape]'s fill behind [child], slowly breathing between [baseColor]
/// and [hintColor] while [active].
///
/// Honors reduce motion ([MediaQuery.disableAnimationsOf]) by painting a
/// static [hintColor]. The ticker only exists once the fill first animates and
/// is stopped whenever it is inactive or static, so idle instances cost
/// nothing per frame. Callers should leave their own decoration fill empty
/// while [active] so this layer stays visible.
class BreathingShapeFill extends StatefulWidget {
  const BreathingShapeFill({
    required this.active,
    required this.shape,
    required this.baseColor,
    required this.hintColor,
    required this.child,
    this.period = const Duration(milliseconds: 2400),
    super.key,
  });

  final bool active;
  final ShapeBorder shape;
  final Color baseColor;
  final Color hintColor;
  final Widget child;

  /// Full breathing cycle (base → hint → base).
  final Duration period;

  @override
  State<BreathingShapeFill> createState() => _BreathingShapeFillState();
}

class _BreathingShapeFillState extends State<BreathingShapeFill>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  Animation<double>? _curve;
  bool _reduceMotion = false;

  bool get _animated => widget.active && !_reduceMotion;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _sync();
  }

  @override
  void didUpdateWidget(covariant BreathingShapeFill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.period != widget.period) {
      _controller?.duration = _halfPeriod;
    }
    _sync();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Duration get _halfPeriod =>
      Duration(microseconds: widget.period.inMicroseconds ~/ 2);

  void _sync() {
    if (!_animated) {
      final controller = _controller;
      if (controller != null && controller.isAnimating) {
        controller
          ..stop()
          ..value = 0;
      }
      return;
    }
    final controller = _controller ??= AnimationController(
      vsync: this,
      duration: _halfPeriod,
    );
    _curve ??= CurvedAnimation(parent: controller, curve: Curves.easeInOut);
    if (!controller.isAnimating) controller.repeat(reverse: true);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return widget.child;

    final curve = _curve;
    // Repaint-only animation: the painter listens to the controller, so no
    // widget rebuilds happen per frame, and the boundary keeps repaints off
    // the rest of the HUD / Flame canvas.
    return RepaintBoundary(
      child: CustomPaint(
        painter: _ShapeFillPainter(
          shape: widget.shape,
          baseColor: widget.baseColor,
          hintColor: widget.hintColor,
          progress: _animated ? curve : null,
        ),
        child: widget.child,
      ),
    );
  }
}

/// Paints the [shape] fill lerped from [baseColor] to [hintColor] by
/// [progress], or solid [hintColor] when [progress] is `null`.
class _ShapeFillPainter extends CustomPainter {
  _ShapeFillPainter({
    required this.shape,
    required this.baseColor,
    required this.hintColor,
    required this.progress,
  }) : super(repaint: progress);

  final ShapeBorder shape;
  final Color baseColor;
  final Color hintColor;
  final Animation<double>? progress;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress?.value ?? 1;
    canvas.drawPath(
      shape.getOuterPath(Offset.zero & size),
      Paint()..color = Color.lerp(baseColor, hintColor, t)!,
    );
  }

  @override
  bool shouldRepaint(_ShapeFillPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.shape != shape ||
      oldDelegate.baseColor != baseColor ||
      oldDelegate.hintColor != hintColor;
}
