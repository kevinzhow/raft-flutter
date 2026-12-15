import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/message_hidden_for_me.dart' show applyMessageHiddenForMe;
import '../data/message_mutation_apply.dart';
import '../data/source_time_formatter.dart' show sourceTimeNow;
import '../data/workspace_controller.dart';
import '../data/workspace_messages.dart';
import 'download_notices.dart' show downloadNotices;
import 'icu_message.dart';
import 'message_mutation.dart';

// Delete with Undo (#proj-chat:#65). Web's messageDeleteUndo.ts is this
// module's source:
//
// - Confirming a delete changes this device at once (PR2's local deletes) and
//   shows one Undo toast. Nothing is sent meanwhile: Undo only puts the row
//   back here, and nobody else ever saw anything.
// - The toast's own time is the wait (messageDeleteUndoWait). It pauses while
//   the pointer or focus is on it, and the request goes once the toast is gone:
//   its time up, closed, swiped, or pushed out by another toast. Also at once
//   when the app goes to the background, when the workspace that owns the
//   session goes, and as the session ends, before its credentials are
//   cleared.
// - Every waiting delete shares that toast ("Deleted 2 messages"), which starts
//   its time again; its Undo brings them all back. Our own refusal toasts wait
//   until it is gone rather than push it out.
// - The server counts the window when the request arrives, with no grace. A
//   delete for everyone that close to its window's end is sent at once with a
//   plain "Deleted"; one that waits goes on its own messageDeleteSendMargin
//   before its window ends, however long the toast stays.
// - Each delete goes to the server it was made on; its outcome shows only
//   while that server shows and the session is the same.
// - A refusal or failure puts the row back and says why in a toast.
//
// Waiting deletes are in memory only, as on Web: an app killed before the
// toast goes leaves the message as the server has it.

const _deletedMany =
    '{count, plural, one {Deleted # message} other {Deleted # messages}}';
const _windowExpired =
    'Sent more than {minutes, plural, one {# minute} other {# minutes}} ago, '
    "so it can't be deleted";

/// Web's fallback when a message carries no window of its own.
const _defaultWindowMinutes = 2;

class _Waiting {
  _Waiting(this.w, this.message, this.scope, this.serverId, this.notices);

  /// The workspace whose rows it changed.
  final WorkspaceController w;
  final RaftMessage message;
  final MessageDeleteScope scope;

  /// The server it was deleted on (null: none was current); its request
  /// names it.
  final String? serverId;

  /// Where its toasts go: the page it was confirmed on, or the app's root.
  final BuildContext? Function() notices;

  /// A delete for everyone goes on its own before its window ends.
  Timer? deadline;

  /// Its rows, while its workspace is there: a closed task panel's rows are
  /// gone, and the server's `message:updated` brings the outcome to the rest.
  WorkspaceMessages? get rows {
    final m = w.messageDomain;
    return m.context.disposed ? null : m;
  }
}

/// The one Undo toast and the deletes waiting on it, oldest first.
class _UndoToast {
  _UndoToast(this.host);
  final RaftToastController host;
  final items = <String, _Waiting>{};

  /// The current showing: a new count shows the toast again, and only the
  /// current showing's close ends the wait.
  Object? shown;
  RaftToastHandle? handle;
}

/// Where a delete starts: `MessageDeleteUndo.of(w).start(...)`.
///
/// Every workspace on one session shares its deletes (Web has one per
/// session): the main one, a task's panel and a view that borrows a
/// workspace's rows show one Undo toast, and a panel that closes ends none of
/// them. They all go when the workspace that owns the session goes, and as
/// the session ends.
class MessageDeleteUndo {
  MessageDeleteUndo._(this._w);

  static final _ofWorkspace = Expando<MessageDeleteUndo>('message delete undo');

  static MessageDeleteUndo of(WorkspaceController w) {
    // A borrowed view's rows are its source's.
    while (w.presentationSource != null) {
      w = w.presentationSource!;
    }
    final existing = _ofWorkspace[w];
    if (existing != null) return existing;
    final client = w.client;
    if (w.ownsClient) {
      w.services.disposeWithSession(() => _SessionDeletes._of[client]?._end());
    }
    return _ofWorkspace[w] = MessageDeleteUndo._(w);
  }

  final WorkspaceController _w;

  /// Confirmed in the dialog: change this device now, send after the Undo
  /// toast (or at once near the window's end). [context] is the page's.
  void start(
    BuildContext context,
    RaftMessage message,
    MessageDeleteScope scope,
  ) => _SessionDeletes.of(_w.client).start(_w, context, message, scope);
}

/// The deletes of one session waiting for their Undo.
class _SessionDeletes with WidgetsBindingObserver {
  _SessionDeletes._(this._client) {
    WidgetsBinding.instance.addObserver(this);
    _stopSessionEnd = _client.whenSessionEnds(_end);
  }

  static final _of = Expando<_SessionDeletes>('session message deletes');

  static _SessionDeletes of(RaftClient client) =>
      _of[client] ??= _SessionDeletes._(client);

  final RaftClient _client;
  late final void Function() _stopSessionEnd;
  _UndoToast? _undo;
  final _held = <({String? serverId, void Function() open})>[];

  /// Signed out, or the workspace that owns the session is gone: answers
  /// still on their way show nothing.
  bool _ended = false;

  bool _shownHere(_Waiting entry) =>
      !_ended && _client.serverId == entry.serverId;

  void start(
    WorkspaceController w,
    BuildContext context,
    RaftMessage message,
    MessageDeleteScope scope,
  ) {
    if (_ended || _undo?.items.containsKey(message.id) == true) return;
    final now = sourceTimeNow();
    final entry = _Waiting(
      w,
      message,
      scope,
      _client.serverId,
      downloadNotices(context),
    );
    if (scope == MessageDeleteScope.everyone) {
      deleteForEveryoneLocally(w.messageDomain, message, now);
    } else {
      hideForMeLocally(w.messageDomain, message);
    }
    final host = RaftToastHost.maybeOf(context);
    if (host == null || sendsDeleteAtOnce(message, scope, now)) {
      // It can't be undone, and its row's notice says it: no word while the
      // Undo toast shows for the others.
      if (host != null && _undo == null) {
        host.show(
          raftText(context, 'Deleted'),
          tone: RaftToastRecipeTone.info,
          icon: false,
        );
      }
      unawaited(_send(entry));
      return;
    }
    // Another window's toasts can't take this one: those deletes go now.
    if (_undo != null && !identical(_undo!.host, host)) _flushAll();
    final group = _undo ??= _UndoToast(host);
    final until = message.mutableUntil;
    if (scope == MessageDeleteScope.everyone && until != null) {
      entry.deadline = Timer(
        until.difference(now) - messageDeleteSendMargin,
        () => _flush(message.id),
      );
    }
    group.items[message.id] = entry;
    _showUndo(group);
  }

  /// Shows the Undo toast, or shows it again: its title counts what it holds
  /// and its time starts again.
  void _showUndo(_UndoToast group) {
    final c = group.items.values.last.notices();
    if (c == null) return _flushAll();
    final only = group.items.length == 1 ? group.items.values.single : null;
    final title = only == null
        ? icuText(c, _deletedMany, {'count': group.items.length})
        : raftText(
            c,
            only.scope == MessageDeleteScope.everyone
                ? 'Deleted'
                : 'Deleted for you',
          );
    final shown = group.shown = Object();
    group.handle = group.host.show(
      title,
      duration: messageDeleteUndoWait,
      tone: RaftToastRecipeTone.info,
      icon: false,
      actionLabel: raftText(c, 'Undo'),
      onAction: _undoAll,
      onClose: (reason) {
        // Gone (its time is up, closed, swiped, pushed out by another
        // toast): the wait is over.
        if (reason != RaftToastCloseReason.action &&
            identical(group.shown, shown)) {
          _flushAll();
        }
      },
    );
  }

  /// The Undo toast goes; our toasts that waited for it show now, where their
  /// server still shows.
  void _close(_UndoToast group) {
    if (!identical(_undo, group)) return;
    _undo = group.shown = null;
    final handle = group.handle;
    if (_ended) {
      // The workspace may be going while the tree is locked, and the host
      // rebuilds as the toast goes: it goes after this frame.
      WidgetsBinding.instance.addPostFrameCallback((_) => handle?.dismiss());
    } else {
      handle?.dismiss();
    }
    final held = [..._held];
    _held.clear();
    for (final toast in held) {
      if (toast.serverId == _client.serverId) toast.open();
    }
  }

  List<_Waiting> _takeAll() {
    final group = _undo;
    if (group == null) return const [];
    final entries = [...group.items.values];
    group.items.clear();
    for (final entry in entries) {
      entry.deadline?.cancel();
    }
    _close(group);
    return entries;
  }

  /// This one's window is about to end: it goes now, and leaves the count.
  void _flush(String messageId) {
    final group = _undo;
    final entry = group?.items.remove(messageId);
    if (group == null || entry == null) return;
    entry.deadline?.cancel();
    if (group.items.isEmpty) {
      _close(group);
    } else {
      _showUndo(group);
    }
    unawaited(_send(entry));
  }

  void _flushAll({bool leaving = false}) {
    for (final entry in _takeAll()) {
      unawaited(_send(entry, leaving: leaving));
    }
  }

  /// Undo: nothing was sent; the rows come back on this device.
  void _undoAll() {
    for (final entry in _takeAll()) {
      if (entry.rows case final m?) restoreLocalDelete(m, entry.message.id);
    }
  }

  Future<void> _send(_Waiting entry, {bool leaving = false}) async {
    final id = entry.message.id, server = entry.serverId;
    HiddenForMe? hidden;
    ({DateTime deletedAt})? deleted;
    try {
      if (entry.scope == MessageDeleteScope.me) {
        hidden = await _client.hideForMe(
          id,
          serverId: server,
          leaving: leaving,
        );
      } else {
        deleted = await _client.deleteForEveryone(
          id,
          serverId: server,
          leaving: leaving,
        );
      }
    } catch (error) {
      _refused(entry, error);
      return;
    }
    final m = entry.rows;
    if (m == null) return;
    if (hidden != null && _shownHere(entry)) {
      applyMessageHiddenForMe(
        m,
        messageId: id,
        channelId: hidden.channelId,
        hiddenForMe: hidden.hiddenForMe,
      );
      notifyMessageChange(m);
    } else if (deleted != null && _shownHere(entry)) {
      applyDeletedForEveryone(
        m,
        messageId: id,
        channelId: entry.message.channelId,
        deletedAt: deleted.deletedAt,
      );
    } else if (deleted != null && !_ended) {
      // Another server shows: its rows aren't here, and `message:updated`
      // brings the delete when it shows again.
      restoreLocalDelete(m, id);
    }
  }

  /// The row comes back, and a toast says why while its server shows (after
  /// the Undo toast, if that shows).
  void _refused(_Waiting entry, Object error) {
    if (_ended) return;
    if (entry.rows case final m?) restoreLocalDelete(m, entry.message.id);
    if (!_shownHere(entry)) return;
    final refusal = error is MessageMutationException
        ? error.refusal
        : MessageMutationRefusal.unknown;
    final expired =
        entry.scope == MessageDeleteScope.everyone &&
        refusal == MessageMutationRefusal.windowExpired;
    void open() {
      final c = entry.notices();
      final host = c == null ? null : RaftToastHost.maybeOf(c);
      if (c == null || host == null) return;
      host.show(
        expired
            ? icuText(c, _windowExpired, {
                'minutes':
                    mutationWindowMinutes(entry.message) ??
                    _defaultWindowMinutes,
              })
            : raftText(
                c,
                entry.scope == MessageDeleteScope.everyone
                    ? "Couldn't delete the message. Try again."
                    : "Couldn't delete the message for you. Try again.",
              ),
        tone: expired ? RaftToastRecipeTone.warning : RaftToastRecipeTone.error,
      );
    }

    if (_undo == null) {
      open();
    } else {
      _held.add((serverId: entry.serverId, open: open));
    }
  }

  /// The session ends (Web `endMessageDeletesForSignOut`: the client calls
  /// this before it clears the credentials) or the workspace that owns it
  /// goes: everything waiting goes now, with the token of this moment, and
  /// nothing shows after. The next session starts its own.
  void _end() {
    if (_ended) return;
    _held.clear();
    _ended = true;
    if (identical(_of[_client], this)) _of[_client] = null;
    _stopSessionEnd();
    WidgetsBinding.instance.removeObserver(this);
    _flushAll(leaving: true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Web pagehide / visibilitychange: the app may be suspended or killed
    // before the toast goes.
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _flushAll();
    }
  }
}
