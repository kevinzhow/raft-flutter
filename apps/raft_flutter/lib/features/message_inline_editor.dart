// Editing your own message in its row on a desktop (#proj-chat:#55, design
// 2b). Web components/message/InlineMessageEditor.tsx (the box in place of the
// text and the line under it) and the notices of useMessageEditor.tsx (the
// conflict, a save's refusal, the toasts an edit ends with). The edit itself
// is MessageEditSession. On a phone the same box takes the conversation
// composer's place (message_phone_edit.dart).
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import 'composer_directory.dart';
import 'download_notices.dart' show downloadNotices;
import 'icu_message.dart';
import 'message_edit_session.dart';

const _rateLimited =
    "You're editing too fast. Save again in "
    '{seconds, plural, one {# second} other {# seconds}}.';

/// Edit [message] (Web `beginEdit` in MessageItem.tsx) from the row whose
/// conversation composer is [composerScope]: in the row on a desktop, in
/// place of that composer below 768 wide. The edit stays where it opened
/// while it lasts, as Web's does. [context] words the toast the edit may
/// end with.
void startMessageEdit(
  BuildContext context,
  WorkspaceController w,
  RaftMessage message, {
  required String composerScope,
}) {
  final session = MessageEditSession.of(w);
  _EditToasts.of(session).notices = downloadNotices(context);
  session.start(
    context,
    message,
    composerScope: composerScope,
    surface:
        MediaQuery.sizeOf(context).width < RaftLayoutMetrics.desktopBreakpoint
        ? MessageEditSurface.composer
        : MessageEditSurface.inline,
  );
}

/// The box in place of [message]'s text while it is edited in place from
/// the row whose composer is [composerScope] (a thread's parent is also a
/// row of its channel: MessageItem.tsx:3498-3501), else null. A forward's
/// card ([card]) stays under the box: its note is the message's text.
Widget? messageInlineEditor(
  WorkspaceController w,
  RaftMessage message, {
  required String? composerScope,
  required ComposerDirectory suggestions,
  required Widget Function() card,
}) {
  final session = MessageEditSession.of(w), edit = session.open;
  if (edit == null ||
      edit.messageId != message.id ||
      edit.composerScope != composerScope ||
      edit.surface != MessageEditSurface.inline) {
    return null;
  }
  final editor = MessageInlineEditor(
    key: ObjectKey(edit),
    session: session,
    edit: edit,
    suggestions: suggestions,
  );
  return switch (message.json['actionMetadata']) {
    {'kind': 'forwarded-bundle'} => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [editor, card()],
    ),
    _ => editor,
  };
}

/// The toasts of a session's edits that end without keeping their text
/// (useMessageEditor.tsx:126-164, :185-188), worded where the last edit was
/// started.
class _EditToasts {
  _EditToasts(MessageEditSession session) {
    session.toasts.listen(_show);
  }

  static final _bySession = Expando<_EditToasts>('message edit toasts');

  static _EditToasts of(MessageEditSession session) =>
      _bySession[session] ??= _EditToasts(session);

  BuildContext? Function() notices = () => null;

  void _show(MessageEditEnded ended) {
    final c = notices();
    final host = c == null ? null : RaftToastHost.maybeOf(c);
    if (c == null || host == null) return;
    const warning = RaftToastRecipeTone.warning;
    switch (ended) {
      case (toast: MessageEditToast.readOnly, copyText: final text?):
        host.show(
          raftText(c, "You can't post here now, so your edit wasn't saved."),
          tone: warning,
          actionLabel: raftText(c, 'Copy edited text'),
          onAction: () =>
              unawaited(Clipboard.setData(ClipboardData(text: text))),
        );
      case (toast: MessageEditToast.readOnly, copyText: null):
        host.show(raftText(c, "You can't post here now."), tone: warning);
      case (toast: MessageEditToast.unavailable, copyText: _):
        host.show(raftText(c, "This message can't be edited"), tone: warning);
      case (toast: MessageEditToast.openFailed, copyText: _):
        host.show(
          raftText(c, "Couldn't start editing. Try again."),
          tone: RaftToastRecipeTone.error,
        );
    }
  }
}

/// The compact composer on the message's text, Enter (or the send key the
/// person chose) to save and Esc to cancel, with the line that says so; the
/// conflict notice under it when another device changed the message.
///
/// With [bar], the box in place of the conversation composer on a phone
/// (Web ConversationMessageInput.tsx `PhoneMessageEdit`): [bar] rides above
/// its card, the conflict notice above it all, and no line under it.
class MessageInlineEditor extends StatefulWidget {
  const MessageInlineEditor({
    super.key,
    required this.session,
    required this.edit,
    required this.suggestions,
    this.bar,
  });

  final MessageEditSession session;
  final MessageEdit edit;

  /// The conversation's people and channels, for @ and #.
  final ComposerDirectory suggestions;

  /// The phone's "Editing" bar.
  final Widget? bar;

  @override
  State<MessageInlineEditor> createState() => _MessageInlineEditorState();
}

class _MessageInlineEditorState extends State<MessageInlineEditor> {
  final handle = RaftComposerHandle();

  /// Why the last save left the box open (MessageInput's error banner),
  /// until the next save starts.
  String? refusal;

  /// The text the box was last given, at [MessageEdit.seed] [seed].
  late String seeded = edit.text;
  late int seed = edit.seed;

  MessageEdit get edit => widget.edit;

  @override
  void initState() {
    super.initState();
    widget.session.addListener(changed);
  }

  @override
  void didUpdateWidget(MessageInlineEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.session, widget.session)) {
      oldWidget.session.removeListener(changed);
      widget.session.addListener(changed);
    }
  }

  @override
  void dispose() {
    widget.session.removeListener(changed);
    super.dispose();
  }

  void changed() {
    if (!mounted) return;
    setState(() {
      if (edit.seed == seed) return;
      seed = edit.seed;
      seeded = edit.text;
      // Web remounts the box on a new seed (inputKey), which drops its
      // banner: the reason was about text that is no longer in the box.
      refusal = null;
    });
  }

  /// Saves as Enter does: false keeps the box's text, with why above it.
  Future<bool> save(String content) async {
    if (refusal != null) setState(() => refusal = null);
    final kept = await edit.save(content);
    if (kept == null) return true;
    if (mounted) {
      setState(() => refusal = sentence(kept));
      // A mouse save took the focus; give it back so Esc still cancels
      // (MessageInput.tsx:1830).
      handle.focus();
    }
    return false;
  }

  /// The conflict has its notice, and a save not ready yet says nothing.
  String? sentence(MessageEditKept kept) => switch (kept.refusal) {
    MessageEditRefusal.rateLimited => icuText(context, _rateLimited, {
      'seconds': kept.retrySeconds,
    }),
    MessageEditRefusal.failed => raftText(
      context,
      "Couldn't save your edit. Try again.",
    ),
    _ => null,
  };

  Future<void> overwrite() async {
    if (refusal != null) setState(() => refusal = null);
    final kept = await edit.overwrite();
    if (kept == null || !mounted) return;
    // The button that took the focus went with the conflict.
    handle.focus();
    if (sentence(kept) case final words?) {
      RaftToastHost.maybeOf(context)
          ?.show(words, tone: RaftToastRecipeTone.warning);
    }
  }

  KeyEventResult escape(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape) {
      return KeyEventResult.ignored;
    }
    edit.cancel();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final id = edit.messageId, conflict = edit.conflict, bar = widget.bar;
    final t = RaftTokens.of(context);
    final linkStyle = t.scale(t.typeSlot('caption'));
    final style = linkStyle.copyWith(color: t.ui.foregroundMuted);
    final sendKey = RaftComposerSendKeyScope.of(context);
    InlineSpan link(String name, String label, VoidCallback? onPressed) =>
        WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: RaftTextLink(
            key: ValueKey('message-edit-hint-$name-$id'),
            label: label,
            variant: RaftTextLinkVariant.muted,
            scale: null,
            // The caption size only (typeStyle, not textStyle): the link's
            // rest, hover and disabled colours stay its own.
            typeStyle: linkStyle,
            onPressed: onPressed,
          ),
        );
    final conflictNotice = conflict == null
        ? null
        : RaftBanner(
            key: const ValueKey('message-edit-conflict'),
            status: RaftBannerRecipeStatus.warning,
            size: RaftBannerRecipeSize.sm,
            title: 'This message was just edited on another device.',
            actions: [
              RaftButton(
                key: const ValueKey('message-edit-show-current'),
                label: 'See current version',
                uiVariant: RaftButtonVariant.ghost,
                uiSize: RaftButtonSize.md,
                onPressed: () {
                  edit.showCurrent();
                  handle.focus();
                },
              ),
              RaftButton(
                key: const ValueKey('message-edit-overwrite'),
                label: 'Overwrite with mine',
                uiVariant: RaftButtonVariant.outline,
                uiSize: RaftButtonSize.md,
                onPressed: () => unawaited(overwrite()),
              ),
            ],
          );
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: escape,
      child: Padding(
        key: ValueKey(
          bar == null ? 'message-edit-inline-$id' : 'message-edit-composer-$id',
        ),
        padding: bar == null
            ? const EdgeInsets.symmetric(vertical: RaftSpace.x1)
            : EdgeInsets.zero,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // A phone's box keeps Web's notice above it (PhoneMessageEdit).
            if (bar != null && conflictNotice != null) ...[
              conflictNotice,
              const SizedBox(height: RaftSpace.x2),
            ],
            if (refusal case final words?) ...[
              RaftBanner(
                status: RaftBannerRecipeStatus.warning,
                size: RaftBannerRecipeSize.sm,
                description: words,
              ),
              const SizedBox(height: RaftSpace.x2),
            ],
            // The line below names the save key: no "to send" in the box.
            RaftComposerSendKeyScope(
              sendKey: sendKey,
              hintShown: false,
              child: RaftComposer(
                variant: RaftComposerVariant.compact,
                hint: raftText(context, 'Edit message'),
                submitTooltip: raftText(context, 'Save'),
                autofocus: true,
                bottomSafeInset: 0,
                clearOnSubmit: true,
                canSend: edit.canSave,
                initialDraft: seeded,
                draftRevision: seed,
                onDraftChanged: edit.updateText,
                handle: handle,
                accessoryRow: bar,
                loadSuggestions: () => widget.suggestions.suggestions,
                suggestionsChanged: widget.suggestions.suggestionChanges,
                onSuggestionsRequested: widget.suggestions.request,
                onSend: save,
              ),
            ),
            if (bar == null) ...[
              const SizedBox(height: RaftSpace.x1),
              // Its words are clickable for a mouse and leave the focus in
              // the box, as the send button does, so Esc still cancels.
              TextFieldTapRegion(
                child: ExcludeFocus(
                  child: Text.rich(
                    key: ValueKey('message-edit-hint-$id'),
                    TextSpan(
                      children: raftRichText(
                        context,
                        'Esc to <cancel>cancel</cancel> · {saveKey} to '
                        '<save>save</save>',
                        {
                          'cancel': (words) =>
                              link('cancel', words, edit.cancel),
                          'save': (words) => link(
                            'save',
                            words,
                            // As the save button: an empty or composing
                            // draft sends nothing (Web requestSubmit).
                            edit.canSave ? handle.submit : null,
                          ),
                        },
                        values: {
                          'saveKey':
                              sendKey == RaftComposerSendKey.modifiedEnter
                              ? raftModifiedEnterLabel(context)
                              : 'Enter',
                        },
                      ),
                    ),
                    style: style,
                  ),
                ),
              ),
              if (conflictNotice != null) ...[
                const SizedBox(height: RaftSpace.x2),
                conflictNotice,
              ],
            ],
          ],
        ),
      ),
    );
  }
}
