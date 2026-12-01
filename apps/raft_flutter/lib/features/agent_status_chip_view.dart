import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/source_time_formatter.dart';
import 'agent_metadata_projection.dart';
import 'agent_status_state.dart';
import 'computer_readiness_copy.dart';

String agentStatusDescriptorText(
  BuildContext context,
  AgentActivityDescriptor d,
) => d.raw ? d.source : raftFormat(context, d.source, d.values);

String? agentPauseRetryTime(
  SourceTimeFormatter formatter,
  int atMs,
  DateTime now,
) {
  if (atMs <= now.millisecondsSinceEpoch) return null;
  final at = DateTime.fromMillisecondsSinceEpoch(atMs);
  return formatter.dayKey(at) == formatter.dayKey(now)
      ? formatter.clock(at)
      : formatter.shortDateTime(at);
}

class AgentStatusChipView extends StatefulWidget {
  const AgentStatusChipView({
    super.key,
    required this.chip,
    this.tooltip,
    this.onRetry,
    this.onChangeModel,
    this.onOpenComputer,
    this.runtimeId,
  });
  final AgentStatusChip chip;

  final String? runtimeId;

  final AgentActivityDescriptor? tooltip;

  final Future<void> Function()? onRetry;
  final VoidCallback? onChangeModel;

  final VoidCallback? onOpenComputer;

  @override
  State<AgentStatusChipView> createState() => _AgentStatusChipViewState();
}

class _AgentStatusChipViewState extends State<AgentStatusChipView> {
  bool _retrying = false;

  Future<void> _retry() async {
    final retry = widget.onRetry;
    if (retry == null || _retrying) return;
    setState(() => _retrying = true);
    try {
      await retry();
    } catch (_) {
      if (mounted) showRaftToast(context, 'Failed to reset agent');
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  Widget _readinessRow(BuildContext context, AgentStatusChip chip, Map r) {
    final copy = formatReadiness(
      context,
      r,
      runtimeId: widget.runtimeId,
      onAgent: true,
    );
    final body = readinessBody(context, copy);
    final scoped = readinessHeading(
      context,
      ReadinessCopy(title: body, detail: '', scope: copy.scope),
    );
    final link = chip.showReadinessDetail ? copy.link : null;
    return RaftAgentStatusRow(
      text: copy.title,
      tooltip: scoped,
      tone: _tone(chip.tone),
      light: _light(chip.light),
      wrap: true,
      onRetry: chip.showRetry && widget.onRetry != null
          ? () => unawaited(_retry())
          : null,
      retrying: _retrying,
      linkLabel: link?.text,
      onLink: link == null
          ? null
          : () => unawaited(
              launchUrl(
                Uri.parse(link.href),
                mode: LaunchMode.externalApplication,
              ),
            ),
      body: chip.showReadinessDetail ? scoped : null,
    );
  }

  static RaftAgentStatusTone _tone(AgentChipTone tone) => switch (tone) {
    AgentChipTone.success => RaftAgentStatusTone.success,
    AgentChipTone.busy => RaftAgentStatusTone.busy,
    AgentChipTone.warning => RaftAgentStatusTone.warning,
    AgentChipTone.muted => RaftAgentStatusTone.muted,
    AgentChipTone.information => RaftAgentStatusTone.information,
  };

  static RaftAgentStatusLight _light(AgentChipLight light) => switch (light) {
    AgentChipLight.online => RaftAgentStatusLight.online,
    AgentChipLight.busy => RaftAgentStatusLight.busy,
    AgentChipLight.error => RaftAgentStatusLight.error,
    AgentChipLight.offline => RaftAgentStatusLight.offline,
    AgentChipLight.external => RaftAgentStatusLight.external,
  };

  @override
  Widget build(BuildContext context) {
    final chip = widget.chip;
    final readiness = chip.readiness;
    if (readiness != null) return _readinessRow(context, chip, readiness);
    final text = agentStatusDescriptorText(context, chip.text);
    return RaftAgentStatusRow(
      text: text,
      tooltip: widget.tooltip == null
          ? null
          : agentStatusDescriptorText(context, widget.tooltip!),
      tone: _tone(chip.tone),
      light: _light(chip.light),
      wrap: chip.wraps,
      onOpenChip: chip.opensComputer ? widget.onOpenComputer : null,
      onRetry: chip.showRetry && widget.onRetry != null
          ? () => unawaited(_retry())
          : null,
      retrying: _retrying,
      onChangeModel: chip.showChangeModel ? widget.onChangeModel : null,
      detail: chip.detail == null
          ? null
          : agentStatusDescriptorText(context, chip.detail!),
    );
  }
}
