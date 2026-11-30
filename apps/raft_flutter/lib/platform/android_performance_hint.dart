import 'dart:async';
import 'dart:ffi';
import 'dart:io';
import 'dart:ui' show Display, FlutterView;

import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../src/third_party/performance_hint.g.dart';
import '../src/third_party/unistd.g.dart';
import 'route_frame_diagnostics.dart';

const androidPerformanceHintsEnabled = bool.fromEnvironment(
  'RAFT_ANDROID_PERFORMANCE_HINT',
  defaultValue: true,
);

abstract interface class PerformanceHintBackend {
  bool open(int targetNanos);
  int updateTarget(int targetNanos);
  int report(int actualNanos);
  int reset();
  void close();
}

class _AndroidHintBackend implements PerformanceHintBackend {
  _AndroidHintBackend(this.canReset);
  final bool canReset;
  Pointer<APerformanceHintSession> _s = nullptr;
  int? tid;

  static PerformanceHintBackend? load() {
    if (!androidPerformanceHintsEnabled || !Platform.isAndroid || kDebugMode) {
      return null;
    }
    try {
      DynamicLibrary.open('libandroid.so');
      final lib = DynamicLibrary.process();
      const syms = [
        'APerformanceHint_getManager',
        'APerformanceHint_createSession',
        'APerformanceHint_closeSession',
        'APerformanceHint_updateTargetWorkDuration',
        'APerformanceHint_reportActualWorkDuration',
        'gettid',
      ];
      if (syms.any((s) => !lib.providesSymbol(s))) return null;
      return _AndroidHintBackend(
        lib.providesSymbol('APerformanceHint_notifyWorkloadReset'),
      );
    } catch (_) {
      return null;
    }
  }

  @override
  bool open(int targetNanos) {
    final mgr = APerformanceHint_getManager();
    if (mgr == nullptr) return false;
    final tids = calloc<Int32>();
    try {
      tids.value = tid = gettid();
      _s = APerformanceHint_createSession(mgr, tids, 1, targetNanos);
      return _s != nullptr;
    } finally {
      calloc.free(tids);
    }
  }

  @override
  int updateTarget(int targetNanos) =>
      APerformanceHint_updateTargetWorkDuration(_s, targetNanos);

  @override
  int report(int actualNanos) => gettid() != tid
      ? 32
      : APerformanceHint_reportActualWorkDuration(_s, actualNanos);

  @override
  int reset() {
    if (!canReset) return 0;
    final id = 'raft-ui-frame-burst'.toNativeUtf8();
    try {
      return APerformanceHint_notifyWorkloadReset(_s, true, false, id.cast());
    } finally {
      calloc.free(id);
    }
  }

  @override
  void close() {
    if (_s == nullptr) return;
    APerformanceHint_closeSession(_s);
    _s = nullptr;
  }
}

@visibleForTesting
double displayRefreshRateOf(
  Iterable<FlutterView> views,
  Iterable<Display> displays,
) {
  if (views.isEmpty || displays.isEmpty) return 60;
  double sane(double r) => r > 0 ? r : 60;
  try {
    // ignore: raft_lints/avoid_view_display -- the one guarded read: a view without a display throws, caught below.
    return sane(views.first.display.refreshRate);
    // ignore: avoid_catching_errors -- FlutterView.display has no nullable form; a view without a display (sleep, unplugged screen) throws a null-check error, and a frame must never fail on it.
  } on Error {
    return sane(displays.first.refreshRate);
  }
}

class PerformanceHintController {
  PerformanceHintController(this.backend);
  final PerformanceHintBackend? backend;
  final _clk = Stopwatch()..start();
  Timer? _idle;
  int _last = 0, _tgt = 0, sessionsOpened = 0, reports = 0, resets = 0;
  int errors = 0;
  bool _on = false, _fg = true, _bad = false;

  bool get active => _on;
  Map<String, Object> get diagnostics => {
    'enabled': androidPerformanceHintsEnabled,
    'backendAvailable': backend != null,
    'active': active,
    'sessionsOpened': sessionsOpened,
    'reports': reports,
    'resets': resets,
    'errors': errors,
    'scope': 'Dart UI CPU; excludes raster/GPU',
    if (backend case final _AndroidHintBackend b) ...{
      'uiThreadId': b.tid ?? 0,
      'advanceResetAvailable': b.canReset,
    },
  };

  static int targetForRefreshRate(double refreshRate) {
    final hz = refreshRate.isFinite && refreshRate >= 1 ? refreshRate : 60.0;
    return (1000000000 / hz).round().clamp(1, 1000000000);
  }

  void begin(double refreshRate) {
    final b = backend;
    if (b == null || !_fg || _bad) return;
    _last = _clk.elapsedMicroseconds;
    final target = targetForRefreshRate(refreshRate);
    try {
      if (!_on) {
        if (!b.open(target)) {
          _bad = true;
          return;
        }
        _on = true;
        _tgt = target;
        sessionsOpened++;
        final r = b.reset();
        if (r != 0 && r != 16) return _fail();
        resets++;
        _idle = Timer(const Duration(milliseconds: 400), _expire);
      } else if (_tgt != target) {
        if (b.updateTarget(target) != 0) return _fail();
        _tgt = target;
      }
    } catch (_) {
      _fail();
    }
  }

  void report(int durationNanos) {
    if (!_on || durationNanos <= 0) return;
    _last = _clk.elapsedMicroseconds;
    try {
      if (backend!.report(durationNanos) != 0) {
        _fail();
      } else {
        reports++;
      }
    } catch (_) {
      _fail();
    }
  }

  void setForeground(bool foreground) {
    _fg = foreground;
    if (!foreground) close();
  }

  void _expire() {
    _idle = null;
    final rem = 400000 - (_clk.elapsedMicroseconds - _last);
    if (rem > 0 && _on) {
      _idle = Timer(Duration(microseconds: rem), _expire);
    } else {
      close();
    }
  }

  void _fail() {
    errors++;
    _bad = true;
    close();
  }

  void close() {
    _idle?.cancel();
    _idle = null;
    if (!_on) return;
    _on = false;
    try {
      backend!.close();
    } catch (_) {
      errors++;
    }
  }
}

mixin AndroidPerformanceHintBinding on WidgetsBinding {
  PerformanceHintController? _hints;
  Stopwatch? _fc;
  Map<String, Object>? get performanceHintDiagnostics => _hints?.diagnostics;

  @override
  PipelineOwner createRootPipelineOwner() => RouteFrameDiagnostics.enabled
      ? RouteFramePipelineOwner()
      : super.createRootPipelineOwner();

  @override
  void drawFrame() {
    if (RouteFrameDiagnostics.enabled) {
      RouteFrameDiagnostics.drawStarted = RouteFrameDiagnostics.now();
    }
    super.drawFrame();
  }

  @override
  void initInstances() {
    super.initInstances();
    if (RouteFrameDiagnostics.enabled) RouteFrameDiagnostics.initialize(this);
    _hints = PerformanceHintController(_AndroidHintBackend.load())
      ..setForeground(
        lifecycleState == null || lifecycleState == AppLifecycleState.resumed,
      );
  }

  void _beginHint() {
    final h = _hints;
    if (h == null || h.backend == null) return;
    h.begin(
      displayRefreshRateOf(
        platformDispatcher.views,
        platformDispatcher.displays,
      ),
    );
  }

  @override
  void scheduleFrame() {
    _beginHint();
    // ignore: raft_lints/avoid_unreviewed_idle_work -- Binding override that observes scheduleFrame to open a performance-hint session; it forwards to super and requests none.
    super.scheduleFrame();
  }

  @override
  void handleBeginFrame(Duration? rawTimeStamp) {
    if (RouteFrameDiagnostics.enabled) RouteFrameDiagnostics.begin();
    _beginHint();
    if (_hints?.active == true) _fc = Stopwatch()..start();
    super.handleBeginFrame(rawTimeStamp);
  }

  @override
  void handleDrawFrame() {
    try {
      super.handleDrawFrame();
    } finally {
      if (RouteFrameDiagnostics.enabled) RouteFrameDiagnostics.end();
      final c = _fc;
      _fc = null;
      if (c != null) {
        c.stop();
        _hints?.report((c.elapsedTicks * 1000000000 / c.frequency).round());
      }
    }
  }

  @override
  void handleAppLifecycleStateChanged(AppLifecycleState state) {
    _hints?.setForeground(state == AppLifecycleState.resumed);
    super.handleAppLifecycleStateChanged(state);
  }
}

class RaftWidgetsFlutterBinding extends WidgetsFlutterBinding
    with AndroidPerformanceHintBinding {
  static WidgetsBinding ensureInitialized() {
    try {
      return WidgetsBinding.instance;
    } on Error {
      return RaftWidgetsFlutterBinding();
    }
  }
}
