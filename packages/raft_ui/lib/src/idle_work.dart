import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

abstract final class RaftIdleWork {
  static const minDelay = Duration(milliseconds: 1);

  static bool get animating {
    final scheduler = SchedulerBinding.instance;
    return scheduler.schedulerPhase != SchedulerPhase.idle ||
        scheduler.transientCallbackCount > 0;
  }

  static Duration positive(Duration delay) =>
      delay < minDelay ? minDelay : delay;
}

class RaftIdleTimer {
  RaftIdleTimer({
    this.retry = const Duration(milliseconds: 250),
    Duration? maxRetry,
    this.canRun,
    this.yieldToAnimation = true,
  }) : maxRetry = maxRetry ?? retry;

  final Duration retry;

  final Duration maxRetry;

  final bool Function()? canRun;

  final bool yieldToAnimation;

  Timer? _timer;
  VoidCallback? _task;
  Duration _nextRetry = Duration.zero;
  int _blockedInARow = 0;
  static const _steadyPolls = 4;

  bool get isActive => _timer != null;

  @visibleForTesting
  int blockedPolls = 0;

  void start(Duration delay, VoidCallback task) {
    _timer?.cancel();
    _task = task;
    _nextRetry = retry;
    _blockedInARow = 0;
    _timer = Timer(RaftIdleWork.positive(delay), _fire);
  }

  void _fire() {
    final task = _task;
    _timer = null;
    if (task == null) return;
    if ((yieldToAnimation && RaftIdleWork.animating) ||
        !(canRun?.call() ?? true)) {
      blockedPolls++;
      _timer = Timer(RaftIdleWork.positive(_nextRetry), _fire);
      if (++_blockedInARow > _steadyPolls) {
        final doubled = _nextRetry * 2;
        _nextRetry = doubled > maxRetry ? maxRetry : doubled;
      }
      return;
    }
    _task = null;
    task();
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
    _task = null;
  }
}

class RaftForegroundPeriodic {
  RaftForegroundPeriodic(this.interval, this.onTick) {
    _listener = AppLifecycleListener(onStateChange: _changed);
    _changed(
      WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed,
    );
  }

  final Duration interval;
  final VoidCallback onTick;
  late final AppLifecycleListener _listener;
  Timer? _timer;

  bool get isRunning => _timer != null;

  void _changed(AppLifecycleState state) {
    final visible =
        state == AppLifecycleState.resumed ||
        state == AppLifecycleState.inactive;
    if (visible && _timer == null) {
      // ignore: raft_lints/avoid_unreviewed_idle_work -- RaftForegroundPeriodic itself: the sanctioned periodic timer; it stops while the app is hidden, paused or detached.
      _timer = Timer.periodic(RaftIdleWork.positive(interval), (_) => onTick());
    } else if (!visible) {
      _timer?.cancel();
      _timer = null;
    }
  }

  void dispose() {
    _timer?.cancel();
    _timer = null;
    _listener.dispose();
  }
}
