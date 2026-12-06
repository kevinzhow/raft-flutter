// Web AgentActivityLog (default export): the Activity tab. It opens on the
// per-turn Overview with the raw log one toggle away (Web 1.24
// AgentActivityLog.tsx:647, 704; `activity_overview_web_v0` is retired) and,
// once the agent has had a subagent, a Subagents view (Web
// AgentActivityLog.tsx:656-712). With worker_v1 on (Web 1.45 `workers`), that
// view is titled Workers, always offered, and lists the agent's Workers first.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import 'agent_activity_overview.dart';
import 'agent_activity_refs.dart' show ActivityOpenTask;
import 'agent_raw_log.dart';
import 'agent_subagent_stop.dart';
import 'agent_subagents_view.dart';
import 'agent_workers.dart';
import 'agent_workers_view.dart';

/// Web `ActivityView`.
enum AgentActivityView { overview, raw, subagents }

class AgentActivityPane extends StatefulWidget {
  const AgentActivityPane({
    super.key,
    required this.controller,
    required this.agentId,
    required this.activity,
    required this.activityText,
    this.initialEntries = const [],
    this.machineId,
    this.onOpenComputer,
    this.canStopSubagents = false,
    this.onOpenTask,
    this.workers,
  });
  final WorkspaceController controller;
  final String agentId, activity, activityText;
  final String? machineId;
  final List<Map<String, dynamic>> initialEntries;
  final ValueChanged<String>? onOpenComputer;

  /// Web `canStopSubagents`: the viewer may stop a running subagent (Stop
  /// turn's authority, a runtime that can: `canStopSubagentsOf`).
  final bool canStopSubagents;

  /// Web `useRefNavigation().openTask`: opens task N of a conversation for a
  /// `#channel:#7` ref in the log. Absent: task refs read as plain text.
  final ActivityOpenTask? onOpenTask;

  /// Web 1.45 `workers` (worker_v1 on): the view titled Workers with the
  /// agent's Workers. Null: exactly as before.
  final WorkersPanel? workers;

  @override
  State<AgentActivityPane> createState() => _AgentActivityPaneState();
}

class _AgentActivityPaneState extends State<AgentActivityPane> {
  WorkspaceController get w => widget.controller;

  /// Web `view`: the Overview first.
  AgentActivityView view = AgentActivityView.overview;

  /// Web `openSubagent`: the group key the Subagents view shows in detail.
  String? openSubagent;

  late AgentActivityLogSource source = _open();

  /// Web `useAgentWorkers`: only with [AgentActivityPane.workers].
  AgentWorkers? workers;

  /// The segment's count: the subagents and the live Workers.
  late Listenable _segment = _segmentListenable();

  AgentActivityLogSource _open() => AgentActivityLogSource(
    controller: w,
    agentId: widget.agentId,
    initialEntries: widget.initialEntries,
  )..reload();

  Listenable _segmentListenable() =>
      workers == null ? source : Listenable.merge([source, workers]);

  bool _visible = true;

  @override
  void initState() {
    super.initState();
    if (widget.workers != null) {
      workers = AgentWorkers(w: w, agentId: widget.agentId);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = TickerMode.valuesOf(context).enabled;
    source.setActive(_visible);
    _syncWorkersPanel();
  }

  @override
  void didUpdateWidget(AgentActivityPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    final reopened =
        !identical(oldWidget.controller, widget.controller) ||
        oldWidget.agentId != widget.agentId;
    if (reopened) {
      source.dispose();
      source = _open();
      view = AgentActivityView.overview;
      openSubagent = null;
      _segment = _segmentListenable();
    }
    // Another agent, or the flag changed: nothing of the last one's is kept.
    if (reopened || (oldWidget.workers == null) != (widget.workers == null)) {
      workers?.dispose();
      workers = widget.workers == null
          ? null
          : AgentWorkers(w: w, agentId: widget.agentId);
      _syncWorkersPanel();
      _segment = _segmentListenable();
    }
  }

  @override
  void dispose() {
    source.dispose();
    workers?.dispose();
    super.dispose();
  }

  /// Web `panelOpen`: the Workers view is the one shown, on screen.
  void _syncWorkersPanel() =>
      workers?.panelOpen = _visible && view == AgentActivityView.subagents;

  /// Web `changeView`: opening the Workers view reads its rows at once.
  void _changeView(AgentActivityView next) {
    setState(() {
      view = next;
      openSubagent = null;
    });
    _syncWorkersPanel();
    if (next == AgentActivityView.subagents) unawaited(workers?.refresh());
  }

  /// Web `subagentLink.open`: the raw log's way into one subagent.
  void _openSubagentFromLog(String key) {
    setState(() {
      openSubagent = key;
      view = AgentActivityView.subagents;
    });
    _syncWorkersPanel();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ListenableBuilder(
        listenable: _segment,
        builder: (context, _) {
          // The Subagents segment appears once the agent has had one; the
          // Workers segment always.
          final subagents = source.subagents.length;
          final live = workers;
          final count = subagents + (live?.workers.length ?? 0);
          final showSubagents =
              live != null ||
              subagents > 0 ||
              view == AgentActivityView.subagents;
          return Padding(
            // ds-allow: Web `flex shrink-0 items-center px-4 pt-3`
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: RaftSegmentedControl<AgentActivityView>(
                key: const ValueKey('activity-view'),
                label: raftText(context, 'Activity view'),
                value: view,
                onChanged: _changeView,
                items: [
                  RaftSegmentedOption(
                    value: AgentActivityView.overview,
                    label: raftText(context, 'Overview'),
                    itemKey: const ValueKey('activity-view-overview'),
                  ),
                  RaftSegmentedOption(
                    value: AgentActivityView.raw,
                    label: raftText(context, 'Raw log'),
                    itemKey: const ValueKey('activity-view-raw'),
                  ),
                  if (showSubagents)
                    RaftSegmentedOption(
                      value: AgentActivityView.subagents,
                      label: raftText(
                        context,
                        live != null ? 'Workers' : 'Subagents',
                      ),
                      count: '$count',
                      itemKey: const ValueKey('activity-view-subagents'),
                    ),
                ],
              ),
            ),
          );
        },
      ),
      Expanded(
        child: switch (view) {
          AgentActivityView.overview => ListenableBuilder(
            listenable: source,
            builder: (context, _) => AgentActivityOverview(
              key: ValueKey('agent-overview-${widget.agentId}'),
              controller: w,
              agentId: widget.agentId,
              machineId: widget.machineId,
              activity: widget.activity,
              activityText: widget.activityText,
              hasRawActivity: source.entries.isNotEmpty,
              onShowRaw: () => _changeView(AgentActivityView.raw),
              onOpenComputer: widget.onOpenComputer,
            ),
          ),
          AgentActivityView.subagents => AgentSubagentsView(
            key: ValueKey('agent-subagents-${widget.agentId}'),
            source: source,
            openKey: openSubagent,
            onOpen: (key) => setState(() => openSubagent = key),
            onBack: () => setState(() => openSubagent = null),
            onOpenTask: widget.onOpenTask,
            workersList: switch ((workers, widget.workers)) {
              (final AgentWorkers live, final WorkersPanel panel) =>
                (context, groups) => AgentWorkersList(
                  key: ValueKey('agent-workers-${widget.agentId}'),
                  controller: w,
                  agentId: widget.agentId,
                  workers: live,
                  panel: panel,
                  source: source,
                  groups: groups,
                  onOpenSubagent: (key) => setState(() => openSubagent = key),
                ),
              _ => null,
            },
            onStop: widget.canStopSubagents
                ? (taskId) => unawaited(
                    stopSubagentWithFeedback(
                      context,
                      w,
                      widget.agentId,
                      taskId,
                    ),
                  )
                : null,
          ),
          AgentActivityView.raw => AgentRawLog(
            key: ValueKey('agent-activity-${widget.agentId}'),
            source: source,
            onOpenSubagent: _openSubagentFromLog,
            onOpenTask: widget.onOpenTask,
          ),
        },
      ),
    ],
  );
}
