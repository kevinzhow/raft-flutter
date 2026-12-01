import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';

enum AgentSkillsState { ok, stale, unavailable }

/// `GET /agents/:id/skills` body: `{global, workspace, state}` (Web
class AgentSkillsAnswer {
  const AgentSkillsAnswer({
    this.global = const [],
    this.workspace = const [],
    this.state = AgentSkillsState.ok,
  });

  factory AgentSkillsAnswer.parse(Object? body) {
    final data = body is Map ? body : const {};
    List<Map<String, dynamic>> rows(Object? v) => [
      for (final r in (v is List ? v : const []))
        if (r is Map) Map<String, dynamic>.from(r),
    ];
    return AgentSkillsAnswer(
      global: rows(data['global']),
      workspace: rows(data['workspace']),
      state: switch (data['state']) {
        'stale' => AgentSkillsState.stale,
        'unavailable' => AgentSkillsState.unavailable,
        _ => AgentSkillsState.ok,
      },
    );
  }

  final List<Map<String, dynamic>> global, workspace;
  final AgentSkillsState state;
}

class _SkillsSnapshot {
  AgentSkillsAnswer? answer;

  bool failed = false;
}

class AgentSkillsSection extends StatefulWidget {
  const AgentSkillsSection({
    super.key,
    required this.controller,
    required this.agentId,
  });
  final WorkspaceController controller;
  final String agentId;
  @override
  State<AgentSkillsSection> createState() => _AgentSkillsSectionState();
}

class _AgentSkillsSectionState extends State<AgentSkillsSection> {
  WorkspaceController get w => widget.controller;
  late _SkillsSnapshot snapshot = _snapshot();
  _SkillsSnapshot _snapshot() => w.agentTabCache.putIfAbsent(
    'skills/${widget.agentId}',
    _SkillsSnapshot.new,
  ) as _SkillsSnapshot;
  int _ticket = 0;
  bool _reading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_read(explicit: false));
  }

  @override
  void didUpdateWidget(AgentSkillsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.agentId != widget.agentId) {
      snapshot = _snapshot();
      unawaited(_read(explicit: false));
    }
  }

  Future<void> _read({required bool explicit}) async {
    final ticket = ++_ticket;
    final held = snapshot;
    setState(() {
      _reading = true;
      if (explicit) held.failed = false;
    });
    AgentSkillsAnswer? answer;
    var failed = false;
    try {
      answer = AgentSkillsAnswer.parse(
        await w.query('/agents/${widget.agentId}/skills'),
      );
    } catch (_) {
      failed = true;
    }
    if (!mounted || ticket != _ticket || !identical(held, snapshot)) {
      if (answer != null && answer.state != AgentSkillsState.unavailable) {
        held.answer = answer;
      }
      return;
    }
    setState(() {
      _reading = false;
      final shown = held.answer;
      final keepShown =
          !explicit &&
          shown != null &&
          (failed || answer?.state == AgentSkillsState.unavailable);
      if (keepShown) return;
      held.failed = failed;
      if (answer != null) held.answer = answer;
    });
  }

  List<RaftSkillItem> _items(List<Map<String, dynamic>> rows) => [
    for (final s in rows)
      RaftSkillItem(
        name: '${s['name'] ?? ''}',
        displayName: '${s['displayName'] ?? s['name'] ?? ''}',
        description: '${s['description'] ?? ''}',
        sourcePath: '${s['sourcePath'] ?? ''}',
        userInvocable: s['userInvocable'] == true,
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final answer = snapshot.answer;
    final unavailable = answer?.state == AgentSkillsState.unavailable;
    return RaftSkillsSection(
      global: _items(answer?.global ?? const []),
      workspace: _items(answer?.workspace ?? const []),
      loading: answer == null && !snapshot.failed && _reading,
      error: snapshot.failed
          ? raftText(context, 'Failed to load skills')
          : unavailable
          ? raftText(
              context,
              'Could not load skills from this Computer in time. Try again later.',
            )
          : null,
      stale: answer?.state == AgentSkillsState.stale && !snapshot.failed,
      onRetry: () => unawaited(_read(explicit: true)),
    );
  }
}
