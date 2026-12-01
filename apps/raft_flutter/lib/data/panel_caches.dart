class ServerBoundCache<K, V extends Object> {
  ServerBoundCache(this._identity, {this.limit = 64, this.onEvict});

  final String? Function() _identity;
  final int limit;
  final void Function(V value)? onEvict;
  final Map<K, V> _entries = {};
  String? _bound;

  int get length => _entries.length;

  bool _synchronize() {
    final now = _identity();
    if (now == null) {
      clear();
      _bound = null;
      return false;
    }
    if (now != _bound) {
      clear();
      _bound = now;
    }
    return true;
  }

  V? peek(K key) {
    if (!_synchronize()) return null;
    final value = _entries.remove(key);
    if (value != null) _entries[key] = value;
    return value;
  }

  V put(K key, V value) {
    if (!_synchronize()) return value;
    final old = _entries.remove(key);
    if (old != null && !identical(old, value)) onEvict?.call(old);
    _entries[key] = value;
    while (_entries.length > limit) {
      final eldest = _entries.keys.first;
      final dropped = _entries.remove(eldest);
      if (dropped != null) onEvict?.call(dropped);
    }
    return value;
  }

  V putIfAbsent(K key, V Function() create) => peek(key) ?? put(key, create());

  void remove(K key) {
    final value = _entries.remove(key);
    if (value != null) onEvict?.call(value);
  }

  void removeWhere(bool Function(K key, V value) test) {
    for (final key in _entries.keys.toList()) {
      final value = _entries[key]!;
      if (test(key, value)) {
        _entries.remove(key);
        onEvict?.call(value);
      }
    }
  }

  void clear() {
    final values = _entries.values.toList();
    _entries.clear();
    for (final value in values) {
      onEvict?.call(value);
    }
  }
}

class TaskHistorySnapshot {
  const TaskHistorySnapshot(this.channelId, this.events);
  final String channelId;
  final List<Map<String, dynamic>> events;
}
