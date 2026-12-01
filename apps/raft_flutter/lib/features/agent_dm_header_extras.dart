import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import 'agent_lounge.dart';
import 'agent_metadata_projection.dart';
import 'agent_status_state.dart' show agentBlockedStateOf;
import 'agent_tool_stuck_notice.dart';

AgentToolStuck? dmToolStuck(Map? agent, AgentAmbientDisplay? display) =>
    agent == null || display == null
    ? null
    : visibleToolStuck(
        agentRowToolStuck(agent),
        isOnline: display.activity != 'offline',
        blocked: agentBlockedStateOf(agent['blockedReason']),
      );

class AgentStuckMinuteClock extends StatefulWidget {
  const AgentStuckMinuteClock({
    super.key,
    required this.active,
    required this.builder,
    this.nowMs,
  });

  final bool active;
  final Widget Function(BuildContext context, int nowMs) builder;

  final int Function()? nowMs;

  @override
  State<AgentStuckMinuteClock> createState() => _AgentStuckMinuteClockState();
}

class _AgentStuckMinuteClockState extends State<AgentStuckMinuteClock> {
  RaftForegroundPeriodic? _minute;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(AgentStuckMinuteClock oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    if (!widget.active) {
      _minute?.dispose();
      _minute = null;
    } else {
      _minute ??= RaftForegroundPeriodic(const Duration(minutes: 1), () {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _minute?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(
    context,
    widget.nowMs?.call() ?? DateTime.now().millisecondsSinceEpoch,
  );
}

List<Widget> agentDmLoungeActions(
  BuildContext context,
  WorkspaceController w,
  Map<String, dynamic>? agent,
) {
  if (agent == null || !canOpenAgentLounge(w, agent)) return const [];
  return [
    raftConversationHeaderAction(
      key: const ValueKey('agent-dm-open-lounge'),
      glyph: RaftGlyph.users,
      tooltip: raftText(context, 'Lounge'),
      onPressed: () => openAgentLounge(context, w, '${agent['id']}'),
    ),
  ];
}
