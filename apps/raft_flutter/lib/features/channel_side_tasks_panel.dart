// The body of a channel's Tasks card, beside the conversation (task v2, Web
// v1.63 components/task/ChannelTasksPanel.tsx): the All / For me filter with
// the number of active tasks, then the tasks in status lanes (the work that is
// moving first) as one-line rows with their assignee. A row opens the task in
// its own dialog; the card's head owns the title, "+ New task" and Close.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import 'composer_task_mode.dart';

import '../data/message_task_cache.dart';
import '../data/workspace_controller.dart';
import 'create_task_dialog.dart';
import 'channel_side_store.dart' show ChannelTasksFilter;
import 'message_task_list.dart' show messageTaskChipRow;
import 'reading_anchor.dart';
import 'scoped_resource_dialog.dart';
import 'private_route_guard.dart'
    show workspaceAuthority, channelAuthorityReduced;

/// Work that is moving first (In Progress, In Review), then what waits (Todo,
/// Backlog), then what is over. Web STATUS_ORDER.
const channelTasksStatusOrder = [
  'in_progress',
  'in_review',
  'todo',
  'backlog',
  'done',
  'closed',
];

/// The statuses the filter counts (Web ACTIVE_STATUSES).
const channelTasksActiveStatuses = {'todo', 'in_progress', 'in_review'};

/// Backlog, Done and Closed start folded (Web INITIALLY_COLLAPSED).
const channelTasksInitiallyFolded = {'backlog', 'done', 'closed'};

/// Web `isTaskOnViewer`: claimed by the reader as a person (an agent that
/// happens to share the id is not them).
bool channelTaskIsOnViewer(Map<String, dynamic> task, String? viewerId) =>
    viewerId != null &&
    viewerId.isNotEmpty &&
    task['claimedByType'] == 'user' &&
    task['claimedById'] == viewerId;

/// "+ New task" (Web ChannelTasksPanel `openCreate`): not [covering] the
/// conversation and a composer of the channel mounted, "As task" turns on
/// there; otherwise the New task dialog opens. No request is
/// made here: the dialog's own submit creates the task, and the task event
/// puts it in the card.
void openChannelTaskCreate(
  BuildContext context, {
  required WorkspaceController controller,
  required String channelId,
  required bool covering,
}) {
  if (!covering && ComposerTaskModeTargets.request(channelId)) return;
  final authority = workspaceAuthority(controller);
  final channel = controller.channelById(channelId);
  unawaited(
    showScopedResourceDialog<void>(
      context,
      authorityChanges: controller,
      accepts: () =>
          authority == workspaceAuthority(controller) &&
          !channelAuthorityReduced(
            channel?.json,
            controller.channelById(channelId)?.json,
          ),
      form: true,
      builder: (_) => CreateTaskDialog.forChannel(
        controller: controller,
        channelId: channelId,
      ),
    ),
  );
}

/// The Tasks card's body. The tasks are the channel's task bucket the chat
/// already loads (MessageTaskCache, Web `selectChannelTaskBucket`), kept live
/// by task events; the panel reads it and, when nobody has yet, starts the one
/// read of it ([MessageTaskCache.warm]: a fresh or in-flight bucket is not
/// requested again).
class ChannelSideTasksPanel extends StatefulWidget {
  const ChannelSideTasksPanel({
    super.key,
    required this.controller,
    required this.channelId,
    required this.filter,
    required this.onFilterChanged,
    required this.onOpenTask,
    required this.covering,
    this.toolbarAction,
  });
  final WorkspaceController controller;
  final String channelId;
  final ChannelTasksFilter filter;
  final ValueChanged<ChannelTasksFilter> onFilterChanged;

  /// Opens the task in its dialog (Web `useOpenTask`).
  final void Function(Map<String, dynamic> task) onOpenTask;

  /// The card covers the conversation (a phone): "+" cannot reach a composer.
  final bool covering;

  /// Shown at the end of the filter row. The conversation Tasks tab has no
  /// card head of its own, so its New task goes here; the side card keeps it
  /// in the card head (Web ChannelSideCard `ownActions`).
  final Widget? toolbarAction;

  @override
  State<ChannelSideTasksPanel> createState() => _ChannelSideTasksPanelState();
}

class _ChannelSideTasksPanelState extends State<ChannelSideTasksPanel> {
  WorkspaceController get w => widget.controller;
  late final MessageTaskCache cache = MessageTaskCache.of(w.client);
  late final Listenable changes = Listenable.merge([cache, w]);

  /// Lanes the person folded or unfolded; the others keep their initial fold.
  final folded = {...channelTasksInitiallyFolded};

  @override
  void initState() {
    super.initState();
    unawaited(cache.warm(w, widget.channelId));
  }

  @override
  void didUpdateWidget(ChannelSideTasksPanel old) {
    super.didUpdateWidget(old);
    if (old.channelId != widget.channelId) {
      unawaited(cache.warm(w, widget.channelId));
    }
  }

  void toggle(String status) => setState(() {
    if (!folded.remove(status)) folded.add(status);
  });

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: changes,
    builder: (context, _) {
      final bucket = cache.tasks(w, widget.channelId);
      final all = [...?bucket?.values];
      final viewer = w.client.user?.id;
      final mine = [
        for (final task in all)
          if (channelTaskIsOnViewer(task, viewer)) task,
      ];
      bool active(Map<String, dynamic> task) =>
          channelTasksActiveStatuses.contains(task['status']);
      final activeAll = all.where(active).length;
      final activeMine = mine.where(active).length;
      final visible = widget.filter == ChannelTasksFilter.mine ? mine : all;
      final groups = <({String status, List<Map<String, dynamic>> tasks})>[
        for (final status in channelTasksStatusOrder)
          (
            status: status,
            tasks:
                [
                  for (final task in visible)
                    if (task['status'] == status) task,
                ]..sort(
                  (a, b) => (b['taskNumber'] as int).compareTo(
                    a['taskNumber'] as int,
                  ),
                ),
          ),
      ].where((group) => group.tasks.isNotEmpty).toList();
      final mineFilter = widget.filter == ChannelTasksFilter.mine;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _FilterBar(
            filter: widget.filter,
            activeAll: activeAll,
            activeMine: activeMine,
            onChanged: widget.onFilterChanged,
            action: widget.toolbarAction,
          ),
          Expanded(
            child: visible.isEmpty && bucket != null
                ? Center(
                    child: SingleChildScrollView(
                      child: RaftEmptyState(
                        glyph: RaftGlyph.listTodo,
                        title: raftText(
                          context,
                          mineFilter
                              ? 'Nothing is waiting on you'
                              : 'No tasks yet',
                        ),
                      ),
                    ),
                  )
                : RaftAnchoredScroller(
                    builder: (context, controller, anchor) =>
                        _lanes(context, groups, controller, anchor),
                  ),
          ),
        ],
      );
    },
  );

  /// The lanes as one lazy list: each heading and each task row is its own
  /// item, keyed by what it shows, so a task event that adds, moves or removes
  /// a row above the reader leaves their rows where they are (Web: the
  /// browser's scroll anchoring). A change of channel or filter is the
  /// reader's own and lists other tasks from where they are.
  Widget _lanes(
    BuildContext context,
    List<({String status, List<Map<String, dynamic>> tasks})> groups,
    ScrollController controller,
    RaftListAnchor anchor,
  ) {
    final items = <(String, WidgetBuilder)>[
      for (final (i, group) in groups.indexed) ...[
        (
          'channel-tasks-lane-${group.status}',
          (_) => _LaneHeading(
            status: group.status,
            count: group.tasks.length,
            first: i == 0,
            folded: folded.contains(group.status),
            onToggle: () => toggle(group.status),
          ),
        ),
        if (!folded.contains(group.status))
          for (final (j, task) in group.tasks.indexed)
            (
              'channel-tasks-task-${task['id']}',
              (_) => RaftTaskCardRow(
                task: messageTaskChipRow(w, task),
                divider: j > 0,
                onOpen: () => widget.onOpenTask(task),
              ),
            ),
      ],
    ];
    final keys = [for (final (key, _) in items) key];
    final indexes = {for (final (i, key) in keys.indexed) key: i};
    anchor.observe(
      view: (widget.channelId, widget.filter),
      keys: keys,
      position: controller.hasClients ? controller.position : null,
    );
    return ListView.builder(
      controller: controller,
      primary: false,
      padding: raftScrollPadding(
        context,
        const EdgeInsets.only(bottom: RaftSpace.x4),
      ),
      itemCount: items.length,
      findChildIndexCallback: (key) =>
          key is ValueKey<String> ? indexes[key.value] : null,
      itemBuilder: (context, index) {
        final (key, build) = items[index];
        return RaftAnchoredRow(
          key: ValueKey(key),
          controller: anchor.controller,
          rowKey: key,
          child: build(context),
        );
      },
    );
  }
}

/// Web `TasksPanelToolbar` with its one segmented control: 20px in (16 on a
/// phone), 12px above and below by touch; with a mouse the tasks start 8px
/// under it (the first lane heading supplies them).
class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.filter,
    required this.activeAll,
    required this.activeMine,
    required this.onChanged,
    this.action,
  });
  final ChannelTasksFilter filter;
  final int activeAll, activeMine;
  final ValueChanged<ChannelTasksFilter> onChanged;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final inset = RaftTaskCardRow.insetOf(context);
    final touch = RaftInteraction.of(context).touch;
    final control = RaftSegmentedControl<ChannelTasksFilter>(
      value: filter,
      label: raftText(context, 'Show all tasks or only tasks assigned to you'),
      onChanged: onChanged,
      items: [
        RaftSegmentedOption(
          value: ChannelTasksFilter.all,
          label: 'All',
          count: activeAll > 0 ? '$activeAll' : null,
          itemKey: const ValueKey('channel-tasks-filter-all'),
        ),
        RaftSegmentedOption(
          value: ChannelTasksFilter.mine,
          label: 'For me',
          count: activeMine > 0 ? '$activeMine' : null,
          itemKey: const ValueKey('channel-tasks-filter-mine'),
        ),
      ],
    );
    return Padding(
      // 12 above; 12 below by touch, none with a mouse (the lanes start
      // right under the filter).
      padding: EdgeInsets.symmetric(horizontal: inset)
          .copyWith(top: RaftSpace.x3, bottom: touch ? RaftSpace.x3 : null),
      child: action == null
          ? Align(alignment: AlignmentDirectional.centerStart, child: control)
          // With an action (the conversation tab's New task): one line when
          // both fit, else New task wraps under the filter (narrow screens,
          // larger text), so neither is squeezed.
          : Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: RaftSpace.x2,
              runSpacing: RaftSpace.x2,
              children: [control, action!],
            ),
    );
  }
}

/// The heading of Web `CompactStatusGroup` (the status's mark, its name, how
/// many, a chevron); its rows follow it as items of the same list, unless
/// folded. The heading is a label over its rows, not a row: hover darkens its
/// words and lays no fill.
class _LaneHeading extends StatelessWidget {
  const _LaneHeading({
    required this.status,
    required this.count,
    required this.first,
    required this.folded,
    required this.onToggle,
  });
  final String status;
  final int count;
  final bool first;
  final bool folded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final inset = RaftTaskCardRow.insetOf(context);
    final fine = !RaftInteraction.of(context).touch;
    final label = raftText(context, raftTaskStatusLabel(status));
    return RaftInteractive(
      key: ValueKey('channel-tasks-group-$status'),
      onPressed: onToggle,
      semanticLabel: raftFormat(
        context,
        folded ? 'Show {status}' : 'Hide {status}',
        {'status': label},
      ),
      expanded: !folded,
      builder: (context, state) {
        final ink = state.hovered ? t.ui.foreground : t.ui.foregroundMuted;
        return ExcludeSemantics(
          child: ConstrainedBox(
            // A 40px box, the words 6px above its bottom: 16px of room
            // above them; with a mouse the first heading is 7px under the
            // filter. A minimum, so larger text grows it.
            // ds-allow: Web ChannelTasksPanel CompactStatusGroup heading box h-10 (40px), no token
            constraints: BoxConstraints(minHeight: first && fine ? 0 : 40),
            child: Padding(
              // ds-allow: Web v1.63 CompactStatusGroup first pointer heading uses pt-[7px]; other edges use shared inset/spacing tokens.
              padding: EdgeInsets.fromLTRB(
                inset,
                // ignore: raft_lints/off_grid_spacing -- Web CompactStatusGroup pointer first heading pt-[7px].
                first && fine ? 7 : RaftSpace.x4,
                inset,
                RaftSpace.x1_5,
              ),
              child: Align(
                alignment: AlignmentDirectional.bottomStart,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: RaftSpace.x1_5,
                  children: [
                    RaftMessageTaskStatusIcon(
                      status: raftTaskStatusOf(status),
                      color: RaftMessageTaskChipRecipe(
                        t,
                        raftTaskStatusOf(status),
                      ).iconForeground,
                      size: 10,
                    ),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.scale(RaftTypeScale.footnote, color: ink),
                      ),
                    ),
                    Text(
                      '$count',
                      style: t.scale(
                        RaftTypeScale.monoMeta,
                        mono: true,
                        color: t.ui.foregroundHint,
                      ),
                    ),
                    RaftIcon(
                      folded ? RaftGlyph.chevronRight : RaftGlyph.chevronDown,
                      size: 14,
                      color: state.hovered
                          ? t.ui.foreground
                          : t.ui.foregroundHint,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
