import 'dart:async';

import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import 'agent_activity_reload.dart';
import 'agent_activity_summaries.dart';
import 'agent_now_card.dart';

const recentActivityTurns = 3;

class AgentRecentActivitySnapshot {
  List<TurnSummary> turns = const [];
  TurnSummary? running;
  bool loaded = false;
}

class AgentRecentActivity extends StatefulWidget {
  const AgentRecentActivity({
    super.key,
    required this.controller,
    required this.agentId,
    required this.activity,
    required this.activityText,
    required this.status,
    required this.onOpenActivity,
    this.clock,
  });
  final WorkspaceController controller;
  final String agentId, activity, activityText;

  final Widget status;
  final VoidCallback onOpenActivity;
  final DateTime Function()? clock;

  @override
  State<AgentRecentActivity> createState() => _AgentRecentActivityState();
}

class _AgentRecentActivityState extends State<AgentRecentActivity> {
  late AgentRecentActivitySnapshot snapshot;
  AgentActivityReload? _reload;
  int _request = 0;

  WorkspaceController get w => widget.controller;

  AgentRecentActivitySnapshot _snapshot() => w.agentTabCache.putIfAbsent(
    'recent-activity/${widget.agentId}',
    AgentRecentActivitySnapshot.new,
  ) as AgentRecentActivitySnapshot;

  @override
  void initState() {
    super.initState();
    _open();
  }

  void _open() {
    snapshot = _snapshot();
    _reload?.dispose();
    _reload = AgentActivityReload(
      events: w.client.events,
      agentId: widget.agentId,
      load: _load,
    );
    unawaited(_load());
  }

  @override
  void didUpdateWidget(covariant AgentRecentActivity old) {
    super.didUpdateWidget(old);
    if (old.agentId != widget.agentId) {
      _request++;
      _open();
    }
  }

  @override
  void dispose() {
    _request++;
    _reload?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final request = ++_request, id = widget.agentId;
    try {
      final result = await w.query(
        '/agents/$id/activity-summaries',
        query: {'limit': '${recentActivityTurns + 1}'},
      );
      if (!mounted || request != _request || id != widget.agentId) return;
      final page = TurnSummaryPage.parse(result);
      final runningId = page.current?.id;
      setState(() {
        snapshot
          ..turns = runningId == null
              ? page.summaries
              : page.summaries.where((t) => t.id != runningId).toList()
          ..running = page.current
          ..loaded = true;
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => Column(
    key: const ValueKey('agent-recent-activity'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        // ds-allow: Web `px-5 py-4`
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: AgentNowCard(
          controller: w,
          activity: widget.activity,
          activityText: widget.activityText,
          turns: snapshot.turns,
          running: snapshot.running,
          status: widget.status,
          onOpenActivity: widget.onOpenActivity,
          recentRows: recentActivityTurns,
          clock: widget.clock,
        ),
      ),
      const RaftSeparator(),
    ],
  );
}
