import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/source_time_formatter.dart' show sourceTimeNow;
import '../data/workspace_controller.dart';
import 'external_sender.dart' show messageSenderName;
import 'icu_message.dart';
import 'message_delete_undo.dart';
import 'message_mutation.dart';
import 'private_route_guard.dart' show workspaceAuthority;

/// Web DeleteMessageDialog.tsx (#proj-chat:#55, #65; design c, v8+):
///
/// - Your own message within its window ([forEveryone]): "Delete this
///   message?" with a choice, Delete for everyone (chosen first) or Delete for
///   me; the helper text under the choice says what the chosen one does.
/// - Anyone else's message, or yours past its window: only Delete for me, no
///   choice: "Delete this message for you only?".
///
/// The choice is live: when the window closes while the dialog is open,
/// Delete for everyone turns off on the spot, says "Past 2 minutes", and
/// Delete for me is chosen. Focus starts on Cancel, so Enter right after it
/// opens doesn't delete. The red confirm closes the dialog at once; what
/// follows (the row changing, the Undo toast, the request after it) is
/// [MessageDeleteUndo]. [context] is the page's, where its toasts show.
/// The dialog sits on the root navigator, so a confirm after the session,
/// server or conversation changed under it deletes nothing.
Future<void> showMessageDeleteDialog(
  BuildContext context,
  WorkspaceController w,
  RaftMessage message, {
  required bool forEveryone,
}) async {
  var scope = forEveryone ? MessageDeleteScope.everyone : MessageDeleteScope.me;
  final authority = workspaceAuthority(w);
  final confirmed = await RaftConfirmDialog.show(
    context,
    RaftConfirmDialog(
      surfaceKey: ValueKey('message-delete-dialog-${message.id}'),
      title: raftText(
        context,
        forEveryone
            ? 'Delete this message?'
            : 'Delete this message for you only?',
      ),
      message: forEveryone
          ? null
          : "Others still see it, and agents aren't affected.",
      content: forEveryone
          ? _ScopeChoice(
              message: message,
              senderName: messageSenderName(context, message),
              onChanged: (next) => scope = next,
            )
          : null,
      plainMessage: forEveryone,
      // Web `max-w-md` for the choice, ConfirmDialog's `max-w-sm` otherwise.
      maxWidth: forEveryone ? 448 : 384,
      confirmLabel: raftText(context, 'Delete'),
      cancelLabel: raftText(context, 'Cancel'),
      // Red for both ways: neither can be taken back once its Undo is gone.
      confirmVariant: RaftButtonRecipeVariant.danger,
      confirmKey: ValueKey('message-delete-confirm-${message.id}'),
      initialFocusCancel: true,
    ),
  );
  if (confirmed == true &&
      context.mounted &&
      authority == workspaceAuthority(w)) {
    MessageDeleteUndo.of(w).start(context, message, scope);
  }
}

/// The radio choice and its helper text; reports the effective choice to
/// [onChanged] whenever it changes, the window closing included.
class _ScopeChoice extends StatefulWidget {
  const _ScopeChoice({
    required this.message,
    required this.senderName,
    required this.onChanged,
  });

  final RaftMessage message;
  final String senderName;
  final ValueChanged<MessageDeleteScope> onChanged;

  @override
  State<_ScopeChoice> createState() => _ScopeChoiceState();
}

class _ScopeChoiceState extends State<_ScopeChoice> {
  var _picked = MessageDeleteScope.everyone;
  late bool _closed;
  Timer? _closes;

  /// Once the window closes only "for me" is left, whatever was picked.
  MessageDeleteScope get _scope => _closed ? MessageDeleteScope.me : _picked;

  @override
  void initState() {
    super.initState();
    final until = widget.message.mutableUntil;
    final left = until?.difference(sourceTimeNow());
    _closed = left != null && left <= Duration.zero;
    if (left != null && !_closed) _closes = Timer(left, _windowClosed);
    widget.onChanged(_scope);
  }

  @override
  void dispose() {
    _closes?.cancel();
    super.dispose();
  }

  void _windowClosed() {
    setState(() => _closed = true);
    widget.onChanged(_scope);
  }

  void _pick(MessageDeleteScope next) {
    setState(() => _picked = next);
    widget.onChanged(_scope);
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    TextStyle style(
      RaftTypeStyle scale, {
      required bool off,
      FontWeight? weight,
    }) => t
        .scale(
          scale,
          color: off ? t.ui.foregroundDisabled : t.ui.foreground,
          weight: weight,
        )
        .copyWith(fontFamilyFallback: t.fontFallback);
    final minutes = mutationWindowMinutes(widget.message) ?? 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: RaftSpace.x3,
      children: [
        RaftRadioGroup<MessageDeleteScope>(
          value: _scope,
          onChanged: _pick,
          spacing: 0,
          semanticLabel: raftText(context, 'Delete this message?'),
          children: [
            for (final value in MessageDeleteScope.values)
              () {
                final off = value == MessageDeleteScope.everyone && _closed;
                return RaftRadioGroupItem<MessageDeleteScope>(
                  key: ValueKey('message-delete-scope-${value.name}'),
                  value: value,
                  enabled: !off,
                  // DS Radio rows: 44 tall, the whole row clicks.
                  minHeight: 44,
                  padding: const EdgeInsets.symmetric(vertical: RaftSpace.x2),
                  child: Wrap(
                    spacing: RaftSpace.x3,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        raftText(
                          context,
                          value == MessageDeleteScope.everyone
                              ? 'Delete for everyone'
                              : 'Delete for me',
                        ),
                        style: style(
                          RaftTypeScale.subhead,
                          off: off,
                          weight: FontWeight.w600,
                        ),
                      ),
                      if (off)
                        Text(
                          icuText(
                            context,
                            'Past {minutes, plural, one {# minute} other {# minutes}}',
                            {'minutes': minutes},
                          ),
                          key: const ValueKey(
                            'message-delete-scope-everyone-closed',
                          ),
                          style: style(RaftTypeScale.footnote, off: true),
                        ),
                    ],
                  ),
                );
              }(),
          ],
        ),
        // The same slot for both, so the dialog keeps its shape as the
        // choice changes; read out when it does.
        Semantics(
          liveRegion: true,
          child: RaftDialogDescription.literal(
            _scope == MessageDeleteScope.everyone
                ? raftFormat(
                    context,
                    'Everyone will see “{name} deleted a message” in its place. '
                    'Copies already forwarded, notifications already sent, '
                    "and what agents that read it remember can't be deleted.",
                    {'name': widget.senderName},
                  )
                : raftText(
                    context,
                    "It's removed only on your side. Others still see it, and "
                    "agents aren't affected.",
                  ),
            key: const ValueKey('message-delete-scope-body'),
          ),
        ),
      ],
    );
  }
}
