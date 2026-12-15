// Editing your own message on a phone (#proj-chat:#55, design 2b). Web
// features/composer/ConversationMessageInput.tsx: below 768 wide the edit's
// box takes the conversation composer's place, with an "Editing" bar showing
// the text as it was and × to cancel, while the composer itself stays mounted
// and hidden. Web MessageInput.tsx takes an edit's hand-off: the composer
// gets the focus with the caret after the text. The box is
// MessageInlineEditor; the edit is MessageEditSession.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import 'composer_directory.dart';
import 'message_edit_session.dart';
import 'message_inline_editor.dart';

final _spaces = RegExp(r'\s+');

/// [message] is being edited in place of the composer of [composerScope]:
/// the row it was started from shows it in Web's info-soft fill
/// (MessageItem.tsx `editSession?.surface === "composer"`).
bool editedInComposer(
  WorkspaceController w,
  RaftMessage message,
  String? composerScope,
) {
  final edit = MessageEditSession.of(w).open;
  return edit != null &&
      edit.surface == MessageEditSurface.composer &&
      edit.messageId == message.id &&
      edit.composerScope == composerScope;
}

/// A conversation's own composer ([composer], whose draft scope is [scope]).
/// While a message is edited in its place, the edit's box shows instead and
/// [composer] stays mounted but hidden, so its draft, files, quotes and
/// caret are as they were when the edit ends. The system back gesture
/// cancels the edit, as × does. [handle] is [composer]'s: an edit that hands
/// its text here leaves the caret after it.
class ConversationComposer extends StatefulWidget {
  const ConversationComposer({
    super.key,
    required this.controller,
    required this.scope,
    required this.suggestions,
    required this.handle,
    required this.composer,
  });

  final WorkspaceController controller;
  final String? scope;
  final ComposerDirectory suggestions;
  final RaftComposerHandle handle;
  final Widget composer;

  @override
  State<ConversationComposer> createState() => _ConversationComposerState();
}

class _ConversationComposerState extends State<ConversationComposer> {
  late MessageEditSession session;
  StreamSubscription<String>? handoffs;

  @override
  void initState() {
    super.initState();
    listen();
  }

  @override
  void didUpdateWidget(ConversationComposer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(MessageEditSession.of(widget.controller), session)) {
      stop();
      listen();
    }
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }

  void listen() {
    session = MessageEditSession.of(widget.controller)..addListener(changed);
    handoffs = session.handoffs.listen(handedOff);
  }

  void stop() {
    session.removeListener(changed);
    unawaited(handoffs?.cancel());
    handoffs = null;
  }

  void changed() {
    if (mounted) setState(() {});
  }

  /// Web MessageInput `takeHandoff`: once the composer shows the merged
  /// draft, it takes the focus with the caret after the text.
  void handedOff(String scope) {
    if (scope != widget.scope) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.handle.focus(toEnd: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final edit = session.open, scope = widget.scope;
    final editing =
        edit != null &&
        scope != null &&
        edit.surface == MessageEditSurface.composer &&
        edit.composerScope == scope;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (editing)
          _ActiveBackDismiss(
            key: ObjectKey(edit),
            onDismiss: edit.cancel,
            child: _ComposerHost(
              child: MessageInlineEditor(
                session: session,
                edit: edit,
                suggestions: widget.suggestions,
                bar: _EditingBar(edit: edit),
              ),
            ),
          ),
        Visibility(
          key: const ValueKey('conversation-composer'),
          visible: !editing,
          maintainState: true,
          child: widget.composer,
        ),
      ],
    );
  }
}

/// The surface the conversation composer sits on (its normal host), so the
/// compact box that takes its place sits where it did.
class _ComposerHost extends StatelessWidget {
  const _ComposerHost({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final recipe = RaftComposerRecipe(
      RaftTokens.of(context),
      desktop:
          MediaQuery.sizeOf(context).width >=
          RaftLayoutMetrics.desktopBreakpoint,
      bottomSafeInset: raftBottomInset(context),
    );
    // The host above the inset, so the bar's × and the save button keep their
    // whole touch targets at the screen's edge.
    return DecoratedBox(
      decoration: recipe.hostDecoration,
      child: RaftTapSlopHost(
        child: Padding(padding: recipe.hostInset, child: child),
      ),
    );
  }
}

/// System back cancels the edit only while its conversation is the one on
/// screen: an open thread page or another tab over it keeps its own back
/// (ChatView's presentationActive).
class _ActiveBackDismiss extends StatelessWidget {
  const _ActiveBackDismiss({
    super.key,
    required this.onDismiss,
    required this.child,
  });

  final VoidCallback onDismiss;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final active =
        Visibility.of(context) && TickerMode.valuesOf(context).enabled;
    return RaftBackDismiss(enabled: active, onDismiss: onDismiss, child: child);
  }
}

/// "Editing", the text as it was on one line, and × to cancel
/// (ConversationMessageInput.tsx:35-50).
class _EditingBar extends StatelessWidget {
  const _EditingBar({required this.edit});

  final MessageEdit edit;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final caption = t.typeSlot('caption');
    return Padding(
      key: const ValueKey('message-edit-bar'),
      padding: const EdgeInsetsDirectional.only(start: RaftSpace.x1),
      child: Row(
        children: [
          const RaftIcon(RaftGlyph.pencil, size: 16),
          const SizedBox(width: RaftSpace.x2),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  raftText(context, 'Editing'),
                  style: t.scale(caption, weight: FontWeight.w600),
                ),
                // CSS `truncate`: one line, its breaks read as spaces.
                Text(
                  edit.openedText.replaceAll(_spaces, ' '),
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: t.scale(caption),
                ),
              ],
            ),
          ),
          const SizedBox(width: RaftSpace.x2),
          RaftComposerAction(
            key: const ValueKey('message-edit-cancel'),
            glyph: RaftGlyph.x,
            tooltip: 'Cancel edit',
            onPressed: edit.cancel,
          ),
        ],
      ),
    );
  }
}
