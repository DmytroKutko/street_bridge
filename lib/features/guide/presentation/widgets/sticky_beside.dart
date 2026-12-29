import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Keeps [child] in view while a taller sibling in the same [Row] scrolls by.
///
/// Only painting moves, so the row keeps its layout. A child that does not
/// fit the viewport scrolls normally: its end would be unreachable otherwise.
class StickyBeside extends SingleChildRenderObjectWidget {
  const StickyBeside({required this.topMargin, super.child, super.key});

  /// Gap to the top of the viewport while the child is held.
  final double topMargin;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderStickyBeside(Scrollable.of(context), topMargin);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderObject renderObject,
  ) {
    (renderObject as _RenderStickyBeside).update(
      Scrollable.of(context),
      topMargin,
    );
  }
}

class _RenderStickyBeside extends RenderProxyBox {
  _RenderStickyBeside(this._scrollable, this._topMargin);

  ScrollableState _scrollable;
  double _topMargin;

  void update(ScrollableState scrollable, double topMargin) {
    if (scrollable == _scrollable && topMargin == _topMargin) return;
    if (attached) _scrollable.position.removeListener(markNeedsPaint);
    _scrollable = scrollable;
    _topMargin = topMargin;
    if (attached) _scrollable.position.addListener(markNeedsPaint);
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _scrollable.position.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _scrollable.position.removeListener(markNeedsPaint);
    super.detach();
  }

  Offset get _shift {
    final row = parent;
    final viewport = _scrollable.context.findRenderObject();
    if (row is! RenderBox || viewport is! RenderBox) return Offset.zero;
    final room = row.size.height - size.height;
    if (room <= 0 || size.height + _topMargin > viewport.size.height) {
      return Offset.zero;
    }
    final top = row.localToGlobal(Offset.zero, ancestor: viewport).dy;
    return Offset(0, (_topMargin - top).clamp(0, room));
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      super.paint(context, offset + _shift);

  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) {
    final shift = _shift;
    transform.translateByDouble(shift.dx, shift.dy, 0, 1);
  }
}
