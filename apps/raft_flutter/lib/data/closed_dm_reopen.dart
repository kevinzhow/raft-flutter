class ClosedDmReopen {
  String? _seen;
  bool _primed = false;

  List<String>? sync(String? openDmId, List<String> hidden) {
    final first = !_primed;
    _primed = true;
    if (openDmId == _seen) return null;
    _seen = openDmId;
    if (openDmId == null || first || !hidden.contains(openDmId)) return null;
    return [
      for (final id in hidden)
        if (id != openDmId) id,
    ];
  }
}
