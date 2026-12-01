import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

const raftMessageTapMoveTolerance = 10.0;

const raftMessageDoubleTapWindow = Duration(milliseconds: 300);

const raftMessageTapDelay = Duration(milliseconds: 250);

const raftMessageTapControl = _TapMarker('control');

const raftMessageTapBoundary = _TapMarker('boundary');

class _TapMarker {
  const _TapMarker(this.name);
  final String name;
}

Widget raftMessageTapControlRegion(Widget child) =>
    MetaData(metaData: raftMessageTapControl, child: child);

bool raftTouchLandsOnControl(Offset position, int viewId) {
  final result = HitTestResult();
  WidgetsBinding.instance.hitTestInView(result, position, viewId);
  for (final entry in result.path) {
    final target = entry.target;
    if (target is RenderMetaData) {
      if (identical(target.metaData, raftMessageTapBoundary)) return false;
      if (identical(target.metaData, raftMessageTapControl)) return true;
    }
    if (target is TextSpan && target.recognizer != null) return true;
    if (target is RenderEditable) return true;
    if (target is RenderMouseRegion &&
        target.cursor == SystemMouseCursors.click) {
      return true;
    }
    if (target is RenderSemanticsGestureHandler &&
        (target.onTap != null || target.onLongPress != null)) {
      return true;
    }
  }
  return false;
}

class RaftMessageTouchTaps {
  RaftMessageTouchTaps({required this.onPressedChanged});

  final ValueChanged<bool> onPressedChanged;

  VoidCallback? onTap;

  ValueChanged<Offset>? onDoubleTap;

  bool enabled = true;

  bool longPressFired = false;

  bool Function() listMoving = () => false;

  ({Offset start, bool tap})? _touch;
  int? _pointer;
  ({Duration at, Offset point})? _lastTap;
  Timer? _pending;
  bool _owed = false;

  void _setPressed(bool value) => onPressedChanged(value);

  void _payOwedTap() {
    if (!_owed) return;
    _owed = false;
    _setPressed(false);
    onTap?.call();
  }

  void _clearPending() {
    _pending?.cancel();
    _pending = null;
  }

  static bool _within(Offset a, Offset b) =>
      (a - b).distance <= raftMessageTapMoveTolerance;

  void pointerDown(PointerDownEvent event) {
    if (!enabled || event.kind != PointerDeviceKind.touch) return;
    if (_pointer != null) {
      _touch = null;
      return;
    }
    _pointer = event.pointer;
    longPressFired = false;
    final previous = _lastTap;
    if (previous != null &&
        event.timeStamp - previous.at > raftMessageDoubleTapWindow) {
      _lastTap = null;
    }
    final tap =
        !listMoving() && !raftTouchLandsOnControl(event.position, event.viewId);
    if (_pending != null) {
      _clearPending();
      _owed = true;
    }
    _touch = (start: event.position, tap: tap);
  }

  void pointerMove(PointerMoveEvent event) {
    final touch = _touch;
    if (touch == null || event.pointer != _pointer || !touch.tap) return;
    if (!_within(touch.start, event.position)) {
      _touch = (start: touch.start, tap: false);
    }
  }

  void pointerCancel(PointerCancelEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    _touch = null;
    _lastTap = null;
    _payOwedTap();
  }

  void pointerUp(PointerUpEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    final touch = _touch;
    _touch = null;
    if (touch == null) return;
    if (longPressFired) {
      _owed = false;
      _lastTap = null;
      _setPressed(false);
      return;
    }
    if (!touch.tap || !_within(touch.start, event.position)) {
      _lastTap = null;
      _payOwedTap();
      return;
    }
    final previous = _lastTap;
    final doubleTap = onDoubleTap;
    if (doubleTap != null &&
        previous != null &&
        _within(previous.point, touch.start)) {
      _lastTap = null;
      _owed = false;
      _setPressed(false);
      doubleTap(event.position);
      return;
    }
    _payOwedTap();
    _lastTap = doubleTap == null
        ? null
        : (at: event.timeStamp, point: touch.start);
    final tap = onTap;
    if (tap == null) return;
    if (doubleTap == null) {
      tap();
      return;
    }
    _setPressed(true);
    _pending = Timer(raftMessageTapDelay, () {
      _pending = null;
      _lastTap = null;
      _setPressed(false);
      if (enabled) onTap?.call();
    });
  }

  void dispose() {
    _clearPending();
  }
}
