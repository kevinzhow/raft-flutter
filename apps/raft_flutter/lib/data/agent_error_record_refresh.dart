import 'dart:async';

class AgentErrorRecordRefresh {
  AgentErrorRecordRefresh({
    required this.reread,
    this.delay = const Duration(milliseconds: 1500),
  });

  final Future<void> Function(String agentId) reread;
  final Duration delay;
  final _timers = <String, Timer>{};
  final _askedDetail = <String, String>{};

  static bool stale({
    required Object? lastRuntimeError,
    required String activity,
    required String detail,
  }) =>
      activity == 'error' &&
      !(lastRuntimeError is Map && lastRuntimeError['message'] == detail);

  void schedule(String agentId, String detail) {
    if (_askedDetail[agentId] == detail) return;
    _askedDetail[agentId] = detail;
    _timers[agentId]?.cancel();
    _timers[agentId] = Timer(delay, () {
      _timers.remove(agentId);
      unawaited(reread(agentId));
    });
  }

  void clear() {
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
    _askedDetail.clear();
  }
}
