class Freshness {
  Freshness(this.window, {DateTime Function()? now})
    : _now = now ?? DateTime.now;
  final Duration window;
  final DateTime Function() _now;
  DateTime? _at;

  bool due() {
    final now = _now();
    final last = _at;
    if (last != null && now.difference(last) < window) return false;
    _at = now;
    return true;
  }

  void touch() => _at = _now();

  void reset() => _at = null;
}
