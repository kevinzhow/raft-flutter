import 'dart:collection';

import 'package:flutter/foundation.dart';

class RaftLruCache<K, V> {
  RaftLruCache(this.capacity) : assert(capacity > 0);
  final int capacity;
  final _entries = LinkedHashMap<K, V>();

  @visibleForTesting
  int hits = 0, misses = 0;

  int get length => _entries.length;

  V? peek(K key) => _entries[key];
  bool containsKey(K key) => _entries.containsKey(key);

  V putIfAbsent(K key, V Function() compute) {
    if (_entries.containsKey(key)) {
      hits++;
      final existing = _entries.remove(key) as V;
      _entries[key] = existing;
      return existing;
    }
    misses++;
    final value = compute();
    _entries[key] = value;
    if (_entries.length > capacity) _entries.remove(_entries.keys.first);
    return value;
  }

  void clear() {
    _entries.clear();
    hits = misses = 0;
  }
}
