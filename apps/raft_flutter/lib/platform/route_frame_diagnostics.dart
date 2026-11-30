import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

typedef _D = RouteFrameDiagnostics;

abstract final class RouteFrameDiagnostics {
  static const enabled = bool.fromEnvironment('RAFT_ROUTE_FRAME_DIAGNOSTICS');
  static String screen = 'startup';
  static final _pending = <Map<String, Object?>>[];
  static Timer? _timer;
  static final _scopes = <String, int>{};
  static int _begin = 0, drawStarted = 0, _dropped = 0;

  static int now() => developer.Timeline.now;
  static void initialize(WidgetsBinding binding) {
    if (!enabled || _timer != null) return;
    binding.addTimingsCallback((frames) {
      for (final f in frames) {
        _add({
          'kind': 'frame',
          'vsync': f.timestampInMicroseconds(ui.FramePhase.vsyncStart),
          'buildStart': f.timestampInMicroseconds(ui.FramePhase.buildStart),
          'buildUs': f.buildDuration.inMicroseconds,
          'rasterUs': f.rasterDuration.inMicroseconds,
          'rasterStart': f.timestampInMicroseconds(ui.FramePhase.rasterStart),
          'number': f.frameNumber,
        });
      }
    });
    // ignore: raft_lints/avoid_unreviewed_idle_work, raft_lints/avoid_unreleased_resource -- 3 s flush of the opt-in route frame probe; only created when the diagnostics flag is on, never in a normal run, and it lives for the whole run by design.
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _flush());
  }

  static void begin() {
    if (!enabled) return;
    _begin = now();
    _scopes.clear();
  }

  static void end() {
    if (!enabled || _begin == 0) return;
    _add({
      'kind': 'ui',
      'start': _begin,
      'uiUs': now() - _begin,
      'screen': screen,
      'scopes': Map.of(_scopes),
    });
    _begin = 0;
  }

  static void scope(String name, int start) {
    if (!enabled) return;
    _scopes[name] = (_scopes[name] ?? 0) + now() - start;
  }

  static void location(String next) {
    if (!enabled || screen == next) return;
    screen = next;
    _add({'kind': 'route', 'screen': next, 'start': now()});
  }

  static void _measure(String name, void Function() fn) {
    final s = now();
    fn();
    scope(name, s);
  }

  static void _add(Map<String, Object?> r) =>
      _pending.length < 800 ? _pending.add(r) : _dropped++;

  static void _log(Map<String, Object?> r) =>
      debugPrintSynchronously('RAFT_ROUTE_PERF ${jsonEncode(r)}');

  static void _flush() {
    if (_timer == null || _pending.isEmpty) return;
    final rows = List.of(_pending);
    _pending.clear();
    final start = now(), dropped = _dropped;
    _dropped = 0;
    for (final r in rows) {
      _log(r);
    }
    _log({
      'kind': 'probeFlush',
      'start': start,
      'end': now(),
      'records': rows.length,
      'dropped': dropped,
    });
  }
}

final class RouteFramePipelineOwner extends PipelineOwner {
  RouteFramePipelineOwner() : super(onSemanticsUpdate: (_) {});

  @override
  void flushLayout() => _D._measure('layoutUs', () {
    _D.scope('widgetBuildUs', _D.drawStarted);
    super.flushLayout();
  });

  @override
  void flushCompositingBits() =>
      _D._measure('compositingUs', super.flushCompositingBits);

  @override
  void flushPaint() => _D._measure('paintUs', super.flushPaint);

  @override
  void flushSemantics() => _D._measure('semanticsUs', super.flushSemantics);
}

class RouteFrameProbe extends SingleChildRenderObjectWidget {
  const RouteFrameProbe({super.key, required super.child});
  @override
  RenderObject createRenderObject(BuildContext context) => _RouteFrameProbe();
}

class _RouteFrameProbe extends RenderProxyBox {
  @override
  void performLayout() => _D._measure('pageLayoutUs', super.performLayout);

  @override
  void paint(PaintingContext context, Offset offset) =>
      _D._measure('pagePaintUs', () => super.paint(context, offset));
}
