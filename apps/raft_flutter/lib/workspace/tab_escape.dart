/// Web shell/escape.ts: a tab's layers run last registered first. Instances
/// belong to a shell mount, so retired accounts cannot keep handling Escape.
class TabEscape {
  final _stacks = <String, List<bool Function()>>{};

  void Function() register(String tab, bool Function() handler) {
    final stack = _stacks.putIfAbsent(tab, () => []);
    stack.add(handler);
    return () {
      final current = _stacks[tab];
      if (current == null) return;
      final index = current.lastIndexOf(handler);
      if (index >= 0) current.removeAt(index);
      if (current.isEmpty) _stacks.remove(tab);
    };
  }

  bool run(String tab) {
    for (final handler in List.of(
      _stacks[tab] ?? <bool Function()>[],
    ).reversed) {
      if (handler()) return true;
    }
    return false;
  }

  void remove(String tab) => _stacks.remove(tab);
  void clear() => _stacks.clear();
}
