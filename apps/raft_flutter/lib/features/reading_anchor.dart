import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

class RaftReadingAnchorController {
  RenderBox? _row;
  double? _offset;
  ScrollPosition? _position;
  int _layouts = 0;

  RenderBox? host;

  bool get pending => _row != null;

  static double? scrollOffsetOf(RenderBox row) {
    final data = row.parentData;
    final sliver = row.parent;
    if (data is! SliverMultiBoxAdaptorParentData ||
        sliver is! RenderSliverMultiBoxAdaptor) {
      return null;
    }
    final offset = data.layoutOffset;
    if (offset == null) return null;
    return offset + sliver.constraints.precedingScrollExtent;
  }

  void capture(RenderBox row, ScrollPosition position) {
    final offset = scrollOffsetOf(row);
    if (offset == null) return;
    _row = row;
    _offset = offset - position.pixels;
    _position = position;
    _layouts = 0;
    host?.markNeedsLayout();
  }

  void clear() {
    _row = null;
    _offset = null;
    _position = null;
  }
}

class RaftAnchoredScrollController extends ScrollController {
  RaftAnchoredScrollController(
    this.anchor, {
    super.initialScrollOffset,
    super.debugLabel,
  });
  final RaftReadingAnchorController anchor;

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _AnchoredScrollPosition(
    anchor: anchor,
    physics: physics,
    context: context,
    initialPixels: initialScrollOffset,
    keepScrollOffset: keepScrollOffset,
    oldPosition: oldPosition,
    debugLabel: debugLabel,
  );
}

class _AnchoredScrollPosition extends ScrollPositionWithSingleContext {
  _AnchoredScrollPosition({
    required this.anchor,
    required super.physics,
    required super.context,
    super.initialPixels,
    super.keepScrollOffset,
    super.oldPosition,
    super.debugLabel,
  });
  final RaftReadingAnchorController anchor;
  int _rounds = 0;

  @override
  double setPixels(double newPixels) {
    final before = pixels;
    final overscroll = super.setPixels(newPixels);
    final applied = pixels - before;
    if (applied != 0 &&
        identical(anchor._position, this) &&
        anchor._offset != null) {
      anchor._offset = anchor._offset! - applied;
    }
    return overscroll;
  }

  @override
  void forcePixels(double value) {
    if (value != pixels && identical(anchor._position, this)) anchor.clear();
    super.forcePixels(value);
  }

  @override
  bool applyContentDimensions(double minScrollExtent, double maxScrollExtent) {
    final row = anchor._row, gap = anchor._offset;
    if (row != null &&
        gap != null &&
        identical(anchor._position, this) &&
        row.attached &&
        hasPixels &&
        _rounds < 4) {
      final offset = RaftReadingAnchorController.scrollOffsetOf(row);
      if (offset != null) {
        final delta = (offset - pixels) - gap;
        if (delta.abs() >= .5) {
          final target = hasContentDimensions && outOfRange
              ? pixels + delta
              : (pixels + delta).clamp(minScrollExtent, maxScrollExtent);
          if ((target - pixels).abs() >= .5) {
            _rounds++;
            correctPixels(target);
            return false; // The viewport lays out again in this pass.
          }
        }
      }
    }
    _rounds = 0;
    return super.applyContentDimensions(minScrollExtent, maxScrollExtent);
  }
}

class RaftReadingAnchor extends SingleChildRenderObjectWidget {
  const RaftReadingAnchor({
    super.key,
    required this.controller,
    required super.child,
  });
  final RaftReadingAnchorController controller;
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderReadingAnchor(controller);
  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    final anchor = renderObject as _RenderReadingAnchor;
    anchor.controller = controller;
    if (anchor.attached) controller.host = anchor;
  }
}

class _RenderReadingAnchor extends RenderProxyBox {
  _RenderReadingAnchor(this.controller);
  RaftReadingAnchorController controller;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    controller.host = this;
  }

  @override
  void detach() {
    if (identical(controller.host, this)) controller.host = null;
    super.detach();
  }

  @override
  void performLayout() {
    super.performLayout();
    final c = controller, row = c._row, before = c._offset;
    final position = c._position;
    if (row == null || before == null || position == null) return;
    if (!row.attached || !position.hasPixels || ++c._layouts > 8) {
      c.clear();
      return;
    }
    for (
      var round = 0;
      round < 3 && position is! _AnchoredScrollPosition;
      round++
    ) {
      final offset = RaftReadingAnchorController.scrollOffsetOf(row);
      if (offset == null) break;
      final delta = (offset - position.pixels) - before;
      if (delta.abs() < .5) break;
      position.correctBy(delta);
      final viewport = RenderAbstractViewport.maybeOf(row);
      if (viewport is RenderObject) {
        invokeLayoutCallback<BoxConstraints>((_) {
          (viewport as RenderObject).markNeedsLayout();
        });
      }
      super.performLayout();
    }
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (identical(c._row, row) && attached) markNeedsLayout();
    });
  }
}
