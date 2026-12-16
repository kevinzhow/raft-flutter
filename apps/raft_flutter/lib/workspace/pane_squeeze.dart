import 'workspace_panes.dart';

/// Web squeeze.ts:209-228: never-used lower panes fold first; the newest
/// pane stays open even when the available height is below 200.
List<String> foldedPanes(
  List<String> panes,
  double height,
  List<String> used,
  double bar,
) {
  if (height <= 0 || panes.length < 2) return [];
  final ages = List.generate(panes.length, (i) => i)
    ..sort((a, b) {
      final age = used.indexOf(panes[a]).compareTo(used.indexOf(panes[b]));
      return age != 0 ? age : b.compareTo(a);
    });
  final folded = <String>[];
  for (final i in ages.take(ages.length - 1)) {
    if ((panes.length - folded.length) * workspacePaneMinHeight +
            folded.length * bar +
            panes.length -
            1 <=
        height) {
      break;
    }
    folded.add(panes[i]);
  }
  return folded;
}

class DisplayPanes {
  DisplayPanes(this.layout, this.hostOf, this.merged, this.folded, this.shown);
  final TabLayout layout;
  final Map<String, String> hostOf;
  final Map<String, List<String>> merged;
  final Set<String> folded;
  final Map<String, String?> shown;
}

/// Width is the shell's available room AFTER other row regions. The full row
/// planner can supply columnHosts later. Web components/layout/rowPlan.ts:192-225
/// groups rightmost columns at 160px; tabModule.ts:61 uses 280 for narrow.
DisplayPanes displayPanes(
  AnchorPanes entry, {
  required double width,
  required double height,
  List<String> used = const [],
  double bar = 36,
  bool phone = false,
  List<int>? columnHosts,
}) {
  final columns = entry.columns.values.toList();
  final hostOf = <String, String>{}, merged = <String, List<String>>{};
  final folded = <String>{}, shown = <String, String?>{};
  if (phone) {
    final current =
        entry.panes
            .where((p) => p.id == (entry.maximized ?? entry.last))
            .firstOrNull ??
        entry.panes.firstOrNull;
    if (current != null) shown[current.id] = current.front;
    return DisplayPanes(TabLayout.phone, hostOf, merged, folded, shown);
  }
  // A non-finite width (unbounded constraints) shows every column.
  final room = width.isFinite ? width : double.maxFinite;
  final visibleCount = ((room + 0.5) / 160).floor().clamp(
    1,
    columns.isEmpty ? 1 : columns.length,
  );
  var hostColumns = 0;
  for (var i = 0; i < columns.length; i++) {
    final hostIndex =
        columnHosts?[i] ?? (i < visibleCount ? i : visibleCount - 1);
    if (hostIndex == i) hostColumns++;
    final host = columns[hostIndex].first;
    if (hostIndex != i) {
      for (final pane in columns[i]) {
        hostOf[pane.id] = host.id;
        (merged[host.id] ??= []).addAll(pane.tabs);
      }
    } else {
      folded.addAll(
        foldedPanes(columns[i].map((p) => p.id).toList(), height, used, bar),
      );
      for (final pane in columns[i]) {
        shown[pane.id] = pane.front;
      }
    }
  }
  for (final host in merged.keys) {
    final group =
        entry.panes.where((p) => p.id == host || hostOf[p.id] == host).toList()
          ..sort((a, b) => used.indexOf(b.id).compareTo(used.indexOf(a.id)));
    shown[host] = group.first.front;
  }
  // Web paneLayout.ts:63-66: a stale maximized id is no maximized pane.
  final maximized = entry.panes
      .where((p) => p.id == entry.maximized)
      .firstOrNull;
  if (maximized != null) {
    hostOf.clear();
    merged.clear();
    folded.clear();
    shown.clear();
    shown[maximized.id] = maximized.front;
  }
  // The narrow test divides by the columns actually laid out: one when a pane
  // is maximized (it takes the whole width, Web tabModule.ts:58-59,97), else
  // the host columns left after merging.
  final laidOut = maximized != null ? 1 : (hostColumns < 1 ? 1 : hostColumns);
  return DisplayPanes(
    room / laidOut < 280 ? TabLayout.narrow : TabLayout.wide,
    hostOf,
    merged,
    folded,
    shown,
  );
}
