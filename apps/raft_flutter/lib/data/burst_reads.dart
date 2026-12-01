class BurstReads {
  final Map<String, DateTime> _at = {};
  int _directoryReads = 0;

  bool due(String name, Duration freshness) {
    final now = DateTime.now();
    final last = _at[name];
    if (last != null && now.difference(last) < freshness) return false;
    _at[name] = now;
    return true;
  }

  void clear() => _at.clear();

  bool get directoryReading => _directoryReads > 0;

  Future<T> directoryRead<T>(Future<T> Function() read) async {
    _directoryReads++;
    try {
      return await read();
    } finally {
      _directoryReads--;
    }
  }
}
