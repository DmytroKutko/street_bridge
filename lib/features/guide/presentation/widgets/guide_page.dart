import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:street_bridge/core/theme/pixel_notched_border.dart';

/// Route page of the guide: a pixel-notched frame that grows from the menu
/// panel in the middle of the screen until it fills it.
class GuidePage extends CustomTransitionPage<void> {
  const GuidePage({required super.child, super.key})
    : super(
        transitionDuration: const Duration(milliseconds: 460),
        reverseTransitionDuration: const Duration(milliseconds: 280),
        transitionsBuilder: _buildTransition,
      );

  static Widget _buildTransition(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return FadeTransition(
      opacity: animation.drive(
        CurveTween(curve: const Interval(0, 0.4, curve: Curves.easeOut)),
      ),
      child: ClipPath(
        clipper: _NotchedRevealClipper(
          animation.drive(CurveTween(curve: Curves.easeInOutCubic)),
        ),
        child: child,
      ),
    );
  }
}

class _NotchedRevealClipper extends CustomClipper<Path> {
  _NotchedRevealClipper(this.progress) : super(reclip: progress);

  final Animation<double> progress;

  @override
  Path getClip(Size size) {
    final t = progress.value;
    final full = Offset.zero & size;
    if (t >= 1) return Path()..addRect(full);
    final start = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: size.width * 0.6,
      height: size.height * 0.2,
    );
    return buildPixelNotchedPath(
      Rect.lerp(start, full, t)!,
      notch: 24 * (1 - t),
    );
  }

  @override
  bool shouldReclip(_NotchedRevealClipper oldClipper) =>
      oldClipper.progress != progress;
}
