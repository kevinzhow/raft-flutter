import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart' show RaftInteraction;

/// What stops a control's touch area short of [tapTargetSize].
enum TapStop {
  /// Nothing else takes the touch: the space around the control is wasted.
  dead,

  /// The row or card the control sits in takes the touch instead.
  parent,

  /// Another control, or the text of the row around it, is next to it and takes
  /// its own share.
  neighbour,

  /// The screen or the visible part of a scrolling area ends there.
  edge,
}

/// The size a finger needs (Android's guideline).
const tapTargetSize = 48.0;

/// The smallest size that passes (iOS's guideline, and the height of the Web's
/// phone rows and fields).
const tapTargetMinimum = 44.0;

/// Reach is measured in steps of this size, so it reads up to one step short on
/// each side.
const _step = .5;

/// How far a finger may land from the middle of one control and still hit it.
class TapTarget {
  const TapTarget({
    required this.element,
    required this.visual,
    required this.reach,
    required this.stops,
  });

  final Element element;
  final Rect visual;

  /// The area that really reaches the control, measured by hit testing.
  final Rect reach;
  final Map<AxisDirection, TapStop> stops;

  bool _wasted(AxisDirection a, AxisDirection b) =>
      [a, b].any((d) => stops[d] == TapStop.dead || stops[d] == TapStop.parent);

  /// Too small for a finger although there is room to be larger.
  bool get tooSmall =>
      reach.width < tapTargetMinimum - 2 * _step &&
          _wasted(AxisDirection.left, AxisDirection.right) ||
      reach.height < tapTargetMinimum - 2 * _step &&
          _wasted(AxisDirection.up, AxisDirection.down);
}

/// Every control with a tap handler on the topmost screen of [viewId], with
/// the area that really reaches it. Semantics rectangles are not used: a
/// control can announce 48 px while its parents reject touches beside it.
List<TapTarget> measureTapTargets(int viewId, Size screen) {
  final owners = <RenderObject, Element>{};
  void collect(Element e) {
    final w = e.widget;
    if (w is Offstage && w.offstage) return;
    if (w is IgnorePointer && w.ignoring) return;
    if (w is AbsorbPointer && w.absorbing) return;
    // Flutter's own text selection handles.
    if ('${w.runtimeType}' == '_SelectionHandleOverlay') return;
    if (w is GestureDetector &&
        (w.onTap != null || w.onTapUp != null || w.onTapDown != null)) {
      final box = e.renderObject;
      RenderObject? r = box;
      while (r is RenderProxyBox && r is! RenderPointerListener) {
        r = r.child;
      }
      if (r is RenderPointerListener) owners[r] = e;
    }
    e.visitChildren(collect);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(collect);

  bool isAncestor(RenderObject a, RenderObject of) {
    for (RenderObject? r = of.parent; r != null; r = r.parent) {
      if (identical(r, a)) return true;
    }
    return false;
  }

  /// The control that takes a touch at [p]: one with a tap handler, else
  /// something that listens to touches (a slider, a disabled button), else null.
  RenderObject? takes(Offset p) {
    final result = HitTestResult();
    WidgetsBinding.instance.hitTestInView(result, p, viewId);
    RenderObject? other;
    for (final entry in result.path) {
      final target = entry.target;
      if (owners.containsKey(target)) return target as RenderObject;
      if (target is RenderAbstractViewport) break;
      if (target is RenderEditable ||
          target is RenderPointerListener &&
              target.onPointerDown != null &&
              target.size.height < screen.height * .9) {
        other ??= target as RenderObject;
      }
    }
    return other;
  }

  bool onText(Offset p) {
    final result = HitTestResult();
    WidgetsBinding.instance.hitTestInView(result, p, viewId);
    return result.path.any((entry) => entry.target is TextSpan);
  }

  final out = <TapTarget>[];
  for (final MapEntry(key: ro, value: element) in owners.entries) {
    final box = ro as RenderBox;
    if (!box.attached || !box.hasSize || box.size.isEmpty) continue;
    final Rect visual;
    try {
      visual = MatrixUtils.transformRect(
        box.getTransformTo(null),
        Offset.zero & box.size,
      );
    } catch (_) {
      continue;
    }
    if (visual.width >= tapTargetSize && visual.height >= tapTargetSize) {
      continue;
    }
    var clip = Offset.zero & screen;
    for (RenderObject? r = ro.parent; r != null; r = r.parent) {
      if (r is RenderAbstractViewport && r is RenderBox) {
        final b = r as RenderBox;
        clip = clip.intersect(
          MatrixUtils.transformRect(
            b.getTransformTo(null),
            Offset.zero & b.size,
          ),
        );
      }
    }
    // Partly scrolled out: measured when it is fully visible.
    if (!clip.inflate(.5).contains(visual.topLeft) ||
        !clip.inflate(.5).contains(visual.bottomRight - const Offset(.5, .5))) {
      continue;
    }
    if (!identical(takes(visual.center), ro)) continue;
    final stops = <AxisDirection, TapStop>{};
    double reach(AxisDirection d) {
      final horizontal = axisDirectionToAxis(d) == Axis.horizontal;
      final half = (horizontal ? visual.width : visual.height) / 2;
      if (half * 2 >= tapTargetSize) return half;
      final step = switch (d) {
        AxisDirection.left => const Offset(-1, 0),
        AxisDirection.right => const Offset(1, 0),
        AxisDirection.up => const Offset(0, -1),
        AxisDirection.down => const Offset(0, 1),
      };
      for (var i = half; i < tapTargetSize / 2 - _step; i += _step) {
        final p = visual.center + step * (i + _step);
        if (!clip.contains(p)) {
          stops[d] = TapStop.edge;
          return i;
        }
        final hit = takes(p);
        if (identical(hit, ro)) continue;
        stops[d] = hit == null
            ? TapStop.dead
            : isAncestor(hit, ro) && !onText(p)
            ? TapStop.parent
            : TapStop.neighbour;
        return i;
      }
      return tapTargetSize / 2;
    }

    out.add(
      TapTarget(
        element: element,
        visual: visual,
        reach: Rect.fromLTRB(
          visual.center.dx - reach(AxisDirection.left),
          visual.center.dy - reach(AxisDirection.up),
          visual.center.dx + reach(AxisDirection.right),
          visual.center.dy + reach(AxisDirection.down),
        ),
        stops: stops,
      ),
    );
  }
  return out;
}

/// Every control on the current screen that a finger can only hit within less
/// than [tapTargetMinimum] although nothing else needs the space, described.
///
/// Fix a finding with the shared buttons, or wrap the control's
/// `GestureDetector` in `RaftTapTarget`.
List<String> tapTargetFindings(WidgetTester tester, {String surface = ''}) {
  final view = tester.view;
  String size(Rect r) =>
      '${r.width.toStringAsFixed(0)}x${r.height.toStringAsFixed(0)}';
  String describe(TapTarget t) {
    final owners = <String>[];
    t.element.visitAncestorElements((e) {
      final name = '${e.widget.runtimeType}';
      if (name.startsWith('Raft') || e.widget.key is ValueKey) {
        owners.add('$name${e.widget.key ?? ''}');
      }
      return owners.length < 5;
    });
    return '$surface: a finger reaches ${size(t.reach)} of '
        '${owners.join(' < ')} (drawn ${size(t.visual)} at '
        '${t.visual.center}; '
        '${t.stops.map((k, v) => MapEntry(k.name, v.name))})';
  }

  return [
    for (final t in measureTapTargets(
      view.viewId,
      view.physicalSize / view.devicePixelRatio,
    ))
      if (t.tooSmall && RaftInteraction.of(t.element).touch) describe(t),
  ];
}
