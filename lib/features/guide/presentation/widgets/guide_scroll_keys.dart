import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Keyboard control of a reading page: arrows, Page Up / Down, Space, Home
/// and End scroll [controller]; Esc calls [onClose].
///
/// Flutter only maps these keys to scrolling on some platforms, so they are
/// bound here to behave the same everywhere.
class GuideScrollKeys extends StatelessWidget {
  const GuideScrollKeys({
    required this.controller,
    required this.onClose,
    required this.child,
    super.key,
  });

  final ScrollController controller;
  final VoidCallback onClose;
  final Widget child;

  static const double _lineStep = 90;

  /// Keeps a little of the previous screen visible after a page jump.
  static const double _pageShare = 0.85;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    void scrollTo(double Function(ScrollPosition position) target) {
      if (!controller.hasClients) return;
      final position = controller.position;
      final offset = target(position)
          .clamp(position.minScrollExtent, position.maxScrollExtent);
      if (reduceMotion) {
        controller.jumpTo(offset);
        return;
      }
      controller.animateTo(
        offset,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
      );
    }

    // The lazy list only estimates the height of chapters it has not built,
    // so the edge may move once the jump builds them.
    void jumpToEdge(
      double Function(ScrollPosition position) edge, [
      int tries = 4,
    ]) {
      if (!controller.hasClients) return;
      final target = edge(controller.position);
      if (controller.offset == target || tries == 0) return;
      controller.jumpTo(target);
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => jumpToEdge(edge, tries - 1),
      );
    }

    void line(int direction) =>
        scrollTo((position) => position.pixels + _lineStep * direction);
    void page(int direction) => scrollTo(
      (position) =>
          position.pixels + position.viewportDimension * _pageShare * direction,
    );

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowDown): () => line(1),
        const SingleActivator(LogicalKeyboardKey.arrowUp): () => line(-1),
        const SingleActivator(LogicalKeyboardKey.pageDown): () => page(1),
        const SingleActivator(LogicalKeyboardKey.pageUp): () => page(-1),
        const SingleActivator(LogicalKeyboardKey.space): () => page(1),
        const SingleActivator(LogicalKeyboardKey.space, shift: true): () =>
            page(-1),
        const SingleActivator(LogicalKeyboardKey.home): () =>
            jumpToEdge((position) => position.minScrollExtent),
        const SingleActivator(LogicalKeyboardKey.end): () =>
            jumpToEdge((position) => position.maxScrollExtent),
        const SingleActivator(LogicalKeyboardKey.escape): onClose,
      },
      child: Focus(autofocus: true, child: child),
    );
  }
}
