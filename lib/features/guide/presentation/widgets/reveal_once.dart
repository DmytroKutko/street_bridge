import 'package:flutter/material.dart';

/// Plays a one-shot animation once half of this widget has scrolled into view.
///
/// Under reduce motion the animation is complete from the first frame.
class RevealOnce extends StatefulWidget {
  const RevealOnce({
    required this.duration,
    required this.builder,
    this.child,
    super.key,
  });

  final Duration duration;
  final ValueWidgetBuilder<Animation<double>> builder;
  final Widget? child;

  @override
  State<RevealOnce> createState() => _RevealOnceState();
}

class _RevealOnceState extends State<RevealOnce>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  ScrollPosition? _position;
  bool _checkScheduled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _position?.removeListener(_scheduleCheck);
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      return;
    }
    if (_controller.value > 0) return;
    _position = Scrollable.maybeOf(context)?.position
      ?..addListener(_scheduleCheck);
    _scheduleCheck();
  }

  /// Scroll listeners run before the list is laid out at the new offset, so
  /// positions are only right after the frame.
  void _scheduleCheck() {
    if (_checkScheduled) return;
    _checkScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkScheduled = false;
      _check();
    });
  }

  @override
  void dispose() {
    _position?.removeListener(_scheduleCheck);
    _controller.dispose();
    super.dispose();
  }

  void _check() {
    if (!mounted || _controller.value > 0 || _controller.isAnimating) return;
    final viewport = Scrollable.maybeOf(context)?.context.findRenderObject();
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return;
    if (viewport is RenderBox) {
      final middle = box
          .localToGlobal(box.size.center(Offset.zero), ancestor: viewport)
          .dy;
      if (middle > viewport.size.height) return;
    }
    _position?.removeListener(_scheduleCheck);
    _controller.forward();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _controller.view, widget.child);
}
