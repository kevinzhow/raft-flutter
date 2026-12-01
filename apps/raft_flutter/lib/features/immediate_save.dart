import 'package:flutter/foundation.dart';
import 'package:raft_ui/raft_ui.dart';

class ImmediateSave<T> {
  ImmediateSave(this._changed);
  final VoidCallback _changed;
  RaftImmediateSaveState state = RaftImmediateSaveState.idle;

  T? pending;
  int _sequence = 0;

  Future<bool> run(
    T next,
    Future<void> Function() apply,
    String Function(Object error) failure,
  ) async {
    final id = ++_sequence;
    pending = next;
    state = const RaftImmediateSaveState(saving: true);
    _changed();
    var stored = true;
    try {
      await apply();
      if (id == _sequence) state = RaftImmediateSaveState.idle;
    } catch (error) {
      stored = false;
      if (id == _sequence) {
        state = RaftImmediateSaveState(failure: failure(error));
      }
    }
    if (id == _sequence) {
      pending = null;
      _changed();
    }
    return stored;
  }

  void reset() {
    _sequence++;
    pending = null;
    state = RaftImmediateSaveState.idle;
  }
}
