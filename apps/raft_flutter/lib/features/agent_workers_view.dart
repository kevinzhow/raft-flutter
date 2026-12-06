// Web 1.45 AgentActivityLog.tsx `WorkersList`, AgentWorkerRows.tsx and the
// "Recently ended" group of AgentWorkerTimeline.tsx: with worker_v1 on, the
// Activity tab's sub-agents view is titled Workers and lists the agent's
// Workers first (live rows with Stop), then the launches that ended in the
// last 7 days, then the runtime's own sub-agents. A row with a launch id
// opens its timeline in place.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/source_list_format.dart';
import '../data/workspace_controller.dart';
import 'activity_row_time.dart';
import 'agent_activity_summaries.dart' show formatTurnDuration;
import 'agent_detail_view.dart' show agentTimeFormatter;
import 'agent_raw_log.dart';
import 'agent_subagent_groups.dart';
import 'agent_subagents_view.dart' show subagentRowData;
import 'agent_worker_timeline.dart';
import 'agent_workers.dart';
import 'icu_message.dart';
import 'worker_observability_text.dart';

/// Web `WorkersPanelProps`: what the view needs to show and stop the agent's
/// Workers.
@immutable
class WorkersPanel {
  const WorkersPanel({
    required this.parentHandle,
    required this.canStop,
    required this.computerOffline,
    this.leaveFor,
  });

  /// The agent's handle, without `@`: the conversation goes back to it.
  final String parentHandle;

  /// The viewer may stop them (the agent's runtime control, a live agent).
  final bool canStop;
  final bool computerOffline;

  /// Leaves the profile the view is on for a conversation it opens (a
  /// timeline's View message); null opens it beneath.
  final Future<void> Function(Future<void> Function() open)? leaveFor;

  @override
  bool operator ==(Object other) =>
      other is WorkersPanel &&
      other.parentHandle == parentHandle &&
      other.canStop == canStop &&
      other.computerOffline == computerOffline &&
      other.leaveFor == leaveFor;

  @override
  int get hashCode =>
      Object.hash(parentHandle, canStop, computerOffline, leaveFor);
}

/// The catalog formatter the shared Worker wording takes.
WorkerTranslate workerTranslate(BuildContext context) =>
    (source, values) => raftFormat(context, source, values);

/// Web `agoText`: "3 minutes ago", "5 hours ago" (under 48), "3 days ago".
String workerAgoText(BuildContext context, int ageMs) {
  final minutes = math.max<int>(1, (ageMs / 60000).round());
  if (minutes < 60) {
    return icuText(
      context,
      '{count, plural, one {# minute ago} other {# minutes ago}}',
      {'count': minutes},
    );
  }
  final hours = (minutes / 60).round();
  if (hours < 48) {
    return icuText(
      context,
      '{count, plural, one {# hour ago} other {# hours ago}}',
      {'count': hours},
    );
  }
  return icuText(
    context,
    '{count, plural, one {# day ago} other {# days ago}}',
    {'count': (hours / 24).round()},
  );
}

/// `intl.formatList(…, conjunction)` in the app's language.
String workerObjectList(BuildContext context, List<String> objects) =>
    joinConjunction(
      objects,
      chinese: Localizations.localeOf(context).languageCode == 'zh',
    );

int? _parseMs(String? iso) =>
    iso == null ? null : DateTime.tryParse(iso)?.millisecondsSinceEpoch;

/// The launch a timeline is opened for (Web `OpenWorkerTimeline`).
@immutable
class OpenWorkerTimeline {
  const OpenWorkerTimeline({
    required this.launchId,
    required this.worker,
    this.object,
  });
  final String launchId, worker;

  /// #22: absent for a Worker that holds no conversation.
  final String? object;
}

/// Web `WorkersList`: the agent's Workers, its recent launches and its
/// runtime's sub-agents; a launch's timeline opened in place.
class AgentWorkersList extends StatefulWidget {
  const AgentWorkersList({
    super.key,
    required this.controller,
    required this.agentId,
    required this.workers,
    required this.panel,
    required this.source,
    required this.groups,
    required this.onOpenSubagent,
  });
  final WorkspaceController controller;
  final String agentId;
  final AgentWorkers workers;
  final WorkersPanel panel;
  final AgentActivityLogSource source;
  final List<SubagentGroup> groups;
  final ValueChanged<String> onOpenSubagent;

  @override
  State<AgentWorkersList> createState() => _AgentWorkersListState();
}

class _AgentWorkersListState extends State<AgentWorkersList> {
  late RecentWorkersReader recent = _reader();
  late Listenable _changes = Listenable.merge([widget.workers, recent]);
  OpenWorkerTimeline? timeline;

  RecentWorkersReader _reader() =>
      RecentWorkersReader(w: widget.controller, agentId: widget.agentId);

  @override
  void initState() {
    super.initState();
    widget.workers.addListener(_liveChanged);
    _liveChanged();
  }

  @override
  void didUpdateWidget(AgentWorkersList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.workers, widget.workers) ||
        oldWidget.agentId != widget.agentId) {
      oldWidget.workers.removeListener(_liveChanged);
      recent.dispose();
      recent = _reader();
      _changes = Listenable.merge([widget.workers, recent]);
      timeline = null;
      widget.workers.addListener(_liveChanged);
      _liveChanged();
    }
  }

  @override
  void dispose() {
    widget.workers.removeListener(_liveChanged);
    recent.dispose();
    super.dispose();
  }

  /// Web `liveKey`: a live row that changed launch, or went, reads the recent
  /// launches again (one that ended moves there).
  void _liveChanged() => recent.liveChanged([
    for (final row in widget.workers.workers) row.launchId ?? row.worker,
  ]);

  void _open(OpenWorkerTimeline open) => setState(() => timeline = open);

  void _openLive(WorkersReadRow row) {
    final launchId = row.launchId;
    if (launchId == null) return;
    _open(
      OpenWorkerTimeline(
        launchId: launchId,
        worker: row.worker,
        object: row.object,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _changes,
    builder: (context, _) {
      final view = widget.workers;
      final open = timeline;
      if (open != null) {
        final live = view.workers
            .where((r) => r.launchId == open.launchId)
            .firstOrNull;
        final ended = recent.workers
            ?.where((r) => r.launchId == open.launchId && r.endedAt != null)
            .firstOrNull;
        return AgentWorkerTimelineDetail(
          key: ValueKey('worker-timeline-${open.launchId}'),
          controller: widget.controller,
          agentId: widget.agentId,
          open: open,
          panel: widget.panel,
          live: live,
          ended: ended,
          view: view,
          onBack: () => setState(() => timeline = null),
        );
      }
      return _list(context, view);
    },
  );

  Widget _list(BuildContext context, AgentWorkers view) {
    final groups = widget.groups;
    final ended = _endedLaunches(recent.workers);
    final workersShown =
        view.workers.isNotEmpty ||
        view.stale ||
        view.status == AgentWorkersStatus.unknown ||
        ended.isNotEmpty;
    final canvas = RaftTokens.of(context).colors['layer-canvas']!;
    // The first read is still out: no empty state yet (it would flash
    // before the rows).
    if (groups.isEmpty && view.status == AgentWorkersStatus.loading) {
      return ColoredBox(color: canvas, child: const SizedBox.expand());
    }
    if (groups.isEmpty && !workersShown) {
      return ColoredBox(
        color: canvas,
        child: RaftProductEmptyState(
          key: const ValueKey('workers-empty'),
          title: raftText(context, 'No Workers right now'),
          icon: (context, size, color) =>
              RaftIcon(RaftGlyph.bot, size: size, color: color),
        ),
      );
    }
    return ColoredBox(
      color: canvas,
      child: RaftSubagentsList(
        key: const ValueKey('workers-list'),
        leading: [
          ..._workersGroup(context, view),
          ..._recentGroup(context, view, ended),
        ],
        running: [
          for (final g in groups)
            if (g.state == SubagentState.running)
              subagentRowData(context, widget.source, g, runtimeTag: true),
        ],
        ended: [
          for (final g in groups)
            if (g.state != SubagentState.running)
              subagentRowData(context, widget.source, g, runtimeTag: true),
        ],
        runningLabel: raftText(context, 'Running'),
        endedLabel: raftText(context, 'Ended'),
        footer: groups.isEmpty
            ? null
            : raftText(
                context,
                "Lists the subagents in this agent's recent activity.",
              ),
        onOpen: widget.onOpenSubagent,
      ),
    );
  }

  /// Web `AgentWorkersGroup`: nothing before the first answer; with no
  /// snapshot, the heading and why; else the live rows (stale ones saying how
  /// old they are).
  List<Widget> _workersGroup(BuildContext context, AgentWorkers view) {
    final title = raftText(context, 'Workers');
    if (view.status == AgentWorkersStatus.loading) return const [];
    if (view.status == AgentWorkersStatus.unknown) {
      return [
        RaftSubagentGroupHeading(
          key: const ValueKey('workers-heading'),
          label: title,
          count: 0,
          busy: false,
        ),
        RaftSubagentsCaption(
          raftText(context, "Can't see this agent's Workers right now."),
          key: const ValueKey('workers-unknown'),
          placement: RaftSubagentsCaptionPlacement.underHeading,
        ),
      ];
    }
    final rows = view.workers;
    if (rows.isEmpty && !view.stale) return const [];
    final received = view.receivedAtMs;
    return [
      RaftSubagentGroupHeading(
        key: const ValueKey('workers-heading'),
        label: title,
        count: rows.length,
        busy: !view.stale && rows.isNotEmpty,
      ),
      if (view.stale)
        RaftSubagentsCaption(
          raftFormat(context, 'Last seen {ago}', {
            'ago': received == null
                ? ''
                : workerAgoText(context, view.nowMs - received),
          }),
          key: const ValueKey('workers-stale'),
          placement: RaftSubagentsCaptionPlacement.underHeading,
        ),
      if (rows.isNotEmpty)
        RaftListRowGroup(
          children: [
            for (final row in rows)
              _WorkerRow(
                key: ValueKey('worker-row-${row.worker}'),
                controller: widget.controller,
                agentId: widget.agentId,
                panel: widget.panel,
                row: row,
                view: view,
                onOpen: row.launchId == null ? null : () => _openLive(row),
              ),
          ],
        ),
    ];
  }

  /// Web `RecentWorkersGroup`: "Recently ended", one row per launch that
  /// ended; nothing while none did (or before the first read).
  List<Widget> _recentGroup(
    BuildContext context,
    AgentWorkers view,
    List<RecentWorker> ended,
  ) {
    if (ended.isEmpty) return const [];
    final f = agentTimeFormatter(context, widget.controller);
    final copy = RowTimeCopy.of(context);
    final now = DateTime.fromMillisecondsSinceEpoch(view.nowMs);
    final tr = workerTranslate(context);
    final parent = widget.panel.parentHandle;
    RaftWorkerRow row(RecentWorker r) {
      final time = r.endedAt == null
          ? null
          : formatRowTime(r.endedAt, now: now, formatter: f, copy: copy);
      final startedAt = _parseMs(r.startedAt), endedAt = _parseMs(r.endedAt);
      final reason = r.reason;
      final facts = [
        r.object,
        reason == null
            ? null
            : workerEndReason(
                reason,
                parent,
                translate: tr,
                stoppedBy: r.stoppedBy,
                waitingOn: r.waitingOn,
              ),
        startedAt == null || endedAt == null
            ? null
            : raftFormat(context, 'ran {span}', {
                'span': workerSpan(endedAt - startedAt, translate: tr),
              }),
        r.handedBack != null && r.handedBack! > 0
            ? raftFormat(context, '{count} handed back', {
                'count': r.handedBack,
              })
            : null,
      ].whereType<String>().where((s) => s.isNotEmpty).join(' · ');
      return RaftWorkerRow(
        key: ValueKey('worker-recent-row-${r.launchId}'),
        title: r.worker,
        facts: facts,
        meta: time == null ? null : (time.older ? time.words : time.shown),
        metaTooltip: time?.words,
        chevron: true,
        onOpen: () => _open(
          OpenWorkerTimeline(
            launchId: r.launchId,
            worker: r.worker,
            object: r.object,
          ),
        ),
      );
    }

    return [
      RaftSubagentGroupHeading(
        key: const ValueKey('workers-recent-heading'),
        label: raftText(context, 'Recently ended'),
        count: ended.length,
        busy: false,
      ),
      RaftListRowGroup(
        key: const ValueKey('workers-recent'),
        children: [for (final r in ended) row(r)],
      ),
      RaftSubagentsCaption(
        raftText(context, 'Workers that ended in the last 7 days.'),
        placement: RaftSubagentsCaptionPlacement.underGroup,
      ),
    ];
  }
}

/// One row per launch that ended (the read is per launch; a repeat would be
/// two rows with one key).
List<RecentWorker> _endedLaunches(List<RecentWorker>? workers) {
  final byLaunch = <String, RecentWorker>{};
  for (final r in workers ?? const <RecentWorker>[]) {
    if (r.endedAt != null && r.launchId.isNotEmpty) byLaunch[r.launchId] = r;
  }
  return [...byLaunch.values];
}

/// Web `liveMark`: a live row's mark, its words and whether it is a warning.
/// Null: none.
({String text, bool warning})? workerLiveMark(
  BuildContext context,
  WorkersReadRow row,
  int nowMs,
  int readAtMs,
) {
  final tr = workerTranslate(context);
  String span(int ms) => workerSpan(ms, translate: tr);
  if (row.stalled) {
    final last = _parseMs(row.lastEventAt);
    final silent = math.max<int>(
      workerQuietAfterMs,
      last == null ? 0 : nowMs - last,
    );
    return (
      text: raftFormat(context, 'No activity for {span}', {
        'span': span(silent),
      }),
      warning: true,
    );
  }
  final waitingAt = _parseMs(row.oldestWaitingAt);
  final waited = waitingAt == null ? null : math.max<int>(0, nowMs - waitingAt);
  final from = row.waitingFrom;
  String waiting(int ms) => from != null
      ? raftFormat(context, '@{person} waiting {span}', {
          'person': from,
          'span': span(ms),
        })
      : raftFormat(context, 'Someone waiting {span}', {'span': span(ms)});
  if (waited != null && waited >= workerHumanWaitingAfterMs) {
    return (text: waiting(waited), warning: true);
  }
  final inToolFor = row.inToolForMs;
  if (row.doing == 'tool' && inToolFor != null) {
    final inTool = inToolFor + math.max<int>(0, nowMs - readAtMs);
    final tool = row.tool;
    return (
      text: tool != null
          ? raftFormat(context, 'In {tool} for {span}', {
              'tool': tool,
              'span': span(inTool),
            })
          : raftFormat(context, 'In a tool for {span}', {'span': span(inTool)}),
      warning: false,
    );
  }
  if (waited != null) return (text: waiting(waited), warning: false);
  return null;
}

/// Web `WorkerRow`: one live Worker, its facts as one line (`w1 ·
/// #eng:#7 · claude-opus-5-5 · 12m 0s · progress 4 minutes ago: …`) after
/// its mark; the row opens its timeline, Stop at its end.
class _WorkerRow extends StatelessWidget {
  const _WorkerRow({
    super.key,
    required this.controller,
    required this.agentId,
    required this.panel,
    required this.row,
    required this.view,
    required this.onOpen,
  });
  final WorkspaceController controller;
  final String agentId;
  final WorkersPanel panel;
  final WorkersReadRow row;
  final AgentWorkers view;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final nowMs = view.nowMs;
    final since = _parseMs(row.since);
    final progressAt = _parseMs(row.progressAt);
    final progressAge = progressAt == null
        ? 0
        : math.max<int>(0, nowMs - progressAt);
    final mark = view.stale
        ? null
        : workerLiveMark(context, row, nowMs, view.readAtMs);
    final full = row.fullObjects, post = row.postObjects;
    final progress = row.progressText;
    final facts = [
      full.isNotEmpty
          ? workerObjectList(context, full)
          : raftText(context, 'holds no conversation'),
      if (post.isNotEmpty)
        raftFormat(context, 'can also post in {objects}', {
          'objects': workerObjectList(context, post),
        }),
      ?row.model,
      if (row.state == 'starting')
        raftText(context, 'starting')
      else if (since != null)
        formatTurnDuration(context, nowMs - since),
      if (progress != null)
        progressAge < 60000
            ? raftFormat(context, 'progress just now: {line}', {
                'line': progress,
              })
            : raftFormat(context, 'progress {ago}: {line}', {
                'ago': workerAgoText(context, progressAge),
                'line': progress,
              }),
    ].where((s) => s.isNotEmpty).join(' · ');
    return RaftWorkerRow(
      title: row.worker,
      facts: facts,
      mark: mark?.text,
      markWarning: mark?.warning ?? false,
      onOpen: onOpen,
      openLabel: onOpen == null
          ? null
          : raftFormat(context, "Open {worker}'s timeline", {
              'worker': row.worker,
            }),
      trailing: panel.canStop
          ? WorkerStopControl(
              controller: controller,
              agentId: agentId,
              parentHandle: panel.parentHandle,
              row: row,
              view: view,
              computerOffline: panel.computerOffline,
            )
          : null,
    );
  }
}

/// Web `stopBody`: the Stop dialog's consequence (#22: a Worker may hold
/// none, one or several conversations).
String _stopBody(BuildContext context, List<String> objects, String parent) {
  if (objects.isEmpty) {
    return raftFormat(
      context,
      'It holds no conversation, so nothing goes back to @{parent}.',
      {'parent': parent},
    );
  }
  if (objects.length == 1) {
    return raftFormat(context, '{object} goes back to @{parent}.', {
      'object': objects.single,
      'parent': parent,
    });
  }
  return raftFormat(context, '{objects} go back to @{parent}.', {
    'objects': workerObjectList(context, objects),
    'parent': parent,
  });
}

/// Web `WorkerStopControl`: Stop, then a small confirmation with a warning
/// confirm. Disabled, its reason in a tooltip, with the Computer offline or
/// the rows stale. Used by the rows (ghost) and the timeline (outline).
class WorkerStopControl extends StatelessWidget {
  const WorkerStopControl({
    super.key,
    required this.controller,
    required this.agentId,
    required this.parentHandle,
    required this.row,
    required this.view,
    required this.computerOffline,
    this.outline = false,
  });
  final WorkspaceController controller;
  final String agentId, parentHandle;
  final WorkersReadRow row;
  final AgentWorkers view;
  final bool computerOffline, outline;

  Future<void> _ask(BuildContext context) async {
    final objects = row.fullObjects;
    // Taken now: the row can go while the dialog is open (the Worker ended;
    // a Stop then says it had already), and the toast outlives both.
    final toasts = WorkerStopToasts.of(
      context,
      worker: row.worker,
      objects: objects,
      objectList: workerObjectList(context, objects),
      parentHandle: parentHandle,
    );
    final markStopped = view.markStopped;
    await showRaftDialog<bool>(
      context: context,
      builder: (dialog) => RaftConfirmDialog(
        surfaceKey: const ValueKey('worker-stop-dialog'),
        title: raftFormat(dialog, 'Stop {worker}?', {'worker': row.worker}),
        message: _stopBody(dialog, objects, parentHandle),
        confirmLabel: raftText(dialog, 'Stop'),
        cancelLabel: raftText(dialog, 'Cancel'),
        confirmVariant: RaftButtonRecipeVariant.warning,
        confirmKey: const ValueKey('worker-stop-confirm'),
        size: RaftDialogSize.sm,
        onConfirm: () => stopWorkerWithFeedback(
          controller,
          toasts,
          agentId: agentId,
          worker: row.worker,
          onStopped: markStopped,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Why Stop is unavailable, when it is.
    final blocked = computerOffline
        ? raftText(context, "This agent's Computer is offline.")
        : view.stale
        ? raftText(
            context,
            "This agent's Computer hasn't reported its Workers for a while. Check that the Computer is online, then try again.",
          )
        : null;
    return RaftButton(
      key: ValueKey('worker-stop-${row.worker}'),
      label: raftText(context, 'Stop'),
      semanticLabel: raftFormat(context, 'Stop {worker}', {
        'worker': row.worker,
      }),
      tone: outline
          ? RaftButtonRecipeVariant.outline
          : RaftButtonRecipeVariant.ghost,
      size: RaftButtonRecipeSize.md,
      disabled: blocked != null,
      focusableWhenDisabled: true,
      tooltip: blocked,
      onPressed: () => unawaited(_ask(context)),
    );
  }
}
