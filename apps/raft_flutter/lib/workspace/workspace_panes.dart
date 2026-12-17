export 'pane_persistence.dart';
export 'pane_squeeze.dart';

/// Web workspace/shell/paneLayout.ts:12,14 and tabsStore.ts:44,46.
const workspaceMaxColumns = 4;
const workspacePaneMinHeight = 200.0;
const workspaceMaxAnchors = 200;
const workspaceMaxClosed = 20;

/// Web 9f157daf workspace/tabModule.ts:47-110. Payload is immutable; modules
/// validate it and own identity, rather than the shell guessing from a URL.
class ObjectRef {
  ObjectRef(this.kind, Map<String, Object?> fields)
    : fields = Map.unmodifiable(fields);
  final String kind;
  final Map<String, Object?> fields;
  Map<String, Object?> toJson() => {...fields, 'kind': kind};
}

enum TabLayout { wide, narrow, phone }

enum TabAvailability { loading, ready, unavailable, actionable, closed }

enum TabPlacement { beside, tab, main, elsewhere }

enum BackgroundLayer { inline, fixed }

class TabLabel {
  const TabLabel(this.title, {this.source = 'object', this.prefix});
  final String? title;
  final String source;
  final String? prefix;
}

/// Web tabModule.ts:175-240. No widget, API or native ownership here.
abstract class WorkspaceTabModule {
  String get kind;
  String? key(ObjectRef ref);
  bool restores(ObjectRef ref) => key(ref) != null;
  TabLabel label(ObjectRef ref) => const TabLabel(null);
  TabAvailability availability(ObjectRef ref) => TabAvailability.loading;
  TabPlacement placement(ObjectRef ref, String source) =>
      source == 'list' ? TabPlacement.beside : TabPlacement.tab;
  BackgroundLayer background(ObjectRef ref) => BackgroundLayer.inline;
  bool keepLoaded(ObjectRef ref) => false;
  bool escape(String tabId) => false;
  bool hasToolRow(ObjectRef ref) => false;
  int? newCount(ObjectRef ref) => null;
  bool newDot(ObjectRef ref) => false;
}

class ModuleRegistry {
  ModuleRegistry(Iterable<WorkspaceTabModule> modules) {
    for (final module in modules) {
      if (_modules.containsKey(module.kind)) {
        throw ArgumentError('Duplicate module: ${module.kind}');
      }
      _modules[module.kind] = module;
    }
  }
  final _modules = <String, WorkspaceTabModule>{};
  String? key(ObjectRef ref, {bool restoring = false}) {
    try {
      final module = _modules[ref.kind];
      if (module == null || (restoring && !module.restores(ref))) return null;
      final key = module.key(ref);
      return key == null || key.isEmpty ? null : '${ref.kind}:$key';
    } catch (_) {
      return null;
    }
  }
}

class PaneTab {
  PaneTab(this.id, this.anchor, this.key, this.ref);
  final String id, anchor, key;
  ObjectRef ref;
  int openSeq = 1;
}

class ShellPane {
  ShellPane(this.id, this.column, {this.side = false});
  final String id, column;
  bool side;
  final tabs = <String>[];
  String? front;
}

class ClosedTab {
  ClosedTab(this.tab, this.pane, this.index);
  final PaneTab tab;
  final String pane;
  final int index;
}

class AnchorPanes {
  final panes = <ShellPane>[];
  final closed = <ClosedTab>[];
  final columnSizes = <String, double>{};
  final paneSizes = <String, double>{};
  String? focused, last, maximized;
  Map<String, List<ShellPane>> get columns {
    final result = <String, List<ShellPane>>{};
    for (final pane in panes) {
      (result[pane.column] ??= []).add(pane);
    }
    return result;
  }
}

class PaneDrop {
  const PaneDrop.into(String pane, {this.index})
    : into = pane,
      side = null,
      of = null;
  const PaneDrop.split(this.side, {this.of}) : into = null, index = null;
  final String? into, side, of;
  final int? index;
}

/// Web tabsStore.ts:412-632, paneLayout.ts:80-151.
/// A session owns this model. Persist snapshots after mutations; never share it
/// across account/server sessions. UI must treat the exposed state as read-only.
class WorkspacePanes {
  WorkspacePanes(this.registry, {this.newId});
  final ModuleRegistry registry;
  final String Function()? newId;
  int _serial = 0;
  String _id() =>
      newId?.call() ?? 'p${DateTime.now().microsecondsSinceEpoch}_${_serial++}';
  final anchors = <String, AnchorPanes>{};
  final tabs = <String, PaneTab>{};
  final _beside = <String, String>{};
  final used = <String>[];
  AnchorPanes entry(String anchor) =>
      anchors.putIfAbsent(anchor, AnchorPanes.new);
  ShellPane? paneOf(String id) {
    final tab = tabs[id];
    if (tab == null) return null;
    for (final pane in entry(tab.anchor).panes) {
      if (pane.tabs.contains(id)) return pane;
    }
    return null;
  }

  String? tabOf(String anchor, String key) {
    for (final tab in tabs.values) {
      if (tab.anchor == anchor && tab.key == key) return tab.id;
    }
    return null;
  }

  void _use(String pane) {
    used.remove(pane);
    used.add(pane);
    if (used.length > 64) used.removeAt(0);
  }

  String open(
    String anchor,
    ObjectRef ref, {
    String? paneId,
    bool background = false,
    bool beside = false,
    String? reuseId,
  }) {
    final key = registry.key(ref);
    if (key == null) throw ArgumentError('Unregistered or invalid ref');
    final e = entry(anchor);
    final existing = tabOf(anchor, key);
    if (existing != null) {
      final tab = tabs[existing]!;
      tab.ref = ref;
      tab.openSeq++;
      if (!background) front(existing);
      return existing;
    }
    // List-beside is a replaceable slot, not the side pane's retained tabs.
    if (beside) {
      final previous = _beside[anchor];
      if (previous != null) close(previous, remember: false);
    }
    ShellPane? pane;
    if (paneId != null) {
      pane = e.panes.where((p) => p.id == paneId).firstOrNull;
    }
    // No pane asked for, or the asked one is gone: the side pane, if any.
    pane ??= e.panes.where((p) => p.side).firstOrNull;
    if (pane == null) {
      if (e.columns.length >= workspaceMaxColumns) {
        pane = e.panes.first..side = true;
      } else {
        pane = ShellPane(_id(), _id(), side: true);
        e.panes.insert(0, pane);
      }
    }
    final id = reuseId != null && !tabs.containsKey(reuseId) ? reuseId : _id();
    tabs[id] = PaneTab(id, anchor, key, ref);
    pane.tabs.add(id);
    if (!background || pane.front == null) pane.front = id;
    if (!background) {
      if (e.maximized != pane.id) e.maximized = null;
      _use(pane.id);
    }
    if (beside) _beside[anchor] = id;
    return id;
  }

  void front(String id) {
    final pane = paneOf(id);
    if (pane == null) return;
    pane.front = id;
    final e = entry(tabs[id]!.anchor);
    if (e.maximized != pane.id) e.maximized = null;
    _use(pane.id);
  }

  void focus(String anchor, String? paneId) {
    final e = entry(anchor);
    if (paneId != null && !e.panes.any((p) => p.id == paneId)) return;
    e.focused = paneId;
    if (paneId != null) {
      e.last = paneId;
      _use(paneId);
    }
  }

  void maximize(String anchor, String? paneId) {
    final e = entry(anchor);
    if (paneId != null && !e.panes.any((p) => p.id == paneId)) return;
    e.maximized = paneId;
    if (paneId != null) focus(anchor, paneId);
  }

  void _tidy(AnchorPanes e) {
    e.panes.removeWhere((p) => p.tabs.isEmpty);
    final ordered = e.columns.values.expand((p) => p).toList();
    e.panes
      ..clear()
      ..addAll(ordered);
    final ids = e.panes.map((p) => p.id).toSet();
    if (!ids.contains(e.focused)) e.focused = null;
    if (!ids.contains(e.last)) e.last = null;
    if (!ids.contains(e.maximized)) e.maximized = null;
    e.paneSizes.removeWhere((k, v) => !ids.contains(k));
    e.columnSizes.removeWhere((k, v) => !e.columns.containsKey(k));
  }

  void close(String id, {bool remember = true}) {
    final pane = paneOf(id);
    final tab = tabs[id];
    if (pane == null || tab == null) return;
    final e = entry(tab.anchor);
    final index = pane.tabs.indexOf(id);
    if (remember && tab.ref.kind != 'newTab') {
      e.closed.add(ClosedTab(tab, pane.id, index));
      if (e.closed.length > workspaceMaxClosed) e.closed.removeAt(0);
    }
    pane.tabs.remove(id);
    if (pane.front == id) {
      pane.front = pane.tabs.isEmpty
          ? null
          : pane.tabs[index.clamp(0, pane.tabs.length - 1)];
    }
    tabs.remove(id);
    _beside.removeWhere((k, v) => v == id);
    _tidy(e);
  }

  String? reopen(String anchor) {
    final e = entry(anchor);
    if (e.closed.isEmpty) return null;
    final closed = e.closed.removeLast();
    final key = registry.key(closed.tab.ref);
    if (key == null) return null;
    final existing = tabOf(anchor, key);
    if (existing != null) {
      front(existing);
      return existing;
    }
    // Web tabsStore.ts:547-548: back into its pane if that pane still
    // exists, else into the side pane.
    final id = open(
      anchor,
      closed.tab.ref,
      paneId: e.panes.any((p) => p.id == closed.pane) ? closed.pane : null,
      reuseId: closed.tab.id,
    );
    final pane = paneOf(id)!;
    pane.tabs.remove(id);
    pane.tabs.insert(closed.index.clamp(0, pane.tabs.length), id);
    return id;
  }

  String? refusal(String anchor, PaneDrop drop, {String? tabId}) {
    final e = entry(anchor);
    final source = tabId == null ? null : paneOf(tabId);
    if (tabId != null && source == null) return 'alone';
    if (drop.into != null) {
      if (!e.panes.any((p) => p.id == drop.into)) return 'alone';
      return e.maximized != null && e.maximized != drop.into
          ? 'maximized'
          : null;
    }
    if (e.maximized != null) return 'maximized';
    if (![
      'left',
      'right',
      'top',
      'bottom',
      'conversation',
    ].contains(drop.side)) {
      return 'alone';
    }
    if (drop.side != 'conversation') {
      if (!e.panes.any((p) => p.id == drop.of)) return 'alone';
      if (source?.id == drop.of && source!.tabs.length == 1) return 'alone';
    }
    if (drop.side == 'top' || drop.side == 'bottom') return null;
    final goes =
        source != null &&
        source.tabs.length == 1 &&
        (e.columns[source.column]?.length ?? 0) == 1;
    return e.columns.length + 1 - (goes ? 1 : 0) > workspaceMaxColumns
        ? 'columns'
        : null;
  }

  bool changesNothing(String id, PaneDrop drop) {
    final p = paneOf(id);
    if (p == null) return false;
    if (drop.into != null) {
      return drop.into == p.id && drop.index == p.tabs.indexOf(id);
    }
    if (p.tabs.length != 1) return false;
    if (drop.side != 'conversation') return drop.of == p.id;
    final first = entry(tabs[id]!.anchor).columns.values.first;
    return first.length == 1 && first.first == p;
  }

  /// Land a dragged object without opening it in an intermediate pane.
  String? dropObject(String anchor, ObjectRef ref, PaneDrop drop) {
    final key = registry.key(ref);
    if (key == null) return null;
    final existing = tabOf(anchor, key);
    final own = existing == null ? null : paneOf(existing);
    final stays =
        existing != null &&
        own != null &&
        changesNothing(existing, drop) &&
        refusal(anchor, PaneDrop.into(own.id), tabId: existing) == null;
    if (!stays && refusal(anchor, drop, tabId: existing) != null) return null;
    if (existing != null) {
      final tab = tabs[existing]!;
      tab.ref = ref;
      tab.openSeq++;
      if (stays) {
        front(existing);
        focus(anchor, own.id);
        return own.id;
      }
      return move(existing, drop);
    }
    final id = _id();
    tabs[id] = PaneTab(id, anchor, key, ref);
    return _land(entry(anchor), id, drop);
  }

  String? move(String id, PaneDrop drop) {
    final tab = tabs[id];
    if (tab != null &&
        changesNothing(id, drop) &&
        refusal(tab.anchor, PaneDrop.into(paneOf(id)!.id), tabId: id) == null) {
      front(id);
      focus(tab.anchor, paneOf(id)!.id);
      return paneOf(id)!.id;
    }
    if (tab == null || refusal(tab.anchor, drop, tabId: id) != null) {
      return null;
    }
    final e = entry(tab.anchor), source = paneOf(id)!;
    final at = source.tabs.indexOf(id);
    source.tabs.remove(id);
    if (source.front == id) {
      source.front = source.tabs.isEmpty
          ? null
          : source.tabs[at.clamp(0, source.tabs.length - 1)];
    }
    return _land(e, id, drop);
  }

  String _land(AnchorPanes e, String id, PaneDrop drop) {
    ShellPane target;
    if (drop.into != null) {
      target = e.panes.firstWhere((p) => p.id == drop.into);
      target.tabs.insert(
        (drop.index ?? target.tabs.length).clamp(0, target.tabs.length),
        id,
      );
    } else {
      final of = drop.side == 'conversation'
          ? null
          : e.panes.firstWhere((p) => p.id == drop.of);
      final vertical = drop.side == 'top' || drop.side == 'bottom';
      target = ShellPane(_id(), vertical ? of!.column : _id());
      int index = 0;
      if (of != null) {
        final column = e.columns[of.column]!;
        index = vertical
            ? e.panes.indexOf(of)
            : e.panes.indexOf(drop.side == 'left' ? column.first : column.last);
        if (drop.side == 'bottom' || drop.side == 'right') index++;
      }
      e.panes.insert(index, target);
      target.tabs.add(id);
    }
    target.front = id;
    e.focused = e.last = target.id;
    _use(target.id);
    _tidy(e);
    return target.id;
  }

  void resize(
    String anchor, {
    Map<String, double> columns = const {},
    Map<String, double> panes = const {},
  }) {
    final e = entry(anchor);
    for (final size in columns.entries) {
      if (size.value.isFinite &&
          size.value > 0 &&
          e.columns.containsKey(size.key)) {
        e.columnSizes[size.key] = size.value.roundToDouble();
      }
    }
    for (final size in panes.entries) {
      if (size.value.isFinite &&
          size.value > 0 &&
          e.panes.any((p) => p.id == size.key)) {
        e.paneSizes[size.key] = size.value.roundToDouble();
      }
    }
  }
}

/// Web workspace/shell/anchorKey.ts:18-36. A deep link within a conversation
/// keeps that conversation's pane set; list pages each have their own anchor.
final _serverPath = RegExp(r'^/s/[^/]+(?:/(.*))?$');

String? workspaceAnchorOf(String pathname) {
  final match = _serverPath.firstMatch(pathname);
  if (match == null) return null;
  final parts = (match.group(1) ?? '')
      .split('/')
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'home';
  final kind = parts.first == 'machine' ? 'computer' : parts.first;
  try {
    final id = parts.length > 1 ? Uri.decodeComponent(parts[1]) : null;
    if (['channel', 'dm', 'app', 'agent', 'human', 'computer'].contains(kind)) {
      return id == null || id.isEmpty ? kind : '$kind:$id';
    }
    return parts.first;
  } on FormatException {
    return null;
  } on ArgumentError {
    return null;
  }
}

/// The presentation contract passed by the future shell to module hosts.
/// Web tabModule.ts:67-110; UI escape/toolbar/menu renderers stay in their
/// module adapters and receive stable callbacks keyed by tabId.
class WorkspaceTabState {
  const WorkspaceTabState({
    required this.tab,
    required this.layout,
    required this.beside,
    required this.front,
    required this.visible,
    required this.paneFocused,
    required this.maximized,
  });
  final PaneTab tab;
  final TabLayout layout;
  final bool beside, front, visible, paneFocused, maximized;
}
