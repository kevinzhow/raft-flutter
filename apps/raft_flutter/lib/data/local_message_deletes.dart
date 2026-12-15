import 'package:raft_client/raft_client.dart';
import 'package:raft_sync/raft_sync.dart';

import 'message_hidden_for_me.dart' show hiddenPlaceholder;

/// What this device shows as deleted before the server has it (#proj-chat:#55
/// and #65; Web localMessageDeletes.ts is this class's source):
///
/// - a delete for everyone waiting for its Undo, or on its way, reads as
///   deleted by its author at once. The store's `deletedAt` is not touched
///   until the server answers: it never goes away once set (raft_sync's sticky
///   facts), and Undo must bring the message back as it was.
/// - a message hidden for me, waiting, on its way or done, leaves the lists as
///   the server's reads do, except a thread root with replies, which keeps the
///   server's placeholder line.
///
/// One per session, in memory only: it hangs off the session's message ledger,
/// which outlives a server switch (Web keeps both) and goes with the session
/// at sign-out (Web `forgetLocalMessageDeletes`).
class LocalMessageDeletes {
  LocalMessageDeletes._();
  static final _owners = Expando<LocalMessageDeletes>('local message deletes');
  static LocalMessageDeletes of(MessageLedger ledger) =>
      _owners[ledger] ??= LocalMessageDeletes._();

  /// Message id -> its conversation and the local time of the confirm (ISO).
  final _forEveryone = <String, ({String channelId, String at})>{};

  /// Message id -> its conversation (null: not known on this device) and
  /// whether a list keeps it as the placeholder (a root with replies).
  final _hidden = <String, ({String? channelId, bool keepsReplies})>{};
  final _changed = <String>{};

  /// One shown copy per stored row version and delete, so a row drawn once is
  /// the same object until the store or the delete changes (rows don't move
  /// frame by frame).
  final _shown = Expando<(Object, RaftMessage)>('locally deleted rows');

  void deleteForEveryone(RaftMessage message, DateTime at) {
    _forEveryone[message.id] = (
      channelId: message.channelId,
      at: at.toUtc().toIso8601String(),
    );
    _changed.add(message.channelId);
  }

  void hide(String messageId, String? channelId, {required bool keepsReplies}) {
    _hidden[messageId] = (channelId: channelId, keepsReplies: keepsReplies);
    if (channelId != null) _changed.add(channelId);
  }

  /// Ends either delete of [messageId] on this device: Undo, a refusal, or the
  /// server's answer now in the store.
  void restore(String messageId) {
    final everyone = _forEveryone.remove(messageId)?.channelId;
    final hidden = _hidden.remove(messageId)?.channelId;
    _changed.addAll([?everyone, ?hidden]);
  }

  /// Conversations whose shown rows changed since the last call.
  Iterable<String> takeChanged() {
    final changed = _changed.toList();
    _changed.clear();
    return changed;
  }

  /// A list's rows as this device shows them; the same list when nothing
  /// applies (Web `applyLocalMessageDeletes`).
  List<RaftMessage> apply(List<RaftMessage> rows) {
    if (_forEveryone.isEmpty && _hidden.isEmpty) return rows;
    List<RaftMessage>? next;
    for (var i = 0; i < rows.length; i++) {
      final row = rows[i], shown = _show(row, list: true);
      if (next == null && identical(shown, row)) continue;
      next ??= rows.sublist(0, i);
      if (shown != null) next.add(shown);
    }
    return next ?? rows;
  }

  /// A row read on its own (the open thread's root): a panel can't leave it
  /// out, so a hidden one is always the placeholder.
  RaftMessage? shown(RaftMessage? message) =>
      message == null ? null : _show(message, list: false);

  RaftMessage? _show(RaftMessage row, {required bool list}) {
    final hidden = _hidden[row.id];
    if (hidden != null && !row.hiddenForMe) {
      if (list && !hidden.keepsReplies) return null;
      return _copy(
        row,
        _hidden,
        () => mergeMessageProjection(
          row.json,
          hiddenPlaceholder(row.id, row.channelId),
        ),
      );
    }
    final everyone = _forEveryone[row.id];
    if (everyone == null || row.retracted) return row;
    return _copy(
      row,
      everyone.at,
      () => {...row.json, 'deletedAt': everyone.at, 'deletedBy': 'author'},
    );
  }

  RaftMessage _copy(
    RaftMessage row,
    Object key,
    Map<String, dynamic> Function() json,
  ) {
    final held = _shown[row];
    if (held != null && identical(held.$1, key)) return held.$2;
    final copy = RaftMessage(json());
    _shown[row] = (key, copy);
    return copy;
  }
}
