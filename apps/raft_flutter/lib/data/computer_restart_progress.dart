import 'dart:async';

class ComputerRestartProgress {
  const ComputerRestartProgress({
    this.requestId,
    this.done = false,
    this.error,
  });
  final String? requestId;
  final bool done;
  final String? error;
}

class ComputerRestartProgressStore {
  ComputerRestartProgressStore({required this.onChange});

  final void Function() onChange;
  final _entries = <String, ComputerRestartProgress>{};
  final _timers = <String, Timer>{};

  static const timeout = Duration(seconds: 60);
  static const doneLinger = Duration(seconds: 3);
  static const errorLinger = Duration(seconds: 4);

  ComputerRestartProgress? progress(String machineId) => _entries[machineId];

  void begin(String machineId) {
    _set(machineId, const ComputerRestartProgress());
    _arm(machineId, timeout, () {
      _set(
        machineId,
        ComputerRestartProgress(
          requestId: _entries[machineId]?.requestId,
          done: true,
          error:
              'Restart timed out. Check that the Computer is online and retry.',
        ),
      );
      _arm(machineId, doneLinger, () => _set(machineId, null));
    });
  }

  void accept(String machineId, String requestId) {
    final current = _entries[machineId];
    if (current == null || current.done) return;
    _entries[machineId] = ComputerRestartProgress(requestId: requestId);
    onChange();
  }

  void fail(String machineId, String error) {
    _set(machineId, ComputerRestartProgress(done: true, error: error));
    _arm(machineId, errorLinger, () => _set(machineId, null));
  }

  void complete(String machineId, String? requestId, bool ok, String? error) {
    final current = _entries[machineId];
    if (current == null || current.requestId != requestId) return;
    _set(
      machineId,
      ComputerRestartProgress(
        requestId: requestId,
        done: true,
        error: ok
            ? null
            : (error == null || error.isEmpty ? 'Restart failed.' : error),
      ),
    );
    _arm(machineId, doneLinger, () => _set(machineId, null));
  }

  void clearAll() {
    for (final t in _timers.values) {
      t.cancel();
    }
    _timers.clear();
    _entries.clear();
  }

  void dispose() {
    for (final t in _timers.values) {
      t.cancel();
    }
    _timers.clear();
  }

  void _arm(String id, Duration after, void Function() run) {
    _timers[id]?.cancel();
    _timers[id] = Timer(after, run);
  }

  void _set(String id, ComputerRestartProgress? value) {
    if (value == null) {
      _timers.remove(id)?.cancel();
      if (_entries.remove(id) == null) return;
    } else {
      _entries[id] = value;
    }
    onChange();
  }
}
