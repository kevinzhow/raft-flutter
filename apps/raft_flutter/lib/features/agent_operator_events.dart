// `GET /agents/:id/operator-events` is manager-only: a 403 (or an older server
import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import 'agent_detail_view.dart' show agentTimeFormatter;

const operatorEventsFoldAt = 3;

const _kinds = {
  'start',
  'stop',
  'restart',
  'reset_session',
  'reset_full',
  'turn_stopped',
  'migration_started',
  'migration_cancelled',
  'config_changed',
  'system_restart',
};

class AgentOperatorEvent {
  const AgentOperatorEvent({
    required this.id,
    required this.at,
    required this.kind,
    required this.system,
    this.actorName,
    this.details = const {},
  });

  final num at;
  final String id, kind;

  final bool system;

  final String? actorName;
  final Map<String, String> details;

  static AgentOperatorEvent? tryParse(Object? json) {
    if (json is! Map ||
        json['id'] is! String ||
        json['at'] is! num ||
        !_kinds.contains(json['kind'])) {
      return null;
    }
    final actor = json['actor'];
    final details = json['details'];
    return AgentOperatorEvent(
      id: json['id'] as String,
      at: json['at'] as num,
      kind: json['kind'] as String,
      system: actor is Map && actor['kind'] == 'system',
      actorName: actor is Map && actor['name'] is String
          ? actor['name'] as String
          : null,
      details: {
        if (details is Map)
          for (final e in details.entries)
            if (e.value is String) '${e.key}': e.value as String,
      },
    );
  }

  static List<AgentOperatorEvent> parsePage(Object? result) => [
    if (result is Map)
      for (final e in result['events'] as List? ?? const [])
        ?AgentOperatorEvent.tryParse(e),
  ];
}

String operatorEventText(BuildContext context, AgentOperatorEvent event) {
  final actor = event.system
      ? ''
      : event.actorName ?? raftText(context, 'Someone');
  String f(String source, [Map<String, Object?> extra = const {}]) =>
      raftFormat(context, source, {'actor': actor, ...extra});
  final d = event.details;
  return switch (event.kind) {
    'start' => f('{actor} started the agent'),
    'stop' => f('{actor} stopped the agent'),
    'restart' => f('{actor} restarted the agent'),
    'reset_session' => f('{actor} reset the session and restarted'),
    'reset_full' => f('{actor} reset the agent, workspace included'),
    'turn_stopped' => f('{actor} stopped the current turn'),
    'migration_started' =>
      d['fromComputer'] != null && d['toComputer'] != null
          ? f('{actor} started moving the agent from {from} to {to}', {
              'from': d['fromComputer'],
              'to': d['toComputer'],
            })
          : f('{actor} started moving the agent to another computer'),
    'migration_cancelled' => f('{actor} cancelled the move'),
    'config_changed' =>
      d['afterModel'] != null && d['beforeModel'] != null
          ? f('{actor} changed the model: {before} → {after}', {
              'before': d['beforeModel'],
              'after': d['afterModel'],
            })
          : d['afterRuntime'] != null && d['beforeRuntime'] != null
          ? f('{actor} changed the runtime: {before} → {after}', {
              'before': d['beforeRuntime'],
              'after': d['afterRuntime'],
            })
          : f("{actor} changed the agent's settings"),
    _ => raftText(context, 'Raft restarted the agent after failed starts'),
  };
}

sealed class OverviewSegment<T> {
  const OverviewSegment();
}

class TurnsSegment<T> extends OverviewSegment<T> {
  const TurnsSegment(this.turns);
  final List<T> turns;
}

class EventsSegment<T> extends OverviewSegment<T> {
  const EventsSegment(this.events);
  final List<AgentOperatorEvent> events;
}

({List<OverviewSegment<T>> segments, List<AgentOperatorEvent> after})
interleaveOperatorEvents<T>(
  List<T> turns,
  List<AgentOperatorEvent> events,
  num Function(T turn) startedAt,
) {
  final pending = [...events]..sort((a, b) => a.at.compareTo(b.at));
  final segments = <OverviewSegment<T>>[];
  var index = 0;
  for (final turn in turns) {
    final before = <AgentOperatorEvent>[];
    while (index < pending.length && pending[index].at < startedAt(turn)) {
      before.add(pending[index++]);
    }
    if (before.isNotEmpty) segments.add(EventsSegment<T>(before));
    final last = segments.lastOrNull;
    if (last is TurnsSegment<T>) {
      last.turns.add(turn);
    } else {
      segments.add(TurnsSegment<T>([turn]));
    }
  }
  return (segments: segments, after: pending.sublist(index));
}

Future<List<AgentOperatorEvent>?> loadOperatorEvents(
  WorkspaceController w,
  String agentId, {
  num? since,
}) async {
  try {
    final result = await w.query(
      '/agents/$agentId/operator-events',
      query: since == null ? null : {'since': '${since.toInt()}'},
    );
    return AgentOperatorEvent.parsePage(result);
  } catch (_) {
    return null;
  }
}

class _EventLine extends StatelessWidget {
  const _EventLine({required this.controller, required this.event});
  final WorkspaceController controller;
  final AgentOperatorEvent event;

  @override
  Widget build(BuildContext context) {
    final line = RaftSystemMessage(
      key: ValueKey('activity-overview-operator-event-${event.id}'),
      timestamp: agentTimeFormatter(context, controller).clock(event.at),
      content: operatorEventText(context, event),
    );
    return event.system ? Opacity(opacity: .6, child: line) : line;
  }
}

class OperatorEventLines extends StatefulWidget {
  const OperatorEventLines({
    super.key,
    required this.controller,
    required this.events,
  });
  final WorkspaceController controller;
  final List<AgentOperatorEvent> events;

  @override
  State<OperatorEventLines> createState() => _OperatorEventLinesState();
}

class _OperatorEventLinesState extends State<OperatorEventLines> {
  bool expanded = false;

  @override
  Widget build(BuildContext context) {
    final events = widget.events;
    if (events.isEmpty) return const SizedBox.shrink();
    final lines = [
      for (final e in events)
        _EventLine(controller: widget.controller, event: e),
    ];
    if (events.length < operatorEventsFoldAt) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: lines,
      );
    }
    return RaftSystemMessageGroup(
      key: const ValueKey('activity-overview-operator-events-folded'),
      toggleKey: const ValueKey('activity-overview-operator-events-toggle'),
      summary: raftFormat(context, '{count} actions · latest: {latest}', {
        'count': events.length,
        'latest': operatorEventText(context, events.last),
      }),
      expanded: expanded,
      onToggle: () => setState(() => expanded = !expanded),
      children: lines,
    );
  }
}
