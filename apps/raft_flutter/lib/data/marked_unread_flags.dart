class MarkedUnreadFlags {
  final Map<String, ({int version, bool marked})> _states = {};
  Set<String> _marked = const {};

  Set<String> get marked => _marked;

  bool contains(String? scopeId) =>
      scopeId != null && _marked.contains(scopeId);

  bool accept(String scopeId, int version, bool markedUnread) {
    final held = _states[scopeId];
    if (held != null && version < held.version) return false;
    if (held != null && version == held.version) {
      if (!markedUnread || held.marked) return false;
      _states[scopeId] = (version: version, marked: true);
      return _set(scopeId, true);
    }
    _states[scopeId] = (version: version, marked: markedUnread);
    return _set(scopeId, markedUnread);
  }

  bool acceptFrontier(String scopeId, Object? frontier) {
    if (frontier is! Map) return false;
    if (frontier['kind'] == 'absent') {
      _states.remove(scopeId);
      return _set(scopeId, false);
    }
    final version = frontier['readStateVersion'];
    if (frontier['kind'] != 'present' || version is! int || version < 0) {
      return false;
    }
    return accept(scopeId, version, frontier['markedUnread'] == true);
  }

  bool clearForRead(String scopeId) {
    final held = _states[scopeId];
    if (held != null) _states[scopeId] = (version: held.version, marked: false);
    return _set(scopeId, false);
  }

  bool clearAllForRead() {
    if (_marked.isEmpty) return false;
    for (final id in _marked) {
      final held = _states[id];
      if (held != null) _states[id] = (version: held.version, marked: false);
    }
    _marked = const {};
    return true;
  }

  void reset() {
    _states.clear();
    _marked = const {};
  }

  bool _set(String scopeId, bool marked) {
    if (_marked.contains(scopeId) == marked) return false;
    _marked = marked ? {..._marked, scopeId} : ({..._marked}..remove(scopeId));
    return true;
  }
}
