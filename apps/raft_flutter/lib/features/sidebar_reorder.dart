import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import 'sidebar_drop.dart';
export 'sidebar_drop.dart' show reopenOpenedDm, sidebarShownEntries;
import 'sidebar_projection.dart';

bool sidebarGroupReorderable(
  SidebarGroup group,
  Map<String, dynamic> preferences,
) {
  final mode = group.custom
      ? [
          for (final s in (preferences['customSections'] as List? ?? []))
            if (s is Map && '${s['id']}' == group.id) s['sortMode'],
        ].firstOrNull
      : switch (group.id) {
          'system:pinned' => preferences['pinnedSortMode'],
          'system:joint' => preferences['jointChannelSortMode'],
          'system:channels' => preferences['channelSortMode'],
          'system:dms' => preferences['dmSortMode'],
          _ => 'az',
        };
  return mode != 'az' && mode != 'recent';
}

Map<String, dynamic>? sidebarReorderUpdates({
  required SidebarGroup group,
  required List<SidebarEntry> shown,
  required Map<String, dynamic> preferences,
  required int from,
  required int to,
}) {
  if (from == to ||
      from < 0 ||
      to < 0 ||
      from >= shown.length ||
      to >= shown.length ||
      !sidebarGroupReorderable(group, preferences)) {
    return null;
  }
  final moved = [...shown];
  moved.insert(to, moved.removeAt(from));
  final shownKeys = {for (final e in shown) e.key};
  var next = 0;
  final entries = [
    for (final e in group.entries)
      shownKeys.contains(e.key) ? moved[next++] : e,
  ];
  if (group.id == 'system:pinned') {
    return {'pinned': _ordered(_rows(preferences['pinned']), entries)};
  }
  if (group.custom) {
    final all = _rows(preferences['sectionPlacements']);
    final own = [
      for (final p in all)
        if ('${p['sectionId']}' == group.id) p,
    ]..sort((a, b) => _position(a).compareTo(_position(b)));
    return {
      'sectionPlacements': [
        for (final p in all)
          if ('${p['sectionId']}' != group.id) p,
        for (final (i, p) in _ordered(own, entries).indexed)
          {...p, 'position': i},
      ],
    };
  }
  final key = group.id == 'system:dms' ? 'dmOrder' : 'channelOrder';
  return {
    key: replaceSidebarSubsetOrder(
      [...(preferences[key] as List? ?? const []).whereType<String>()],
      [for (final e in group.entries) ?e.channel?.id],
      [for (final e in entries) ?e.channel?.id],
    ),
  };
}

List<String> replaceSidebarSubsetOrder(
  List<String> order,
  List<String> previous,
  List<String> next,
) {
  final subset = previous.toSet();
  var index = 0;
  final result = [
    for (final id in order)
      subset.contains(id) && index < next.length ? next[index++] : id,
  ];
  return [...result, ...next.skip(index)];
}

List<Map<String, dynamic>> _rows(Object? value) => [
  for (final r in (value as List? ?? const []))
    if (r is Map) Map<String, dynamic>.from(r),
];

num _position(Map<String, dynamic> p) => (p['position'] as num?) ?? 0;

List<Map<String, dynamic>> _ordered(
  List<Map<String, dynamic>> refs,
  List<SidebarEntry> entries,
) {
  final rest = [...refs];
  return [
    for (final e in entries)
      if (rest.indexWhere((r) => _resolves(r, e)) case final i when i >= 0)
        rest.removeAt(i),
    ...rest,
  ];
}

bool _resolves(Map<String, dynamic> ref, SidebarEntry entry) {
  final id = '${ref['id']}', c = entry.channel;
  bool peer(bool agent) =>
      c != null &&
      c.type == 'dm' &&
      (c.string('peerType') == 'agent') == agent &&
      c.string('peerId') == id;
  return switch (ref['kind']) {
    'channel' => entry.agent == null && c?.id == id,
    'human' => peer(false),
    'agent' => entry.agent == null ? peer(true) : '${entry.agent!['id']}' == id,
    _ => false,
  };
}

const sidebarSystemSectionIds = [
  'system:pinned',
  'system:joint',
  'system:channels',
  'system:dms',
];

List<String> sidebarSectionOrder(Map<String, dynamic> preferences) {
  final allowed = {
    ...sidebarSystemSectionIds,
    for (final s in _rows(preferences['customSections'])) '${s['id']}',
  };
  final seen = <String>{};
  return [
    for (final id in [
      ...(preferences['sectionOrder'] as List? ?? const []).whereType<String>(),
      ...allowed,
    ])
      if (allowed.contains(id) && seen.add(id)) id,
  ];
}

Map<String, dynamic>? sidebarSectionReorderUpdates({
  required Map<String, dynamic> preferences,
  required String fromId,
  required String toId,
}) {
  final order = sidebarSectionOrder(preferences);
  final from = order.indexOf(fromId), to = order.indexOf(toId);
  if (from < 0 || to < 0 || from == to) return null;
  final next = [...order]..removeAt(from);
  next.insert(to, fromId);
  return {'sectionOrder': next};
}

RaftGlyph sidebarSectionGlyph(SidebarGroup group) => switch (group.id) {
  'system:pinned' => RaftGlyph.pin,
  'system:joint' => RaftGlyph.globe,
  'system:channels' => RaftGlyph.hash,
  'system:dms' => RaftGlyph.messageSquare,
  _ => RaftGlyph.folderClosed,
};

Widget sidebarSectionDragHeader({
  required SidebarGroup group,
  required WorkspaceController w,
  required String label,
  required Widget header,
  int? count,
  ValueChanged<Offset>? onHeldInPlace,
}) => SidebarSectionDragHeader(
  key: ValueKey('sidebar-section-drag-${group.id}'),
  id: group.id,
  order: sidebarSectionOrder(w.sidebarOrder),
  label: label,
  count: count ?? group.entries.length,
  glyph: sidebarSectionGlyph(group),
  onHeldInPlace: onHeldInPlace,
  onMove: (from, to) {
    final updates = sidebarSectionReorderUpdates(
      preferences: w.sidebarOrder,
      fromId: from,
      toId: to,
    );
    if (updates != null) unawaited(w.updateSidebarOrder(updates));
  },
  child: header,
);

class SidebarSectionDragHeader extends StatefulWidget {
  const SidebarSectionDragHeader({
    super.key,
    required this.id,
    required this.order,
    required this.label,
    required this.onMove,
    required this.child,
    this.count,
    this.glyph = RaftGlyph.folderClosed,
    this.onHeldInPlace,
  });

  final String id, label;
  final List<String> order;
  final int? count;
  final RaftGlyph glyph;

  final void Function(String from, String to) onMove;
  final ValueChanged<Offset>? onHeldInPlace;
  final Widget child;

  @override
  State<SidebarSectionDragHeader> createState() => _SectionDragHeaderState();
}

class _SectionDragHeaderState extends State<SidebarSectionDragHeader> {
  bool dragging = false;

  void setDragging(bool value) {
    if (mounted && dragging != value) setState(() => dragging = value);
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context), id = widget.id;
    return LayoutBuilder(
      builder: (context, constraints) => DragTarget<String>(
        onWillAcceptWithDetails: (d) =>
            d.data != id && widget.order.contains(d.data),
        onAcceptWithDetails: (d) => widget.onMove(d.data, id),
        builder: (context, candidates, _) {
          final incoming = candidates.whereType<String>().firstOrNull;
          final below =
              incoming != null &&
              widget.order.indexOf(incoming) < widget.order.indexOf(id);
          final edge = BorderSide(color: t.accent, width: t.border);
          return _SectionDraggable(
            data: id,
            onHeldInPlace: widget.onHeldInPlace == null
                ? null
                : (at) => widget.onHeldInPlace?.call(at),
            onDragStarted: () => setDragging(true),
            onDragEnd: (_) => setDragging(false),
            feedback: _SectionDragCard(
              width: constraints.maxWidth,
              label: widget.label,
              count: widget.count,
              glyph: widget.glyph,
            ),
            child: DecoratedBox(
              key: ValueKey('sidebar-section-drop-$id'),
              decoration: BoxDecoration(
                color: incoming == null ? null : t.accentSoft,
                border: incoming == null
                    ? null
                    : below
                    ? Border(bottom: edge)
                    : Border(top: edge),
              ),
              child: Opacity(opacity: dragging ? .4 : 1, child: widget.child),
            ),
          );
        },
      ),
    );
  }
}

class _SectionDragCard extends StatelessWidget {
  const _SectionDragCard({
    required this.width,
    required this.label,
    required this.count,
    required this.glyph,
  });

  final double width;
  final String label;
  final int? count;
  final RaftGlyph glyph;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final recipe = RaftSidebarSectionRecipe(t, RaftDensityScope.of(context));
    return SizedBox(
      width: width,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: t.popover,
          borderRadius: BorderRadius.circular(t.radius),
          border: Border.all(color: t.line),
          boxShadow: t.shadows,
        ),
        child: Padding(
          padding: recipe.inset,
          child: DefaultTextStyle(
            style: recipe.title.copyWith(color: recipe.foreground),
            child: Row(
              children: [
                RaftIcon(
                  glyph,
                  size: RaftSidebarSectionMetrics.actionGlyph,
                  color: recipe.foreground,
                ),
                const SizedBox(width: RaftSidebarSectionMetrics.inlineGap),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (count != null) ...[
                  const SizedBox(width: RaftSidebarSectionMetrics.inlineGap),
                  Text('$count', style: recipe.count),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionDraggable extends LongPressDraggable<String> {
  const _SectionDraggable({
    required super.data,
    required super.feedback,
    required super.child,
    super.onDragStarted,
    super.onDragEnd,
    this.onHeldInPlace,
    this.sessionOf,
  });

  final ValueChanged<Offset>? onHeldInPlace;
  final SidebarDragSession? Function()? sessionOf;

  @override
  DelayedMultiDragGestureRecognizer createRecognizer(
    GestureMultiDragStartCallback onStart,
  ) =>
      _HoldRecognizer(
          debugOwner: this,
          onHeldInPlace: onHeldInPlace,
          sessionOf: sessionOf,
        )
        ..onStart = (position) {
          final drag = onStart(position);
          if (drag != null) unawaited(HapticFeedback.selectionClick());
          return drag;
        };
}

int? sidebarEntryIndex(List<SidebarEntry> entries, Key key) {
  if (key is! ValueKey<String>) return null;
  final index = entries.indexWhere(
    (entry) => 'sidebar-drag-${entry.key}' == key.value,
  );
  return index < 0 ? null : index;
}

Widget sidebarListRow(
  List<SidebarEntry> entries,
  int index,
  RaftNavItem Function(SidebarEntry entry, bool reorderable) row, {
  required SidebarGroup group,
  required WorkspaceController w,
}) {
  final entry = entries[index], item = row(entry, !entries[index].isLounge);
  final dropZone = SidebarDropZone(
    group: group,
    shown: entries,
    entryKey: entry.key,
    child: index == entries.length - 1
        ? Builder(
            builder: (context) => Padding(
              padding: RaftSidebarSectionRecipe.listEndInset(context),
              child: item,
            ),
          )
        : item,
  );
  if (entry.isLounge) return dropZone;
  return SidebarDragRow(
    key: ValueKey('sidebar-drag-${entry.key}'),
    session: SidebarDragSession(
      w: w,
      group: group,
      entry: entry,
      shown: entries,
    ),
    onHeldInPlace: item.onContextMenu,
    feedback: item,
    child: dropZone,
  );
}

class SidebarDragRow extends StatefulWidget {
  const SidebarDragRow({
    super.key,
    required this.session,
    required this.onHeldInPlace,
    required this.feedback,
    required this.child,
  });
  final SidebarDragSession session;
  final ValueChanged<Offset>? onHeldInPlace;
  final Widget feedback, child;

  @override
  State<SidebarDragRow> createState() => _SidebarDragRowState();
}

class _SidebarDragRowState extends State<SidebarDragRow> {
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => _SectionDraggable(
      data: widget.session.entry.key,
      sessionOf: () => widget.session,
      onHeldInPlace: widget.onHeldInPlace == null
          ? null
          : (at) => widget.onHeldInPlace?.call(at),
      feedback: SizedBox(
        width: constraints.maxWidth,
        child: raftSidebarReorderProxy(
          widget.feedback,
          0,
          const AlwaysStoppedAnimation(1),
        ),
      ),
      child: widget.child,
    ),
  );
}

Widget sidebarRowsSliver(
  List<SidebarEntry> shown, {
  required RaftNavItem Function(SidebarEntry entry, bool reorderable) row,
  required SidebarGroup group,
  required WorkspaceController w,
}) => SliverList.builder(
  itemCount: shown.length,
  itemBuilder: (context, index) =>
      sidebarListRow(shown, index, row, group: group, w: w),
  findChildIndexCallback: (key) => sidebarEntryIndex(shown, key),
);

Widget sidebarCustomGroupSliver({
  required SidebarGroup group,
  required WorkspaceController w,
  required Widget header,
  required bool expanded,
  required String emptyLabel,
  required RaftNavItem Function(SidebarEntry entry, bool reorderable) row,
}) => ListenableBuilder(
  key: ValueKey('sidebar-group-${group.id}'),
  listenable: SidebarDrag.changes,
  builder: (context, _) {
    final shown = SidebarDrag.project(group, group.entries);
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(child: header),
        if (expanded) sidebarRowsSliver(shown, row: row, group: group, w: w),
        if (expanded && shown.isEmpty)
          SliverToBoxAdapter(
            child: SidebarDropZone(
              group: group,
              shown: shown,
              child: RaftSidebarSectionEmptyHint(emptyLabel),
            ),
          ),
      ],
    );
  },
);

Widget sidebarDragSectionHeader({
  required SidebarGroup? group,
  required WorkspaceController w,
  required String label,
  required Widget header,
  required Future<void> Function(Offset at, SidebarGroup group) onOpenMenu,
}) {
  if (group == null) return header;
  return sidebarSectionDragHeader(
    group: group,
    w: w,
    label: label,
    header: header,
    onHeldInPlace: (at) => onOpenMenu(at, group),
  );
}

Widget sidebarSystemGroupSliver({
  required SidebarGroup group,
  required List<SidebarEntry> entries,
  required WorkspaceController w,
  required String label,
  required RaftChatSidebarGroupKind kind,
  required bool expanded,
  required bool hideEmpty,
  bool revealEmptyDropTarget = true,
  required bool loading,
  required String emptyLabel,
  required ValueChanged<bool> onExpandedChanged,
  required Widget? attention,
  required List<RaftSidebarSectionAction> actions,
  required ValueChanged<Offset> onOpenMenu,
  required RaftNavItem Function(SidebarEntry entry, bool reorderable) row,
}) {
  return ListenableBuilder(
    key: ValueKey('sidebar-group-${group.id}'),
    listenable: SidebarDrag.changes,
    builder: (context, _) {
      final shown = SidebarDrag.project(group, entries);
      return RaftChatSidebarGroup.sliver(
        headerKey: ValueKey('sidebar-section-${group.id}'),
        disclosureKey: ValueKey('sidebar-disclosure-${group.id}'),
        kind: kind,
        label: label,
        count: shown.length,
        expanded: expanded,
        hideEmpty: hideEmpty,
        revealEmptyDropTarget: revealEmptyDropTarget,
        dragActive: SidebarDrag.active,
        dragSource: SidebarDrag.source.value == group.id,
        loading: loading,
        emptyLabel: emptyLabel,
        onExpandedChanged: onExpandedChanged,
        attention: attention,
        actions: actions,
        onContextMenu: onOpenMenu,
        contextMenuOnLongPress: false,
        wrapHeader: (header) => sidebarSectionDragHeader(
          group: group,
          w: w,
          label: label,
          header: header,
          count: shown.length,
          onHeldInPlace: onOpenMenu,
        ),
        wrapEmpty: (empty) =>
            SidebarDropZone(group: group, shown: shown, child: empty),
        itemBuilder: (context, index) =>
            sidebarListRow(shown, index, row, group: group, w: w),
        findChildIndexCallback: (key) => sidebarEntryIndex(shown, key),
      );
    },
  );
}

class _HoldRecognizer extends DelayedMultiDragGestureRecognizer {
  _HoldRecognizer({super.debugOwner, this.onHeldInPlace, this.sessionOf});
  final ValueChanged<Offset>? onHeldInPlace;
  final SidebarDragSession? Function()? sessionOf;

  @override
  GestureMultiDragStartCallback? get onStart {
    final start = super.onStart;
    if (start == null) return null;
    return (position) {
      final drag = start(position);
      return drag == null
          ? null
          : _HeldDrag(drag, position, onHeldInPlace, sessionOf?.call());
    };
  }
}

class _HeldDrag implements Drag {
  _HeldDrag(this.drag, this.origin, this.onHeldInPlace, this.session)
    : last = origin;
  final Drag drag;
  final Offset origin;
  final ValueChanged<Offset>? onHeldInPlace;
  final SidebarDragSession? session;
  Offset last;
  double travel = 0;
  bool lifted = false;

  @override
  void update(DragUpdateDetails details) {
    last = details.globalPosition;
    travel = math.max(travel, (last - origin).distance);
    if (travel >= kTouchSlop && !lifted && session != null) {
      lifted = true;
      session!.start();
    }
    if (lifted) session!.move(last);
    drag.update(details);
  }

  @override
  void end(DragEndDetails details) {
    if (travel < kTouchSlop) {
      drag.cancel();
      onHeldInPlace?.call(origin);
      return;
    }
    if (lifted) {
      session!.finish();
      drag.cancel();
      return;
    }
    drag.end(details);
  }

  @override
  void cancel() {
    if (lifted) session!.cancel();
    drag.cancel();
  }
}
