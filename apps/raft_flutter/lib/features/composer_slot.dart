import 'package:flutter/widgets.dart';

import 'package:raft_ui/raft_ui.dart'
    show RaftComposerDictation, RaftComposerHandle;

import '../data/source_time_formatter.dart';
import '../data/workspace_controller.dart';
import 'channel_footer_states.dart';
import 'channel_footer_widgets.dart' show threadParentTakesReplies;
import 'composer_voice_dictation.dart';
import 'notification_activation_banner.dart';
import 'search_composer_handoff.dart';

// Use the same posting authority as the visible composer. A first reply
// already has a draft owner, even before the server assigns a thread ID.
bool _writable(WorkspaceController w, bool thread) {
  final channel = thread ? w.messageDomain.threadSourceChannel : w.channel;
  if (channel == null ||
      channel.archived ||
      channel.json['readOnlyReason'] != null ||
      w.conversationPausedFor(thread: thread) ||
      w.sharedBlocked(thread: thread)) {
    return false;
  }
  return thread
      ? threadParentTakesReplies(channel) == true &&
            !externalFreezeActive(channel.json, sourceTimeNow())
      : channelFooterKind(w, sourceTimeNow()) == ChannelFooterKind.composer;
}

/// Keeps a conversation's composer alive when the window crosses the phone /
/// desktop breakpoint.
///
/// Below the breakpoint the chat is a page of the phone navigator; above it
/// the same chat sits in the desktop workspace. They are different widget
/// trees, so the chat view (and the composer inside it) is rebuilt from
/// nothing. A composer with its expanded editor open would lose its
/// controller, caret, focus and route.
///
/// This wrapper gives the composer a [GlobalKey] shared by every chat view of
/// the same conversation, so the framework moves the composer's element (and
/// State) into the new tree in the same frame. A GlobalKey must be unique, and
/// a conversation can be built twice at once (the phone keeps the channel
/// page alive under its thread page), so only one wrapper holds the key at a
/// time; the others build their composer plain. A wrapper lets go of the key
/// when it is deactivated, which happens before the replacement tree is built.
class ComposerSlot extends StatefulWidget {
  const ComposerSlot({
    super.key,
    required this.controller,
    required this.thread,
    this.inputs,
    this.handoff,
    required this.builder,
  });
  final WorkspaceController controller;
  final bool thread;
  final Object? inputs;

  /// Focuses this composer when a search result hands off to it. The target
  /// is rebuilt with the slot every time, outside the cached composer, so it
  /// retries as the composer becomes the current one.
  final ({RaftComposerHandle handle, bool Function() active})? handoff;

  /// Builds the composer. It runs again when the conversation's draft changes
  /// (the composer follows drafts that arrive from elsewhere).
  final ComposerVoiceBuilder builder;

  @override
  State<ComposerSlot> createState() => _ComposerSlotState();
}

class _SlotRegistry {
  final keys = <String, GlobalKey>{};
  final holders = <String, State>{};
}

final _registries = Expando<_SlotRegistry>('composer slots');

class _ComposerSlotState extends State<ComposerSlot> {
  late final _SlotRegistry registry = _registries[widget.controller] ??=
      _SlotRegistry();
  String? slot;
  Widget? _draftBuilder;
  Object? _draftInputs;

  @override
  void initState() {
    super.initState();
    // The channel (or thread channel) the composer writes to. The key is chosen
    // when the slot mounts and does not follow a later channel change.
    final id = widget.thread
        ? widget.controller.threadChannelId
        : widget.controller.channel?.id;
    if (id == null) return;
    final name = '${widget.thread ? 'thread' : 'main'}:$id';
    if (registry.holders.containsKey(name)) return;
    registry.holders[name] = this;
    slot = name;
  }

  void _release() {
    final name = slot;
    if (name != null && identical(registry.holders[name], this)) {
      registry.holders.remove(name);
    }
  }

  @override
  void deactivate() {
    _release();
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    final name = slot;
    if (name == null) return;
    // Someone else took the key while this subtree was out of the tree: build
    // plain rather than share a GlobalKey.
    if (registry.holders.containsKey(name)) {
      slot = null;
    } else {
      registry.holders[name] = this;
    }
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.controller;
    final thread = widget.thread;
    final listenable = w.draftChanges(thread: thread);
    final channel = w.channel;
    final source = w.messageDomain.threadSourceChannel;
    final inputs = (
      listenable,
      widget.inputs,
      w.section,
      w.client.restoredOffline,
      channel?.id,
      channel?.type,
      channel?.archived,
      channel?.json['readOnlyReason'],
      w.messageDomain.threadParentMessageId,
      source?.joined,
      source?.archived,
      w.conversationPausedFor(thread: thread),
      w.sharedBlocked(thread: thread),
      !thread && w.can('viewChannel', resource: channel),
      thread ? w.threadChannelId : null,
      ComposerVoiceDictation.supports(w) && _writable(w, thread),
    );
    if (widget.inputs == null || inputs != _draftInputs) {
      _draftInputs = inputs;
      _draftBuilder = ValueListenableBuilder<int>(
        valueListenable: listenable,
        builder: (context, _, _) {
          Widget buildComposer(
            BuildContext context,
            RaftComposerDictation? voice,
          ) => NotificationActivationComposer(
            controller: widget.controller,
            thread: widget.thread,
            child: RepaintBoundary(child: widget.builder(context, voice)),
          );
          final handoff = widget.handoff;
          final workspace = widget.controller;
          final thread = widget.thread;
          final scope = workspace.draftScope(thread: thread);
          final id = thread ? workspace.threadChannelId : workspace.channel?.id;
          final composer =
              handoff != null &&
                  scope != null &&
                  ComposerVoiceDictation.supports(workspace)
              ? ComposerVoiceDictation(
                  key: ValueKey((
                    workspace,
                    scope,
                    workspace.client.authenticationGeneration,
                    workspace.client.generation,
                  )),
                  workspace: workspace,
                  channelId: id,
                  handle: handoff.handle,
                  active: () =>
                      handoff.active() &&
                      scope == workspace.draftScope(thread: thread) &&
                      id ==
                          (thread
                              ? workspace.threadChannelId
                              : workspace.channel?.id) &&
                      _writable(workspace, thread),
                  builder: buildComposer,
                )
              : buildComposer(context, null);
          final name = slot;
          if (name == null) return composer;
          return KeyedSubtree(
            key: registry.keys[name] ??= GlobalKey(
              debugLabel: 'composer:$name',
            ),
            child: composer,
          );
        },
      );
    }
    final handoff = widget.handoff;
    if (handoff == null) return _draftBuilder!;
    // Rebuilt with the slot every time, outside the cached composer.
    return SearchComposerHandoffTarget(
      controller: w,
      channelId: thread ? w.threadChannelId : channel?.id,
      handle: handoff.handle,
      active: handoff.active,
      child: _draftBuilder!,
    );
  }
}
