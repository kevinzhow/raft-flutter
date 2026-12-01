import 'dart:async';

import 'package:flutter/widgets.dart';

class InboxBackgroundRefresh {
  InboxBackgroundRefresh({
    required this.read,
    required this.now,
    bool Function()? hidden,
    this.watched = _always,
  }) : hidden = hidden ?? appHidden;

  static bool _always() => true;

  static const interval = Duration(milliseconds: 2500);

  final void Function() read;
  final DateTime Function() now;
  final bool Function() hidden;

  final bool Function() watched;

  DateTime? _lastResetStartedAt;
  Timer? _timer;
  bool _owed = false;

  static bool appHidden() {
    final state = WidgetsBinding.instance.lifecycleState;
    return state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached;
  }

  bool get pending => _timer != null;

  bool get owed => _owed;

  void noteResetStarted() => _lastResetStartedAt = now();

  void request() {
    if (_waitsForShow()) return;
    if (_timer != null) return;
    final last = _lastResetStartedAt;
    final wait = last == null
        ? Duration.zero
        : last.add(interval).difference(now());
    if (wait <= Duration.zero) return _run();
    if (!watched()) {
      _owed = true;
      return;
    }
    _timer = Timer(wait, () {
      _timer = null;
      _run();
    });
  }

  void _run() {
    if (_waitsForShow()) return;
    read();
  }

  bool deferWhileHidden() => _waitsForShow();

  bool _waitsForShow() {
    if (!hidden()) return false;
    _owed = true;
    return true;
  }

  bool takeOwed() {
    final owed = _owed || _timer != null;
    _owed = false;
    _timer?.cancel();
    _timer = null;
    return owed;
  }

  void suspend() {
    if (_timer == null) return;
    _timer!.cancel();
    _timer = null;
    _owed = true;
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
    _owed = false;
    _lastResetStartedAt = null;
  }
}
