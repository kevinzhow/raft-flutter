import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/agent_typing_store.dart';
import '../data/personal_presentation.dart';
import '../data/raft_location.dart' show RaftProfileKind;
import '../data/workspace_controller.dart';
import 'chat_agent_presentation.dart';
import 'sender_avatar_projection.dart';
import 'working_agents.dart';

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
        'others': Localizations.localeOf(context).languageCode == 'zh'
            ? names.length
            : others,
      },
    ),
  };
  return key.isEmpty ? '' : raftFormat(context, key, values);
}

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

class AgentTypingListener extends StatefulWidget {
  const AgentTypingListener({
    super.key,
    required this.controller,
    required this.scope,
    required this.builder,
  });
  final WorkspaceController controller;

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
  ]);

  Object _shown() {
    final (channelId, parentId) = widget.scope();
    final ids = AgentTypingStore.of(widget.controller.client)
        .typingAgentIds(channelId, parentId);
    return ids.isEmpty
        ? const <Object>[]
        : [...ids, widget.controller.services.entityDirectory.authorRevision];
  }

  void changed() {
    final next = _shown();
    if (!mounted || listEquals(next as List, shown as List)) return;
    setState(() => shown = next);
  }

  @override
  void initState() {
    super.initState();
    listened.addListener(changed);
  }

  @override
  void didUpdateWidget(covariant AgentTypingListener oldWidget) {
    super.didUpdateWidget(oldWidget);
    shown = _shown();
    if (oldWidget.controller == widget.controller) return;
    listened.removeListener(changed);
    listened = _listenable()..addListener(changed);
  }

  @override
  void dispose() {
    listened.removeListener(changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}

typedef AgentTypingLineState = ({
  List<RaftWorkingAgent> faces,
  List<RaftWorkingAgent> rows,
  String sentence,
  bool inChannel,
});

(String?, String?) _scopeOf(WorkspaceController w, bool thread) {
  final parent = thread ? w.presentedThreadParent : null;
  if (thread && parent == null) return (null, null);
  return (parent?.channelId ?? w.channel?.id, parent?.id);
}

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

Widget _whileShown(
  BuildContext context,
  WorkspaceController w,
  bool thread,
  Widget Function(BuildContext, bool shown) builder,
) => _withChannelWork(
  context,
  w,
  thread,
  (context, working) => builder(
    context,
    agentTypingLineState(context, w, thread, working).faces.isNotEmpty,
  ),
);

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
    builder: (context) {
      final (channelId, _) = _scopeOf(controller, thread);
      if (channelId == null) return const SizedBox.shrink();
      return _withChannelWork(context, controller, thread, (context, working) {
        final state = agentTypingLineState(
          context,
          controller,
          thread,
          working,
        );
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
        if (!fadeAboveComposer) return line;
        return Stack(
          fit: StackFit.expand,
          children: [
            RaftMessageListEndFade(
              aboveComposer: true,
              solidTail: state.faces.isEmpty ? 0 : raftAgentTypingLineHeight,
            ),
            line,
          ],
        );
      });
    },
  );
}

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
  bool was = false;

  @override
  Widget build(BuildContext context) => AgentTypingListener(
    controller: widget.controller,
    scope: () => _scopeOf(widget.controller, widget.thread),
    builder: (context) => _whileShown(
      context,
      widget.controller,
      widget.thread,
      (context, shown) {
        if (shown && !was) {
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
        was = shown;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RaftTimelineFooter(aboveComposer: widget.aboveComposer),
            if (shown) const SizedBox(height: raftAgentTypingListEnd),
          ],
        );
      },
    ),
  );
}

const agentTypingInsetKey = ValueKey('agent-typing-inset');

class AgentTypingInset extends StatelessWidget {
  const AgentTypingInset({
    super.key,
    required this.controller,
    required this.thread,
    required this.child,
  });
  final WorkspaceController controller;
  final bool thread;

  final Widget child;

  @override
  Widget build(BuildContext context) => AgentTypingListener(
    controller: controller,
    scope: () => _scopeOf(controller, thread),
    builder: (context) => _whileShown(
      context,
      controller,
      thread,
      (context, shown) => Positioned.fill(
        bottom: shown ? raftAgentTypingLineHeight : 0,
        child: Stack(
          key: agentTypingInsetKey,
          fit: StackFit.expand,
          children: [child],
        ),
      ),
    ),
  );
}
