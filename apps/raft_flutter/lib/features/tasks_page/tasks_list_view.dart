import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:raft_ui/raft_ui.dart';

import '../../data/workspace_controller.dart';
import '../task_content_slot.dart' show TaskSlotRow;
import 'tasks_page_model.dart';
import 'tasks_page_rows.dart';
import 'tasks_page_store.dart';
import 'tasks_selection.dart';

const loadAheadMargin = 240.0;

List<List<LaneSpec>> tasksListGroups(
  TasksPageTab tab,
  PageFilters filters,
  ServerTaskSort sort,
  String doneSince,
) => tab == TasksPageTab.all
    ? [
        [allListLane(filters, sort)],
      ]
    : [
        for (final section in MineSection.values)
          mineSectionLanes(section, filters, sort, doneSince),
      ];

class LoadMoreSentinel extends StatefulWidget {
  const LoadMoreSentinel({
    super.key,
    required this.onLoadMore,
    required this.loading,
    required this.failed,
  });
  final VoidCallback onLoadMore;
  final bool loading, failed;

  @override
  State<LoadMoreSentinel> createState() => _LoadMoreSentinelState();
}

class _LoadMoreSentinelState extends State<LoadMoreSentinel> {
  ScrollPosition? _position;
  bool _checking = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = Scrollable.maybeOf(context)?.position;
    if (next == _position) return;
    _position?.removeListener(_checkAfterLayout);
    _position = next?..addListener(_checkAfterLayout);
  }

  @override
  void dispose() {
    _position?.removeListener(_checkAfterLayout);
    super.dispose();
  }

  bool get _near {
    final box = context.findRenderObject();
    final scrollable = Scrollable.maybeOf(context);
    final viewport = scrollable?.context.findRenderObject();
    if (box is! RenderBox || !box.attached) return false;
    if (viewport is! RenderBox) return true;
    final top = box.localToGlobal(Offset.zero, ancestor: viewport).dy;
    return top <= viewport.size.height + loadAheadMargin;
  }

  void _check() {
    if (!mounted || widget.loading || widget.failed) return;
    if (_near) widget.onLoadMore();
  }

  void _checkAfterLayout() {
    if (_checking) return;
    _checking = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _checking = false;
      _check();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.failed) {
      return RaftButton(
        key: const ValueKey('tasks-page-more-retry'),
        uiVariant: RaftButtonVariant.outline,
        uiSize: RaftButtonSize.md,
        label: raftText(context, 'Try again'),
        expand: true,
        onPressed: widget.onLoadMore,
      );
    }
    if (!widget.loading) _checkAfterLayout();
    // ds-allow: the end marker has no room of its own
    return const SizedBox(
      key: ValueKey('tasks-page-more'),
      height: 0,
      width: double.infinity,
    );
  }
}

class TasksRowsSkeleton extends StatelessWidget {
  const TasksRowsSkeleton({super.key, required this.rows});
  final int rows;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final radius = t.size('radius.container', fallback: 10);
    final minHeight = t.desktop ? RaftDesktopMetrics.rowHeight : 44.0;
    return ExcludeSemantics(
      child: DecoratedBox(
        key: const ValueKey('tasks-page-rows-loading'),
        decoration: BoxDecoration(
          color: t.ui.layerCard,
          border: Border.all(color: t.ui.lineHairline),
          borderRadius: BorderRadius.circular(radius),
        ),
        child: ClipRRect(
          // ds-allow: the page list's `rounded-container` less its 1px border
          borderRadius: BorderRadius.circular(radius - 1),
          child: Column(
            children: [
              for (var i = 0; i < rows; i++)
                DecoratedBox(
                  key: ValueKey('tasks-page-row-loading-$i'),
                  decoration: BoxDecoration(
                    border: Border(
                      top: i > 0
                          ? BorderSide(color: t.ui.lineHairline)
                          : BorderSide.none,
                    ),
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: minHeight),
                    child: Padding(
                      // ds-allow: the loaded row's own padding (`pl-2`, its check gutter, `pr-3`, `py-1.5`)
                      padding: EdgeInsetsDirectional.fromSTEB(
                        (t.desktop ? 8.0 : 12.0) + 20 + 8,
                        6,
                        12,
                        6,
                      ),
                      child: LayoutBuilder(
                        builder: (context, box) => Row(
                          children: [
                            RaftSkeleton(
                              variant: RaftSkeletonVariant.line,
                              width: box.maxWidth * 2 / 3 * .6,
                            ),
                            const Spacer(),
                            const RaftSkeleton(
                              variant: RaftSkeletonVariant.line,
                              width: 80,
                            ),
                            // ds-allow: Web row skeleton `gap-2`
                            const SizedBox(width: 8),
                            const RaftSkeleton(
                              variant: RaftSkeletonVariant.block,
                              width: 20,
                              height: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class TasksSectionHeading extends StatelessWidget {
  const TasksSectionHeading({
    super.key,
    required this.section,
    required this.total,
  });
  final MineSection section;
  final int? total;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final title = raftText(
      context,
      section == MineSection.assigned ? 'Assigned' : 'Started by you',
    );
    return Padding(
      // ds-allow: Web section heading `mb-3`
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        header: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          // ds-allow: Web section heading `gap-2`
          spacing: 8,
          children: [
            Flexible(
              child: Text(
                title,
                style: t.scale(
                  RaftTypeScale.subhead,
                  weight: FontWeight.w700,
                  color: t.ui.foreground,
                ),
              ),
            ),
            if (total != null)
              Text(
                '$total',
                key: ValueKey('tasks-page-section-count-${section.name}'),
                style: t
                    .scale(
                      RaftTypeScale.monoMeta,
                      mono: true,
                      color: t.ui.foregroundHint,
                    )
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
          ],
        ),
      ),
    );
  }
}

class TasksListSkeleton extends StatelessWidget {
  const TasksListSkeleton({super.key, required this.tab});
  final TasksPageTab tab;

  @override
  Widget build(BuildContext context) {
    if (tab == TasksPageTab.all) return const TasksRowsSkeleton(rows: 6);
    return Column(
      key: const ValueKey('tasks-page-mine-loading'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      // ds-allow: Web `gap-9` between the loading sections
      spacing: 36,
      children: [
        for (final section in MineSection.values)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TasksSectionHeading(section: section, total: null),
              const TasksRowsSkeleton(rows: 3),
            ],
          ),
      ],
    );
  }
}

class TasksListView extends StatelessWidget {
  const TasksListView({
    super.key,
    required this.controller,
    required this.store,
    required this.tab,
    required this.filters,
    required this.sort,
    required this.sections,
    required this.doneSince,
    required this.total,
    required this.countCurrent,
    required this.selection,
    required this.order,
    required this.currentTaskId,
    required this.onOpenTask,
  });

  final WorkspaceController controller;
  final TasksPageStore store;
  final TasksPageTab tab;
  final PageFilters filters;
  final ServerTaskSort sort;

  final Map<MineSection, int>? sections;

  final String doneSince;

  final int? total;

  final bool countCurrent;
  final TaskSelection selection;

  final List<String> Function() order;
  final String? currentTaskId;
  final void Function(Map<String, dynamic> task) onOpenTask;

  Widget _rows(List<LaneSpec> lanes, int? count, {required bool assignee}) =>
      TasksLaneRows(
        key: ValueKey(lanes.map((l) => l.key).join(',')),
        controller: controller,
        store: store,
        lanes: lanes,
        total: count,
        countCurrent: countCurrent,
        showAssignee: assignee,
        selection: selection,
        order: order,
        currentTaskId: currentTaskId,
        onOpenTask: onOpenTask,
      );

  @override
  Widget build(BuildContext context) {
    final groups = tasksListGroups(tab, filters, sort, doneSince);
    if (tab == TasksPageTab.all) {
      return Semantics(
        container: true,
        label: raftText(context, 'Every task'),
        child: KeyedSubtree(
          key: const ValueKey('tasks-page-all-list'),
          child: _rows(groups.first, total, assignee: true),
        ),
      );
    }
    return Column(
      key: const ValueKey('tasks-page-mine'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      // ds-allow: Web `flex flex-col gap-9` between the 我的 sections
      spacing: 36,
      children: [
        for (final (i, section) in MineSection.values.indexed)
          KeyedSubtree(
            key: ValueKey('tasks-page-section-${section.name}'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TasksSectionHeading(
                  section: section,
                  total: sections?[section],
                ),
                _rows(
                  groups[i],
                  sections?[section],
                  assignee: section != MineSection.assigned,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class TasksLaneRows extends StatefulWidget {
  const TasksLaneRows({
    super.key,
    required this.controller,
    required this.store,
    required this.lanes,
    required this.total,
    required this.countCurrent,
    required this.showAssignee,
    required this.selection,
    required this.order,
    required this.currentTaskId,
    required this.onOpenTask,
  });
  final WorkspaceController controller;
  final TasksPageStore store;
  final List<LaneSpec> lanes;
  final int? total;
  final bool countCurrent, showAssignee;
  final TaskSelection selection;
  final List<String> Function() order;
  final String? currentTaskId;
  final void Function(Map<String, dynamic> task) onOpenTask;

  @override
  State<TasksLaneRows> createState() => _TasksLaneRowsState();
}

class _TasksLaneRowsState extends State<TasksLaneRows> {
  bool _settling = false;

  void _settleSoon() {
    if (_settling) return;
    _settling = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _settling = false;
      if (!mounted) return;
      widget.store.settleLanes(
        widget.lanes,
        count: widget.countCurrent ? widget.total : null,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    _settleSoon();
    final store = widget.store;
    final view = store.laneView(widget.lanes);
    final total = widget.total;
    if (view.tasks.isNotEmpty) {
      final selection = widget.selection;
      final rows = [
        for (final task in view.tasks)
          tasksPageChipRow(widget.controller, task),
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        // ds-allow: Web `gap-2` between a list and its more / loading rows
        spacing: 8,
        children: [
          RaftTaskPageList(
            tasks: rows,
            wrapTitle: true,
            rowWrap: (id, row) => KeyedSubtree(
              key: ValueKey('slot-row-$id'),
              child: TaskSlotRow(taskId: id, child: row),
            ),
            showChannel: true,
            showAssignee: widget.showAssignee,
            showUnassigned: true,
            unassignedLabel: raftTextZh(context, 'Unassigned', '未分配'),
            currentTaskId: widget.currentTaskId,
            onOpen: (row) {
              final task = store.knownById[row.id];
              if (task != null) widget.onOpenTask(task);
            },
            selection: RaftTaskRowSelection(
              selecting: selection.selecting,
              isSelected: selection.isSelected,
              onSelect: (row, {required range}) =>
                  selection.select(row.id, range: range, order: widget.order()),
            ),
          ),
          if (view.hasMore)
            LoadMoreSentinel(
              onLoadMore: () => store.loadMore(widget.lanes),
              loading: view.loading,
              failed: view.failed,
            ),
          if (view.loading) const TasksRowsSkeleton(rows: 2),
        ],
      );
    }
    if ((total == null || total > 0) && !view.loaded) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        // ds-allow: Web `gap-2` between the loading board's cards
        spacing: 8,
        children: [
          if (!view.failed) TasksRowsSkeleton(rows: math.min(total ?? 3, 3)),
          LoadMoreSentinel(
            onLoadMore: () => store.loadMore(widget.lanes),
            loading: view.loading,
            failed: view.failed,
          ),
        ],
      );
    }
    return RaftTaskLaneEmpty(
      key: const ValueKey('tasks-page-list-empty'),
      label: raftText(context, 'No tasks'),
    );
  }
}
