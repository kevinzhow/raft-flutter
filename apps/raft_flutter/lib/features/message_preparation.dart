import 'dart:collection';

import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart' show RaftIdleTimer;

bool messagePreparationRouteIsIdle(ModalRoute<dynamic>? route) {
  if (route == null) return true;
  bool moving(Animation<double>? animation) =>
      animation?.status == AnimationStatus.forward ||
      animation?.status == AnimationStatus.reverse;
  return route.isCurrent &&
      !route.navigator!.userGestureInProgress &&
      !moving(route.animation) &&
      !moving(route.secondaryAnimation);
}

class MessagePreparation {
  MessagePreparation({
    required this.isIdle,
    void Function(VoidCallback)? scheduleIdle,
  }) : _scheduleIdle = scheduleIdle ?? ((task) => task()) {
    _timer = RaftIdleTimer(
      maxRetry: const Duration(seconds: 1),
      canRun: isIdle,
    );
  }
  final void Function(VoidCallback) _scheduleIdle;

  final bool Function() isIdle;
  final _jobs = Queue<VoidCallback>();
  late final RaftIdleTimer _timer;
  int _revision = 0;
  bool _disposed = false;

  void replace(Iterable<VoidCallback> jobs) {
    cancel();
    if (_disposed) return;
    _jobs.addAll(jobs.take(64));
    _arm(const Duration(milliseconds: 250));
  }

  void cancel() {
    ++_revision;
    _timer.cancel();
    _jobs.clear();
  }

  void _arm(Duration delay) {
    if (_disposed || _jobs.isEmpty) return;
    _timer.start(delay, _run);
  }

  void _run() {
    if (_disposed || _jobs.isEmpty) return;
    final revision = _revision;
    _scheduleIdle(() {
      if (_disposed || revision != _revision) return;
      if (isIdle()) _jobs.removeFirst()();
      _arm(const Duration(milliseconds: 16));
    });
  }

  void dispose() {
    _disposed = true;
    cancel();
  }
}
