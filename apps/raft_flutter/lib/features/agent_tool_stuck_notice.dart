import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import 'icu_message.dart';

const _minuteMs = 60000;

class AgentToolStuck {
  const AgentToolStuck({
    required this.toolName,
    required this.quietSinceMs,
    required this.thresholdMs,
    required this.queuedMessages,
  });

  final String toolName;

  final num quietSinceMs;
  final num thresholdMs;

  final int queuedMessages;

  static AgentToolStuck? parse(Object? raw) {
    if (raw is! Map) return null;
    final tool = raw['toolName'], quiet = raw['quietSinceMs'];
    final threshold = raw['thresholdMs'], queued = raw['queuedMessages'];
    if (tool is! String || tool.isEmpty) return null;
    if (quiet is! num || !quiet.isFinite) return null;
    if (threshold is! num || !threshold.isFinite) return null;
    return AgentToolStuck(
      toolName: tool,
      quietSinceMs: quiet,
      thresholdMs: threshold,
      queuedMessages: queued is num && queued.isFinite && queued > 0
          ? queued.toInt()
          : 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'toolName': toolName,
    'quietSinceMs': quietSinceMs,
    'thresholdMs': thresholdMs,
    'queuedMessages': queuedMessages,
  };

  @override
  bool operator ==(Object other) =>
      other is AgentToolStuck &&
      other.toolName == toolName &&
      other.quietSinceMs == quietSinceMs &&
      other.thresholdMs == thresholdMs &&
      other.queuedMessages == queuedMessages;

  @override
  int get hashCode =>
      Object.hash(toolName, quietSinceMs, thresholdMs, queuedMessages);
}

Map<String, dynamic>? toolStuckCarrier(Object? raw) =>
    AgentToolStuck.parse(raw)?.toJson();

AgentToolStuck? agentRowToolStuck(Map row) =>
    AgentToolStuck.parse(row['toolStuck']);

int toolStuckMinutes(AgentToolStuck stuck, int nowMs) {
  final quietMs = nowMs - stuck.quietSinceMs > stuck.thresholdMs
      ? nowMs - stuck.quietSinceMs
      : stuck.thresholdMs;
  final minutes = (quietMs / _minuteMs).floor();
  return minutes < 1 ? 1 : minutes;
}

AgentToolStuck? visibleToolStuck(
  AgentToolStuck? stuck, {
  required bool isOnline,
  required Object? blocked,
}) => stuck != null && isOnline && blocked == null ? stuck : null;

String agentToolStuckText(
  BuildContext context,
  AgentToolStuck stuck,
  int nowMs,
) => icuText(
  context,
  'Stuck on {tool} · no output for {minutes} min{queued, plural, =0 {} one { · # message waiting} other { · # messages waiting}}',
  {
    'tool': stuck.toolName,
    'minutes': toolStuckMinutes(stuck, nowMs),
    'queued': stuck.queuedMessages,
  },
);

class AgentToolStuckNotice extends StatefulWidget {
  const AgentToolStuckNotice({
    super.key,
    required this.toolStuck,
    this.onStop,
    this.nowMs,
  });

  final AgentToolStuck toolStuck;

  final VoidCallback? onStop;

  final int Function()? nowMs;

  @override
  State<AgentToolStuckNotice> createState() => _AgentToolStuckNoticeState();
}

class _AgentToolStuckNoticeState extends State<AgentToolStuckNotice> {
  RaftForegroundPeriodic? _minute;

  @override
  void initState() {
    super.initState();
    _minute = RaftForegroundPeriodic(const Duration(minutes: 1), () {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _minute?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final now = widget.nowMs?.call() ?? DateTime.now().millisecondsSinceEpoch;
    final text = agentToolStuckText(context, widget.toolStuck, now);
    return LayoutBuilder(
      builder: (context, constraints) => Wrap(
        key: const ValueKey('agent-tool-stuck'),
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: RaftSpace.x2,
        runSpacing: RaftSpace.half,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: constraints.hasBoundedWidth
                  ? constraints.maxWidth
                  : double.infinity,
            ),
            child: RaftTooltip(
              message: raftText(
                context,
                'A command started by this agent has produced no output for a while. New messages wait until it ends or this turn is stopped.',
              ),
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.scale(
                  RaftTypeScale.footnote,
                  color: t.colors['warning-strong'],
                ),
              ),
            ),
          ),
          if (widget.onStop != null)
            RaftTextLink(
              key: const ValueKey('agent-tool-stuck-stop'),
              label: raftText(context, 'Stop current turn'),
              onPressed: widget.onStop,
            ),
        ],
      ),
    );
  }
}
