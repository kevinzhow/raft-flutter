// Worker v1 conversation line (Web 1.45 WorkerConversationLine.tsx): at the
// typing line's spot, in its ink, who handles this conversation through a
// Worker. One agent: its line; several: one line, "2 Workers are handling
// this", with the longest time or the most urgent warning. The line opens a
// popover with one row per agent; a named row opens that agent's page. With
// Live agent activity off the line stays, reduced (no tool).
import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/personal_presentation.dart';
import '../data/raft_location.dart' show RaftProfileKind;
import '../data/workspace_controller.dart';
import 'composer_directory.dart' show cachedChannelRoster, channelRosterChanges;
import 'conversation_worker_state.dart';
import 'sender_avatar_projection.dart';
import 'worker_observability_text.dart';

/// How often the line's times move on.
const _lineTick = Duration(seconds: 15);

/// The agents whose Worker line shows in [target]: a state there, and not
/// typing there (the typing line has the slot for those).
Set<String> workerLineAgentIds(
  WorkspaceController w,
  WorkerConversationTarget? target,
  Set<String> typingAgentIds,
) {
  if (target == null) return const {};
  return {
    for (final held in ConversationWorkerStates.of(w).statesOf(target))
      if (!typingAgentIds.contains(held.state.agentId)) held.state.agentId,
  };
}

RaftWorkingLineTone _tone(WorkerLineTone tone) => switch (tone) {
  WorkerLineTone.normal => RaftWorkingLineTone.normal,
  WorkerLineTone.warningTail => RaftWorkingLineTone.warningTail,
  WorkerLineTone.warningAll => RaftWorkingLineTone.warningAll,
};

class WorkerConversationLine extends StatefulWidget {
  const WorkerConversationLine({
    super.key,
    required this.controller,
    required this.target,
    required this.typingAgentIds,
    this.hidden = false,
  });
  final WorkspaceController controller;
  final WorkerConversationTarget? target;
  final Set<String> typingAgentIds;

  /// Someone types here: the typing line has the slot (still reading and
  /// listening, drawing nothing).
  final bool hidden;

  @override
  State<WorkerConversationLine> createState() => _WorkerConversationLineState();
}

class _WorkerConversationLineState extends State<WorkerConversationLine> {
  late ConversationWorkerStates store;
  late Listenable listened;
  RaftForegroundPeriodic? tick;

  void _listen() {
    store = ConversationWorkerStates.of(widget.controller)..addListener(_sync);
    listened = Listenable.merge([
      store,
      widget.controller.services.entityDirectory,
      channelRosterChanges(widget.controller),
    ]);
  }

  @override
  void initState() {
    super.initState();
    _listen();
    final target = widget.target;
    if (target != null) store.mount(target);
    _sync();
  }

  @override
  void didUpdateWidget(WorkerConversationLine old) {
    super.didUpdateWidget(old);
    if (old.controller == widget.controller && old.target == widget.target) {
      return;
    }
    final before = store;
    before.removeListener(_sync);
    _listen();
    final previous = old.target, next = widget.target;
    if (next != null) store.mount(next);
    if (previous != null) before.unmount(previous);
    _sync();
  }

  @override
  void dispose() {
    tick?.dispose();
    store.removeListener(_sync);
    final target = widget.target;
    if (target != null) store.unmount(target);
    super.dispose();
  }

  /// Moves the times on while the conversation has a Worker state; stops
  /// while it has none (and while the app is not on screen).
  void _sync() {
    final target = widget.target;
    final shown = target != null && store.statesOf(target).isNotEmpty;
    if (!shown) {
      tick?.dispose();
      tick = null;
    } else {
      tick ??= RaftForegroundPeriodic(_lineTick, () {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: listened,
    builder: (context, _) {
      final rows = _rows(context);
      if (widget.hidden || rows.isEmpty) return const SizedBox.shrink();
      String translate(String source, Map<String, Object?> values) =>
          raftFormat(context, source, values);
      final line = rows.length == 1
          ? rows.first.parts
          : combineWorkerLines([
              for (final row in rows) row.parts,
            ], translate: translate);
      return SizedBox(
        key: const Key('worker-conversation-line'),
        height: raftAgentTypingLineHeight,
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: RaftWorkingSummary(
            agents: [for (final row in rows) row.agent],
            sentence: line.who,
            sentenceTail: line.tail,
            tone: _tone(line.tone),
            title: raftText(context, 'Workers handling this conversation'),
            // An agent that can't be named has no row button (`opens`).
            onOpenAgent: (id) =>
                widget.controller.openProfile(RaftProfileKind.agent, id),
          ),
        ),
      );
    },
  );

  List<({RaftWorkingAgent agent, WorkerLineParts parts})> _rows(
    BuildContext context,
  ) {
    final target = widget.target;
    if (target == null) return const [];
    final w = widget.controller;
    final presentation = PersonalPresentationScope.maybeOf(context);
    final reduced = presentation != null && !presentation.value.liveActivity;
    final states = store.statesOf(target);
    if (states.isEmpty) return const [];
    // Web `agentById`: the conversation's channel members (another server's
    // agents in a joint channel too), else this server's agents.
    final roster = {
      for (final row
          in cachedChannelRoster(
                w,
                w.messageDomain.threadParentChannelId ?? target.channelId,
              )?.agents ??
              const <Map<String, dynamic>>[])
        '${row['id']}': row,
    };
    final nowMs = states.fold(
      store.now(),
      (latest, held) => held.receivedAtMs > latest ? held.receivedAtMs : latest,
    );
    String translate(String source, Map<String, Object?> values) =>
        raftFormat(context, source, values);
    return [
      for (final held in states)
        if (!widget.typingAgentIds.contains(held.state.agentId))
          ?() {
            final id = held.state.agentId;
            final agent = roster[id] ?? w.services.entityDirectory.agent(id);
            final handle = agent?['name'] is String && agent!['name'] != ''
                ? agent['name'] as String
                : null;
            final parts = conversationWorkerLine(
              held,
              handle,
              nowMs,
              translate: translate,
              reduced: reduced,
            );
            if (parts == null) return null;
            final shown = '${agent?['displayName'] ?? ''}';
            final name = handle == null
                ? raftText(context, 'A Worker of an agent here')
                : shown.isNotEmpty
                ? shown
                : handle;
            final avatar = projectSenderAvatar(
              origin: w.client.origin,
              senderId: id,
              senderType: 'agent',
              agents: agent == null ? const [] : [agent],
              members: const [],
            );
            return (
              agent: RaftWorkingAgent(
                id: id,
                name: name,
                // Web: the Worker's name in mono after a named agent's, and
                // the row's line in the line's own warning ink; a row that
                // can't be named opens nothing.
                tag: handle == null ? null : held.state.worker,
                text: parts.who,
                textTail: parts.tail,
                tone: _tone(parts.tone),
                opens: handle != null,
                avatar: RaftAvatarContent(
                  name: name,
                  kind: RaftAvatarContentKind.agent,
                  uploadedUrl: avatar.uploadedUrl,
                  pixelKey: avatar.pixelKey,
                ),
              ),
              parts: parts,
            );
          }(),
    ];
  }
}
