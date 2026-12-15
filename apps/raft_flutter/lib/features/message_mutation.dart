import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/feature_flag_client_facts.dart';
import '../data/workspace_controller.dart';
import 'delegated_message.dart' show delegatedByOf;
import 'server_rollout_flags.dart';

// Editing and deleting your own message (#proj-chat:#55, behind
// message_edit_delete_v0). Web's messageMutation.ts is this module's source:
// the marks the server puts on a message, and which actions it offers on one.

/// Web `MESSAGE_EDIT_DELETE_FEATURE_FLAG_KEY`, evaluated per server: the
/// marker and its grouping rule appear only where the feature is on.
class MessageEditDeleteFlag extends ServerRolloutFlags {
  MessageEditDeleteFlag._(super.w) : super(includeRoleInAuthority: false) {
    watchWorkspace();
  }

  static final _owners = Expando<MessageEditDeleteFlag>();

  /// The flag of [w]'s presentation (created, and evaluated, on first use).
  static MessageEditDeleteFlag of(WorkspaceController w) =>
      _owners[w] ??= MessageEditDeleteFlag._(w);

  static const key = RaftFeatureFlags.messageEditDelete;

  @override
  List<String> get rolloutKeys => const [key];

  bool get enabled => rolloutValue(key) ?? false;
}

/// Web `opensOwnGroupAfterMutation`: a message that starts its own group once
/// edit/delete is on — an edited one, so "(edited)" follows a visible time,
/// and a deleted one, whose notice keeps the avatar, name and time (design 2b,
/// 2c). A row this reader merely hid is neither (Web `isRetractedMessage`).
bool messageOpensOwnGroupAfterMutation(RaftMessage message) =>
    message.editedAt != null || message.retracted;

/// Whether [w]'s server has edit/delete on. The answer arrives after the
/// first frame, so every cache keyed on how a row is drawn carries it.
bool messageMutationsOn(WorkspaceController w) =>
    MessageEditDeleteFlag.of(w).enabled;

/// Rule 4's predicate (Web `computeMessageGrouping`) while the feature is on
/// for [w]'s server, and nothing while it is off.
bool Function(RaftMessage)? messageGroupOpeners(WorkspaceController w) =>
    messageMutationsOn(w) ? messageOpensOwnGroupAfterMutation : null;

/// Web MessageItem `showEditedMarker`: the words after a message's time and
/// the tooltip they carry, or none — the feature off, a message its author
/// never changed, or a deleted row, whose notice carries no marker.
/// [mediumDateTime] is the reader's own clock (`SourceTimeFormatter`).
({String label, String tooltip})? messageEditedMarker(
  BuildContext context,
  WorkspaceController w,
  RaftMessage message,
  String Function(Object?) mediumDateTime,
) {
  final at = message.editedAt;
  if (at == null ||
      message.deletedPlaceholder ||
      !MessageEditDeleteFlag.of(w).enabled) {
    return null;
  }
  return (
    label: raftText(context, '(edited)'),
    tooltip: raftFormat(context, 'Edited {time}', {'time': mediumDateTime(at)}),
  );
}

/// Web messageDeleteUndo.ts `MessageDeleteScope`: Delete for everyone, or
/// Delete for me.
enum MessageDeleteScope { everyone, me }

/// How long the Undo toast waits before a confirmed delete is sent (Web
/// `MESSAGE_DELETE_UNDO_MS`).
const messageDeleteUndoWait = Duration(seconds: 5);

/// How long before its window closes a waiting delete for everyone is sent
/// anyway, so it reaches the server in time (Web
/// `MESSAGE_DELETE_SEND_MARGIN_MS`).
const messageDeleteSendMargin = Duration(seconds: 3);

/// The server's window in whole minutes, read off the message itself, never
/// a client constant; null without one.
int? mutationWindowMinutes(RaftMessage message) {
  final until = message.mutableUntil, created = message.createdAt;
  if (until == null || created == null) return null;
  final minutes = (until.difference(created).inMilliseconds / 60000).round();
  return minutes > 0 ? minutes : null;
}

/// Web `canDeleteForEveryone`: whether the menu offers Delete (for everyone)
/// on [message] at [now]. The viewer's own chat message (not a card, not a
/// system line, not one their assistant sent for them, which keeps RFC 077's
/// own retract), not deleted, and [now] before its `mutableUntil`. Judged
/// once, when the menu opens; the server's answer when the request arrives is
/// the truth. [now] is this device's clock (there is no server-clock offset):
/// a clock running ahead hides Delete early, one running behind offers it
/// late and the server then refuses.
///
/// A card is told by its `kind` alone, as the server tells it; Web also wants
/// a readable message card, so it offers Delete on a broken one, which the
/// server then refuses.
bool canDeleteForEveryone(RaftMessage message, String? viewerId, DateTime now) {
  if (viewerId == null ||
      viewerId.isEmpty ||
      message.string('senderType') != 'user' ||
      message.senderId != viewerId) {
    return false;
  }
  if (message.string('messageType') == 'system' ||
      message.retracted ||
      delegatedByOf(message) != null ||
      message.json['delegatedByAgentId'] != null) {
    return false;
  }
  if (switch (message.json['actionMetadata']) {
    {'kind': 'action-card' || 'message-card'} => true,
    _ => false,
  }) {
    return false;
  }
  final until = message.mutableUntil;
  return until != null && until.isAfter(now);
}

/// Web `canHideForMe`: Delete for me is offered on any message one can see,
/// at any time, but a system line or one already deleted (its notice has no
/// menu), the placeholder of one this reader hid included.
bool canHideForMe(RaftMessage message) =>
    message.string('messageType') != 'system' && !message.deletedPlaceholder;

/// Web `canEditMessage`: Edit is offered where Delete is, unless this client
/// already knows the message was edited [messageEditLimit] times (a
/// `message:updated` carried its revision; lists don't, and the server
/// refuses the next edit anyway).
bool canEditMessage(RaftMessage message, String? viewerId, DateTime now) {
  final revision = message.bodyRevision;
  if (revision != null && revision > BigInt.from(messageEditLimit)) {
    return false;
  }
  return canDeleteForEveryone(message, viewerId, now);
}

/// Web messageDeleteUndo.ts `sendsDeleteAtOnce`: a delete for everyone
/// confirmed at [now] skips the Undo wait when its window ends before the
/// request would arrive.
bool sendsDeleteAtOnce(
  RaftMessage message,
  MessageDeleteScope scope,
  DateTime now,
) {
  if (scope != MessageDeleteScope.everyone) return false;
  final until = message.mutableUntil;
  if (until == null) return false;
  return until.difference(now) <=
      messageDeleteUndoWait + messageDeleteSendMargin;
}

/// Web MessageItem `showDeleteAction` and `deleteForEveryoneOffered`: the
/// widest delete the message menu offers on [message], judged once, at [now],
/// when the menu opens. Null: no Delete item (the feature off, offline, the
/// conversation not the one presented, or nothing this reader may delete).
/// [MessageDeleteScope.everyone]: the dialog offers the choice;
/// [MessageDeleteScope.me]: only Delete for me.
MessageDeleteScope? messageDeleteOffer(
  WorkspaceController w,
  RaftMessage message, {
  required bool active,
  required DateTime now,
}) {
  if (!active || w.client.restoredOffline || !messageMutationsOn(w)) {
    return null;
  }
  if (canDeleteForEveryone(message, w.client.user?.id, now)) {
    return MessageDeleteScope.everyone;
  }
  return canHideForMe(message) ? MessageDeleteScope.me : null;
}
