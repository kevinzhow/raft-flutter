import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/agent_typing_store.dart';
import '../data/failed_turn_store.dart';
import '../data/personal_presentation.dart';
import '../data/raft_location.dart' show RaftProfileKind;
import '../data/workspace_controller.dart';
import 'chat_agent_presentation.dart';
import 'failed_turn_listener.dart';
import 'failed_turn_host.dart';
import 'failed_turn_flags.dart';
import 'conversation_worker_state.dart';
import 'sender_avatar_projection.dart';
import 'worker_conversation_line.dart';
import 'working_agents.dart';

/// Web `formatAgentTypingSentence` (`typing`): "Niko is typing…", "Niko and
/// Kirby are typing…", "Niko, Kirby and Tenny are typing…", "Niko, Kirby and 3
/// other agents are typing…". Empty for nobody.
String agentTypingSentence(BuildContext context, List<String> names) {
  final others = names.length - 2;
  final (key, values) = switch (names) {
    [] => ('', const <String, Object>{}),
    [final first] => ('{first} is typing…', {'first': first}),
    [final first, final second] => (
      '{first} and {second} are typing…',
      {'first': first, 'second': second},
    ),
    [final first, final second, final third] => (
      '{first}, {second} and {third} are typing…',
      {'first': first, 'second': second, 'third': third},
    ),
    [final first, final second, ...] => (
      others == 1
          ? '{first}, {second} and {others} other agent are typing…'
          : '{first}, {second} and {others} other agents are typing…',
      {
        'first': first,
        'second': second,
        // Web zh-cn counts every agent ("等 5 个 Agent"), en the others.
        'others': Localizations.localeOf(context).languageCode == 'zh'
            ? names.length
            : others,
      },
    ),
  };
  return key.isEmpty ? '' : raftFormat(context, key, values);
}

/// The typing agents of one conversation as the line draws them: named and
/// drawn from the server's agent directory, in the order they started. Empty
/// while the personal "Live agent activity" setting is off.
List<RaftWorkingAgent> typingAgents(
  BuildContext context,
  WorkspaceController w,
  String? channelId,
  String? parentMessageId,
) {
  final presentation = PersonalPresentationScope.maybeOf(context);
  if (presentation != null && !presentation.value.liveActivity) {
    return const [];
  }
  final ids = AgentTypingStore.of(w.client)
      .typingAgentIds(channelId, parentMessageId);
  if (ids.isEmpty) return const [];
  final directory = w.services.entityDirectory.authorAgents;
  final fallback = raftText(context, 'Agent');
  return [
    for (final id in ids)
      () {
        final agent = directory.firstWhere(
          (a) => a['id'] == id,
          orElse: () => const <String, dynamic>{},
        );
        final shown = '${agent['displayName'] ?? ''}';
        final name = shown.isNotEmpty ? shown : '${agent['name'] ?? ''}';
        final avatar = projectSenderAvatar(
          origin: w.client.origin,
          senderId: id,
          senderType: 'agent',
          agents: agent.isEmpty ? const [] : [agent],
          members: const [],
        );
        return RaftWorkingAgent(
          id: id,
          name: name.isEmpty ? fallback : name,
          text: '',
          avatar: RaftAvatarContent(
            name: name.isEmpty ? fallback : name,
            kind: RaftAvatarContentKind.agent,
            uploadedUrl: avatar.uploadedUrl,
            pixelKey: avatar.pixelKey,
          ),
        );
      }(),
  ];
}

/// Rebuilds [builder] when who types into [scope] changes (or, while someone
/// does, the agent directory). Listening is what keeps the store reading the
/// events; rows whose conversation nobody types into never rebuild.
class AgentTypingListener extends StatefulWidget {
  const AgentTypingListener({
    super.key,
    required this.controller,
    required this.scope,
    required this.builder,
    this.workerLine = false,
  });
  final WorkspaceController controller;

  /// A thread: its Worker line (Worker v1) shows in the same slot.
  final bool workerLine;

  /// The conversation: its channel id and thread root (null: the channel).
  final (String?, String?) Function() scope;
  final WidgetBuilder builder;

  @override
  State<AgentTypingListener> createState() => _AgentTypingListenerState();
}

class _AgentTypingListenerState extends State<AgentTypingListener> {
  late Listenable listened = _listenable();
  late Object shown = _shown();

  Listenable _listenable() => Listenable.merge([
    AgentTypingStore.of(widget.controller.client),
    widget.controller.services.entityDirectory,
    if (widget.workerLine) ConversationWorkerStates.of(widget.controller),
  ]);

  Object _shown() {
    final (channelId, parentId) = widget.scope();
    final ids = AgentTypingStore.of(widget.controller.client)
        .typingAgentIds(channelId, parentId);
    final workers = widget.workerLine
        ? workerLineAgentIds(
            widget.controller,
            workerConversationOf(widget.controller),
            ids.toSet(),
          )
        : const <String>{};
    final failed =
        channelId != null && FailedTurnFlags.of(widget.controller).enabled
        ? FailedTurnStore.of(widget.controller.client)
              .notices((channelId: channelId, parentMessageId: parentId))
        : const [];
    return ids.isEmpty && workers.isEmpty && failed.isEmpty
        ? const <Object>[]
        : [
            ...ids,
            '|',
            ...workers,
            for (final held in failed) held.notice.agentId,
            widget.controller.services.entityDirectory.authorRevision,
          ];
  }

  void changed() {
    final next = _shown();
    if (!mounted || listEquals(next as List, shown as List)) return;
    setState(() => shown = next);
  }

  @override
  void initState() {
    super.initState();
    shown = _shown();
    listened.addListener(changed);
  }

  @override
  void didUpdateWidget(covariant AgentTypingListener oldWidget) {
    super.didUpdateWidget(oldWidget);
    shown = _shown();
    if (oldWidget.controller == widget.controller &&
        oldWidget.workerLine == widget.workerLine) {
      return;
    }
    listened.removeListener(changed);
    listened = _listenable()..addListener(changed);
  }

  @override
  void dispose() {
    listened.removeListener(changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FailedTurnListener(
    controller: widget.controller,
    scope: widget.scope,
    builder: widget.builder,
  );
}

/// What the line shows for one conversation: the faces (the channel's
/// working agents in the order they started, then any typer not among them;
/// in a DM or a thread only the typers), the Working now rows (a typer's
/// reads "Typing…") and the sentence. Empty faces: nothing shows.
typedef AgentTypingLineState = ({
  List<RaftWorkingAgent> faces,
  List<RaftWorkingAgent> rows,
  String sentence,
  bool inChannel,
});

(String?, String?) _scopeOf(WorkspaceController w, bool thread) {
  // A task conversation (Web AuthenticatedThreadPanel `typingChannelId`):
  // its agents type into the conversation channel itself, with no root
  // message (server agentTypingTaskTarget).
  if (thread && w.threadIdentity?.taskId != null) {
    return (w.threadChannelId, null);
  }
  final parent = thread ? w.presentedThreadParent : null;
  if (thread && parent == null) return (null, null);
  return (parent?.channelId ?? w.channel?.id, parent?.id);
}

/// Builds [builder] with the channel's working agents (Web
/// `workingAgentIdKey`): only in a channel itself, not a DM or a thread, and
/// only while Live agent activity is on; null elsewhere.
Widget _withChannelWork(
  BuildContext context,
  WorkspaceController w,
  bool thread,
  Widget Function(BuildContext, List<RaftWorkingAgent>?) builder,
) {
  final channel = w.channel;
  final activities = ChatAgentPresentation.shownFor(w);
  final presentation = PersonalPresentationScope.maybeOf(context);
  if (thread ||
      channel == null ||
      channel.type != 'channel' ||
      activities == null ||
      presentation == null) {
    return builder(context, null);
  }
  return NativeChannelWorkingAgents(
    controller: w,
    channelId: channel.id,
    activities: activities,
    presentation: presentation,
    builder: builder,
  );
}

AgentTypingLineState agentTypingLineState(
  BuildContext context,
  WorkspaceController w,
  bool thread,
  List<RaftWorkingAgent>? working,
) {
  final (channelId, parentId) = _scopeOf(w, thread);
  final typing = typingAgents(context, w, channelId, parentId);
  final typingSentence = agentTypingSentence(context, [
    for (final agent in typing) agent.name,
  ]);
  if (working == null) {
    return (
      faces: typing,
      rows: typing,
      sentence: typingSentence,
      inChannel: false,
    );
  }
  final typingIds = {for (final agent in typing) agent.id};
  final workingIds = {for (final agent in working) agent.id};
  final faces = [
    ...working,
    for (final agent in typing)
      if (!workingIds.contains(agent.id)) agent,
  ];
  final typingRow = raftText(context, 'Typing…');
  final others = working.where((a) => !typingIds.contains(a.id)).length;
  final sentence = typing.isNotEmpty && others == 0
      ? typingSentence
      : typing.isEmpty
      ? raftFormat(
          context,
          faces.length == 1
              ? '{count} agent working here'
              : '{count} agents working here',
          {'count': faces.length},
        )
      : raftFormat(
          context,
          others == 1
              ? '{typing} · {others} other working'
              : '{typing} · {others} others working',
          {'typing': typingSentence, 'others': others},
        );
  return (
    faces: faces,
    rows: [
      for (final agent in faces)
        typingIds.contains(agent.id)
            ? RaftWorkingAgent(
                id: agent.id,
                name: agent.name,
                text: typingRow,
                avatar: agent.avatar,
              )
            : agent,
    ],
    sentence: sentence,
    inChannel: true,
  );
}

Widget? _failedTrailing(
  BuildContext context,
  WorkspaceController w,
  AgentTypingLineState state,
) {
  if (state.faces.isEmpty) return null;
  if (!state.inChannel) {
    return Text(
      state.sentence,
      style: RaftTokens.of(context)
          .scale(RaftTypeScale.footnote, color: RaftTokens.of(context).muted),
    );
  }
  return RaftWorkingSummary(
    inline: true,
    agents: state.rows,
    sentence: state.sentence,
    onOpenAgent: (id) => w.openProfile(RaftProfileKind.agent, id),
  );
}

/// Builds [builder] with whether the line shows for this conversation.
Widget _whileShown(
  BuildContext context,
  WorkspaceController w,
  bool thread,
  Widget Function(BuildContext, bool shown, Widget? reserve) builder,
) => _withChannelWork(context, w, thread, (context, working) {
  final state = agentTypingLineState(context, w, thread, working);
  final reserve = conversationFailedTurnLine(
    context,
    w,
    _scopeOf(w, thread),
    reserve: true,
    working: _failedTrailing(context, w, state),
  );
  return builder(
    context,
    reserve != null ||
        state.faces.isNotEmpty ||
        thread &&
            workerLineAgentIds(w, workerConversationOf(w), {
              for (final agent in state.faces) agent.id,
            }).isNotEmpty,
    reserve,
  );
});

/// The typing line of the conversation this chat view shows: the channel or
/// DM itself, or the open thread (its parent's channel and root message). It
/// floats over the bottom of the list, above the composer; nothing while
/// nobody types (and, in a channel, nobody works here). In a channel it says
/// who works here, typing included, and opens Working now upward.
class AgentTypingLineHost extends StatelessWidget {
  const AgentTypingLineHost({
    super.key,
    required this.controller,
    required this.thread,
    this.fadeAboveComposer = false,
  });
  final WorkspaceController controller;
  final bool thread;
  final bool fadeAboveComposer;

  @override
  Widget build(BuildContext context) => AgentTypingListener(
    controller: controller,
    scope: () => _scopeOf(controller, thread),
    workerLine: thread,
    builder: (context) {
      final (channelId, _) = _scopeOf(controller, thread);
      final workerTarget = thread ? workerConversationOf(controller) : null;
      if (channelId == null && workerTarget == null) {
        return const SizedBox.shrink();
      }
      return _withChannelWork(context, controller, thread, (context, working) {
        final state = agentTypingLineState(
          context,
          controller,
          thread,
          working,
        );
        final failed = conversationFailedTurnLine(
          context,
          controller,
          _scopeOf(controller, thread),
          working: _failedTrailing(context, controller, state),
        );
        if (failed != null) {
          return RaftTapSlopHost(
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (fadeAboveComposer)
                  const RaftMessageListEndFade(aboveComposer: true),
                if (workerTarget != null)
                  Align(
                    alignment: Alignment.bottomLeft,
                    child: WorkerConversationLine(
                      controller: controller,
                      target: workerTarget,
                      typingAgentIds: {for (final a in state.faces) a.id},
                      hidden: true,
                    ),
                  ),
                Align(alignment: Alignment.bottomLeft, child: failed),
              ],
            ),
          );
        }
        // Out of a channel, and in one while nobody works there: the typing
        // line itself (it shows nothing while nobody types).
        final showsWorkingSummary = state.faces.isNotEmpty && state.inChannel;
        final line = showsWorkingSummary
            ? Align(
                alignment: Alignment.bottomLeft,
                child: SizedBox(
                  key: const Key('agent-typing-line'),
                  height: raftAgentTypingLineHeight,
                  child: RaftWorkingSummary(
                    agents: state.rows,
                    sentence: state.sentence,
                    onOpenAgent: (id) =>
                        controller.openProfile(RaftProfileKind.agent, id),
                  ),
                ),
              )
            : Align(
                alignment: Alignment.bottomCenter,
                child: IgnorePointer(
                  child: RaftAgentTypingLine(
                    agents: state.faces,
                    sentence: state.sentence,
                  ),
                ),
              );
        final typingIds = {for (final agent in state.faces) agent.id};
        // A thread's Worker line (Worker v1) has the slot while nobody types
        // there; it keeps reading and listening while hidden.
        final shown =
            state.faces.isNotEmpty ||
            workerLineAgentIds(controller, workerTarget, typingIds).isNotEmpty;
        final slot = workerTarget == null
            ? line
            : Stack(
                fit: StackFit.expand,
                children: [
                  line,
                  Align(
                    alignment: Alignment.bottomLeft,
                    child: WorkerConversationLine(
                      controller: controller,
                      target: workerTarget,
                      typingAgentIds: typingIds,
                      hidden: state.faces.isNotEmpty,
                    ),
                  ),
                ],
              );
        if (!fadeAboveComposer) return slot;
        return Stack(
          fit: StackFit.expand,
          children: [
            RaftMessageListEndFade(
              aboveComposer: true,
              solidTail: shown ? raftAgentTypingLineHeight : 0,
            ),
            slot,
          ],
        );
      });
    },
  );
}

/// The list's extra end while the typing line shows (Web
/// AgentTypingListEnd): the last message stays whole above the line. A reader
/// who follows the bottom stays pinned to it when it appears.
class AgentTypingListEnd extends StatefulWidget {
  const AgentTypingListEnd({
    super.key,
    required this.controller,
    required this.thread,
    required this.aboveComposer,
  });
  final WorkspaceController controller;
  final bool thread;
  final bool aboveComposer;

  @override
  State<AgentTypingListEnd> createState() => _AgentTypingListEndState();
}

class _AgentTypingListEndState extends State<AgentTypingListEnd> {
  @override
  Widget build(BuildContext context) => AgentTypingListener(
    controller: widget.controller,
    scope: () => _scopeOf(widget.controller, widget.thread),
    workerLine: widget.thread,
    builder: (context) => _whileShown(
      context,
      widget.controller,
      widget.thread,
      (context, shown, reserve) {
        if (shown) {
          final position = Scrollable.maybeOf(context)?.position;
          final atEnd =
              position != null &&
              position.hasContentDimensions &&
              position.pixels >= position.maxScrollExtent - 1;
          if (atEnd) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && position.hasContentDimensions) {
                position.jumpTo(position.maxScrollExtent);
              }
            });
          }
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RaftTimelineFooter(aboveComposer: widget.aboveComposer),
            if (reserve != null) ...[
              reserve,
              const SizedBox(
                height: raftAgentTypingListEnd - raftAgentTypingLineHeight,
              ),
            ] else if (shown)
              const SizedBox(height: raftAgentTypingListEnd),
          ],
        );
      },
    ),
  );
}

/// The inner stack of [AgentTypingInset]: the timeline's own stack is the
/// next one up.
const agentTypingInsetKey = ValueKey('agent-typing-inset');

/// Lifts the list's bottom controls (Back to bottom, the unread-thread pill)
/// above the typing line while it shows, so the two never overlap.
class AgentTypingInset extends StatelessWidget {
  const AgentTypingInset({
    super.key,
    required this.controller,
    required this.thread,
    required this.child,
  });
  final WorkspaceController controller;
  final bool thread;

  /// Children positioned in a [Stack].
  final Widget child;

  @override
  Widget build(BuildContext context) => AgentTypingListener(
    controller: controller,
    scope: () => _scopeOf(controller, thread),
    workerLine: thread,
    builder: (context) => _whileShown(
      context,
      controller,
      thread,
      (context, shown, reserve) => Positioned.fill(
        bottom: reserve != null
            ? 0
            : shown
            ? raftAgentTypingLineHeight
            : 0,
        child: Column(
          children: [
            Expanded(
              child: Stack(
                key: agentTypingInsetKey,
                fit: StackFit.expand,
                children: [child],
              ),
            ),
            ?reserve,
          ],
        ),
      ),
    ),
  );
}
