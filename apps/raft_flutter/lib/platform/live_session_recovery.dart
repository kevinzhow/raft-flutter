import 'dart:async';

import 'package:raft_client/raft_client.dart' show RaftEvent;
import 'package:raft_ui/raft_ui.dart' show RaftForegroundPeriodic;

import '../data/workspace_controller.dart';

/// One visible-session watchdog per root coordinator. The directory owns the
/// accepted state; this host only schedules its bounded recovery policy.
class LiveSessionRecovery {
  LiveSessionRecovery({DateTime Function()? clock, Stream<void>? systemWakes})
    : clock = clock ?? DateTime.now {
    _systemWakes = systemWakes?.listen((_) {
      final workspace = _workspace;
      if (workspace == null) return;
      _lastTick = this.clock();
      _wakePending = !workspace.foreground;
      if (!_wakePending) workspace.resumeLiveSession();
    }, onError: (Object _) {});
  }
  final DateTime Function() clock;
  WorkspaceController? _workspace;
  StreamSubscription<RaftEvent>? _connection;
  late final StreamSubscription<void>? _systemWakes;
  RaftForegroundPeriodic? _timer;
  DateTime? _hiddenAt, _lastTick;
  bool _wakePending = false;

  // Web 1.63 resumeActivityReread: mobile apps can be frozen within seconds.
  // A brief focus change still recovers the socket and pays owed reads.
  static const _desktopFloor = Duration(minutes: 1);

  void noteHidden() {
    _hiddenAt ??= clock();
    _lastTick = null;
  }

  // A visible but unfocused window keeps ticking. After sleep either the
  // first tick or the return to focus can observe the gap first.
  bool _missedTicks(DateTime now) {
    final last = _lastTick;
    _lastTick = now;
    return _timer != null &&
        _hiddenAt == null &&
        last != null &&
        now.difference(last) >= _desktopFloor;
  }

  bool takeResumeRead({required bool mobile}) {
    final now = clock();
    final hidden = _hiddenAt;
    final wake = _missedTicks(now) || _wakePending;
    _hiddenAt = null;
    _wakePending = false;
    final floor = mobile ? const Duration(seconds: 5) : _desktopFloor;
    return wake || hidden != null && now.difference(hidden) >= floor;
  }

  void bind(WorkspaceController? workspace) {
    final root = workspace?.ownsClient == true ? workspace : null;
    if (identical(root, _workspace)) return;
    _stopTimer();
    _hiddenAt = null;
    _wakePending = false;
    unawaited(_connection?.cancel());
    _workspace = root;
    _connection = root?.client.events.listen((event) {
      if (event.name == 'connected' ||
          event.name == 'disconnected' ||
          event.name == 'connection:error') {
        _syncTimer();
      }
    }, onDone: _stopTimer);
    _syncTimer();
  }

  void _stopTimer() {
    _timer?.dispose();
    _timer = null;
  }

  void _syncTimer() {
    if (_workspace?.client.connected != true) {
      _stopTimer();
      return;
    }
    if (_timer != null) return;
    _lastTick = clock();
    _timer = RaftForegroundPeriodic(const Duration(seconds: 10), _check);
  }

  void _check() {
    final now = clock();
    final workspace = _workspace;
    if (workspace != null && _missedTicks(now)) {
      if (workspace.foreground) {
        unawaited(workspace.activityUnreadIfBound?.refreshOnResume());
      } else {
        _wakePending = true;
      }
    }
    workspace?.services.liveConnection?.check(now: now);
  }

  void dispose() {
    unawaited(_systemWakes?.cancel());
    _stopTimer();
    unawaited(_connection?.cancel());
    _connection = null;
    _workspace = null;
  }
}
