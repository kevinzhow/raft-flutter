import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'interaction.dart';

/// A box whose touches may start outside its painted box. Every attached one is
/// known here, so [RaftTapSlopHost] finds the controls near a touch without
/// walking the render tree.
mixin RenderTapArea on RenderBox {
  static final _attached = <RenderTapArea>{};

  /// The touch area around the middle of this box; at least the box itself.
  Rect get tapArea;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _attached.add(this);
  }

  @override
  void detach() {
    _attached.remove(this);
    super.detach();
  }
}

/// Marks a small control as a touch target of at least [minSize], resolved by
/// the nearest [RaftTapSlopHost] above it. Layout and paint are untouched, so
/// Web-sized controls keep their visual box.
///
/// [RaftTouchTarget] cannot do this for a control whose parents are no larger
/// than the control (a toolbar row): every ancestor rejects a pointer outside
/// its own bounds before the control sees it. The host sits above those
/// ancestors, so it can route a pointer that lands near an anchor to it.
class RaftTapSlopAnchor extends SingleChildRenderObjectWidget {
  const RaftTapSlopAnchor({
    super.key,
    required this.minSize,
    this.includePointerRelease = false,
    required super.child,
  });

  final Size minSize;

  /// Keeps a pointer click valid inside the expanded target on release.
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

class RenderTapSlopAnchor extends RenderProxyBox with RenderTapArea {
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

  @override
  Rect get tapArea => hitBounds;

  bool acceptsPointerRelease(Offset globalPosition) =>
      includePointerRelease &&
      hitBounds.contains(globalToLocal(globalPosition));
}

/// The full touch area for a small control that does not use the shared
/// buttons: wrap its [GestureDetector]. Layout, paint, semantics and the mouse
/// stay as they are.
class RaftTapTarget extends StatelessWidget {
  const RaftTapTarget({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => RaftInteraction.of(context).touch
      ? RaftTapSlopAnchor(minSize: const Size.square(tapTarget), child: child)
      : child;

  /// Android's guideline; iOS asks for 44.
  static const double tapTarget = 48;
}

/// Gives the whole visible control priority over a neighbour's expanded tap
/// target, including padding that is outside its inner editable render box.
class RaftTapSlopGuard extends SingleChildRenderObjectWidget {
  const RaftTapSlopGuard({super.key, super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => RenderTapSlopGuard();
}

class RenderTapSlopGuard extends RenderProxyBox {}

/// A background gesture layer that yields to nearby controls' touch targets.
/// Wrap the background [GestureDetector] directly. Only its own listener yields;
/// visible interactive descendants retain priority. Normal blank-space gestures
/// are unchanged.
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

/// Routes a touch that lands beside a small control, inside its
/// [RenderTapArea.tapArea], to that control; between two controls the nearer
/// one gets it.
///
/// The app has one host above its navigator ([enabled] on touch devices), so a
/// control reaches its full touch area whatever row, toolbar or header it sits
/// in. Without a host each parent rejects a touch outside its own box before
/// the control sees it, while the semantics tree still reports the full area.
///
/// Who wins, in order: what is visibly under the finger, including the text of
/// a row that takes touches itself; the nearest control whose touch area covers
/// the point; the row or card around that control.
class RaftTapSlopHost extends SingleChildRenderObjectWidget {
  const RaftTapSlopHost({super.key, this.enabled = true, super.child});

  /// False leaves hit testing untouched (a mouse needs no larger areas).
  final bool enabled;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderTapSlopHost()..enabled = enabled;

  @override
  void updateRenderObject(
    BuildContext context,
    RenderTapSlopHost renderObject,
  ) => renderObject.enabled = enabled;
}

class RenderTapSlopHost extends RenderProxyBox {
  bool enabled = true;
  bool _protectingDirectHit = false;

  /// Tests visual bounds while probing or preserving a direct control hit.
  bool get protectingDirectHit => _protectingDirectHit;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!size.contains(position)) return false;
    // An outer host is probing the visual hit path. A nested host must not
    // introduce an expanded target into that path.
    if (!enabled || raftTapSlopVisualBoundsOnly(this)) {
      return super.hitTest(result, position: position);
    }
    final previous = _protectingDirectHit;
    try {
      // What is visibly under the finger, with every expansion disabled.
      _protectingDirectHit = true;
      final direct = BoxHitTestResult();
      super.hitTest(direct, position: position);
      final controls = _directControls(direct);
      // Text under the finger belongs to its row: a long press on the first
      // line of a message is for the message, not for the name above it.
      final onRowText =
          controls != null &&
          !controls.every(_coversHost) &&
          direct.path.any((entry) => entry.target is TextSpan);
      if (controls != null && !onRowText) {
        for (final (area, inside) in _areasAt(position)) {
          // A control beside the area keeps its own visible box. The row or
          // card around the area gives way to it.
          if (!controls.every((c) => _contains(c, area))) continue;
          for (final point in [
            inside,
            area.localToGlobal(area.size.center(Offset.zero), ancestor: this),
          ]) {
            final probe = BoxHitTestResult();
            super.hitTest(probe, position: point);
            // A see-through child answers without its parents: look inside.
            if (probe.path.any(
              (entry) => switch (entry.target) {
                final RenderObject target => _contains(area, target),
                _ => false,
              },
            )) {
              return super.hitTest(result, position: point);
            }
            // Covered or scrolled out: the touch belongs to what is on top.
            // Otherwise the control hangs over its parent's edge, and only the
            // part inside the parent answers: use its middle.
            final top = probe.path.firstOrNull?.target;
            if (top is! RenderObject || !_contains(top, area)) break;
          }
        }
      }
      return super.hitTest(result, position: position);
    } finally {
      _protectingDirectHit = previous;
    }
  }

  static bool _contains(RenderObject ancestor, RenderObject node) {
    for (RenderObject? r = node; r != null; r = r.parent) {
      if (identical(r, ancestor)) return true;
    }
    return false;
  }

  /// The controls the direct hit goes through, or null when the point must
  /// stay where it is (text input, a link in text, a consumed hit).
  List<RenderObject>? _directControls(BoxHitTestResult direct) {
    final controls = <RenderObject>[];
    RenderObject? deeper;
    for (final entry in direct.path) {
      final target = entry.target;
      // A see-through listener (a text selection handle's margin) shares the
      // touch with what is behind it; it does not own it.
      final shared =
          target is RenderPointerListener &&
          target.behavior == HitTestBehavior.translucent &&
          (deeper == null || !_contains(target, deeper));
      if (target is RenderObject) deeper = target;
      if (shared) continue;
      // Scrollable's gesture listeners surround the viewport and own all
      // blank space too. Keep gap expansion inside its content while retaining
      // its normal drag recognizers in the final hit path.
      if (target is RenderAbstractViewport) break;
      if (target is RenderEditable ||
          target is PlatformViewRenderBox ||
          (target is TextSpan && target.recognizer != null)) {
        return null;
      }
      if (target is RenderTapSlopGuard ||
          (target is RenderPointerListener &&
              _handlesContact(target) &&
              !_isBackgroundReceiver(target) &&
              !_isClearBackdrop(target) &&
              !_wrapsViewport(target))) {
        controls.add(target as RenderObject);
      }
    }
    // AbsorbPointer consumes a hit without adding an entry for itself. The
    // deepest recorded ancestor still reports that consumed child hit; an
    // opaque background with no child hit does not. Keep such shields intact.
    final first = direct.path.firstOrNull;
    // A sliver recorded without a deeper box already owns this hit (including
    // a directly consumed box child). Keep its axis-specific path untouched.
    if (first is SliverHitTestEntry) return null;
    if (first is BoxHitTestEntry) {
      final childHit = BoxHitTestResult();
      final consumed =
          first.target.hitTestChildren(
            childHit,
            // Use the recorded hit coordinate: a Transform may deliberately
            // apply its paint transform without transforming hit tests.
            position: first.localPosition,
          ) &&
          childHit.path.isEmpty;
      if (consumed) return null;
    }
    return controls;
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

  /// A listener as large as the whole app is not a row.
  bool _coversHost(RenderObject target) {
    if (target is! RenderBox) return false;
    final rect = MatrixUtils.transformRect(
      target.getTransformTo(this),
      Offset.zero & target.size,
    ).inflate(1);
    return rect.contains(Offset.zero) &&
        rect.contains(size.bottomRight(Offset.zero));
  }

  /// The invisible barrier behind every page: blank page space ends there, and
  /// it is not a control. A dialog's scrim is painted, so touches outside the
  /// dialog still dismiss it and never reach a button at the dialog's edge.
  bool _isClearBackdrop(RenderPointerListener target) {
    if (target.size.width < size.width || target.size.height < size.height) {
      return false;
    }
    RenderObject leaf = target;
    while (leaf is RenderProxyBox) {
      final child = leaf.child;
      if (child == null) return leaf is RenderConstrainedBox;
      leaf = child;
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
    // A viewport can reject a blank content hit, leaving only Scrollable's
    // opaque listener in the path. Its single-child wrapper chain still
    // identifies that listener as belonging to the scrolling container.
    RenderObject? child = target;
    while (child is RenderProxyBox) {
      child = child.child;
    }
    return child is RenderAbstractViewport;
  }

  /// Whether [position] lies before or after the list [area] scrolls in: a
  /// touch beside a menu closes it and never picks the item at its edge.
  /// Across the scrolling the area may be larger than the list (a chip row).
  bool _scrolledPast(RenderTapArea area, Offset position) {
    for (
      RenderObject? r = area.parent;
      r != null && !identical(r, this);
      r = r.parent
    ) {
      if (r is! RenderAbstractViewport || r is! RenderBox) continue;
      final box = r as RenderBox;
      final vertical = switch (r) {
        RenderViewportBase(:final axis) => axis == Axis.vertical,
        RenderObjectWithChildMixin<RenderBox>(:final child?) =>
          child.constraints.maxHeight == double.infinity,
        _ => true,
      };
      final rect = MatrixUtils.transformRect(
        box.getTransformTo(this),
        Offset.zero & box.size,
      );
      if (vertical
          ? position.dy < rect.top || position.dy >= rect.bottom
          : position.dx < rect.left || position.dx >= rect.right) {
        return true;
      }
    }
    return false;
  }

  /// The touch areas that cover [position] from outside their painted box,
  /// nearest first, each with the closest point inside that box.
  List<(RenderTapArea, Offset)> _areasAt(Offset position) {
    final found = <(double, RenderTapArea, Offset)>[];
    for (final area in RenderTapArea._attached) {
      if (!area.hasSize || area.size.isEmpty) continue;
      final tap = area.tapArea;
      if (tap.width <= area.size.width && tap.height <= area.size.height) {
        continue;
      }
      if (!_contains(this, area)) continue;
      final visual = MatrixUtils.transformRect(
        area.getTransformTo(this),
        Offset.zero & area.size,
      );
      // The finger does not shrink with a control that is scaled to fit.
      final reach = Rect.fromCenter(
        center: visual.center,
        width: tap.width > area.size.width
            ? math.max(visual.width, tap.width)
            : visual.width,
        height: tap.height > area.size.height
            ? math.max(visual.height, tap.height)
            : visual.height,
      );
      if (visual.contains(position) || !reach.contains(position)) continue;
      if (_scrolledPast(area, position)) continue;
      // Inset both closed and open edges: a fractional ancestor transform
      // can round the exact near edge just below zero during the inverse
      // hit-test transform. The routing point must be strictly inside.
      final insetX = math.min(1e-3, visual.width / 2);
      final insetY = math.min(1e-3, visual.height / 2);
      final inside = Offset(
        position.dx.clamp(visual.left + insetX, visual.right - insetX),
        position.dy.clamp(visual.top + insetY, visual.bottom - insetY),
      );
      found.add(((inside - position).distance, area, inside));
    }
    found.sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final (_, area, inside) in found) (area, inside)];
  }
}

/// Whether an enclosing host is resolving the actual visual hit path.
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
