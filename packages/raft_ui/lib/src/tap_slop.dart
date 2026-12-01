import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

class RaftTapSlopAnchor extends SingleChildRenderObjectWidget {
  const RaftTapSlopAnchor({
    super.key,
    required this.minSize,
    this.includePointerRelease = false,
    required super.child,
  });

  final Size minSize;

  final bool includePointerRelease;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderTapSlopAnchor(minSize)
        ..includePointerRelease = includePointerRelease;

  @override
  void updateRenderObject(
    BuildContext context,
    RenderTapSlopAnchor renderObject,
  ) {
    renderObject
      ..minSize = minSize
      ..includePointerRelease = includePointerRelease;
  }
}

class RenderTapSlopAnchor extends RenderProxyBox {
  RenderTapSlopAnchor(this._minSize);

  Size _minSize;
  bool includePointerRelease = false;
  Size get minSize => _minSize;
  set minSize(Size value) {
    if (value == _minSize) return;
    _minSize = value;
  }

  Rect get hitBounds => Rect.fromCenter(
    center: size.center(Offset.zero),
    width: math.max(size.width, minSize.width),
    height: math.max(size.height, minSize.height),
  );

  bool acceptsPointerRelease(Offset globalPosition) =>
      includePointerRelease &&
      hitBounds.contains(globalToLocal(globalPosition));
}

class RaftTapSlopGuard extends SingleChildRenderObjectWidget {
  const RaftTapSlopGuard({super.key, super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => RenderTapSlopGuard();
}

class RenderTapSlopGuard extends RenderProxyBox {}

class RaftTapSlopBackground extends SingleChildRenderObjectWidget {
  const RaftTapSlopBackground({super.key, required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderTapSlopBackground();
}

class RenderTapSlopBackground extends RenderProxyBox {
  bool ownsPointerReceiver(RenderPointerListener target) {
    RenderObject? receiver = child;
    if (receiver is RenderSemanticsGestureHandler) receiver = receiver.child;
    return identical(receiver, target);
  }
}

class RaftTapSlopHost extends SingleChildRenderObjectWidget {
  const RaftTapSlopHost({super.key, super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => RenderTapSlopHost();
}

class RenderTapSlopHost extends RenderProxyBox {
  bool _protectingDirectHit = false;

  bool get protectingDirectHit => _protectingDirectHit;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!size.contains(position)) return false;
    if (raftTapSlopVisualBoundsOnly(this)) {
      return super.hitTest(result, position: position);
    }
    final previous = _protectingDirectHit;
    try {
      _protectingDirectHit = true;
      final direct = BoxHitTestResult();
      super.hitTest(direct, position: position);
      final protected = _hasDirectControl(direct);
      _protectingDirectHit = protected;
      if (protected) return super.hitTest(result, position: position);
      return _hitTestSlop(result, position);
    } finally {
      _protectingDirectHit = previous;
    }
  }

  bool _hasDirectControl(BoxHitTestResult direct) {
    for (final entry in direct.path) {
      final target = entry.target;
      if (target is RenderAbstractViewport) break;
      if (target is RenderTapSlopGuard ||
          target is RenderEditable ||
          (target is RenderPointerListener &&
              _handlesContact(target) &&
              !_isBackgroundReceiver(target) &&
              !_wrapsViewport(target))) {
        return true;
      }
    }
    final first = direct.path.firstOrNull;
    if (first is SliverHitTestEntry) return true;
    if (first is BoxHitTestEntry) {
      final childHit = BoxHitTestResult();
      return first.target.hitTestChildren(
            childHit,
            position: first.localPosition,
          ) &&
          childHit.path.isEmpty;
    }
    return false;
  }

  bool _isBackgroundReceiver(RenderPointerListener target) {
    RenderObject? ancestor = target.parent;
    while (ancestor != null && ancestor != this) {
      if (ancestor is RenderTapSlopBackground &&
          ancestor.ownsPointerReceiver(target)) {
        return true;
      }
      ancestor = ancestor.parent;
    }
    return false;
  }

  bool _handlesContact(RenderPointerListener target) =>
      target.onPointerDown != null ||
      target.onPointerMove != null ||
      target.onPointerUp != null ||
      target.onPointerCancel != null ||
      target.onPointerPanZoomStart != null ||
      target.onPointerPanZoomUpdate != null ||
      target.onPointerPanZoomEnd != null;

  bool _wrapsViewport(RenderObject target) {
    RenderObject? child = target;
    while (child is RenderProxyBox) {
      child = child.child;
    }
    return child is RenderAbstractViewport;
  }

  bool _hitTestSlop(BoxHitTestResult result, Offset position) {
    final anchors = <RenderTapSlopAnchor>[];
    void collect(RenderObject node) {
      if (node is RenderTapSlopAnchor && node.attached && node.hasSize) {
        anchors.add(node);
      }
      node.visitChildren(collect);
    }

    visitChildren(collect);
    RenderTapSlopAnchor? best;
    Rect? bestVisual;
    var bestDistance = double.infinity;
    for (final anchor in anchors) {
      final origin = anchor.localToGlobal(Offset.zero, ancestor: this);
      final visual = origin & anchor.size;
      if (visual.contains(position)) {
        return super.hitTest(result, position: position);
      }
      final target = anchor.hitBounds.shift(origin);
      if (!target.contains(position)) continue;
      final dx = math.max(
        0.0,
        math.max(visual.left - position.dx, position.dx - visual.right),
      );
      final dy = math.max(
        0.0,
        math.max(visual.top - position.dy, position.dy - visual.bottom),
      );
      final distance = math.sqrt(dx * dx + dy * dy);
      if (distance < bestDistance) {
        bestDistance = distance;
        best = anchor;
        bestVisual = visual;
      }
    }
    if (best != null && bestVisual != null) {
      final insetX = math.min(1e-3, bestVisual.width / 2);
      final insetY = math.min(1e-3, bestVisual.height / 2);
      final inside = Offset(
        position.dx.clamp(bestVisual.left + insetX, bestVisual.right - insetX),
        position.dy.clamp(bestVisual.top + insetY, bestVisual.bottom - insetY),
      );
      if (super.hitTest(result, position: inside)) return true;
    }
    return super.hitTest(result, position: position);
  }
}

bool raftTapSlopVisualBoundsOnly(RenderObject target) {
  RenderObject? ancestor = target.parent;
  while (ancestor != null) {
    if (ancestor is RenderTapSlopHost && ancestor.protectingDirectHit) {
      return true;
    }
    ancestor = ancestor.parent;
  }
  return false;
}
