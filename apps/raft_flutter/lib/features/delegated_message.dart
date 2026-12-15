import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

// RFC 077 (Web 1.24 components/message/delegatedMessage.ts): a message a
// person's assistant sent for them ("sent by Friday"). The server puts
// `delegatedBy: { id, name, displayName, avatarUrl, deleted } | null` and
// `deletedAt` (the owner retracted it, else null) on every message row.

/// The assistant that sent a message for its sender.
typedef DelegatedBy = ({
  String id,
  String name,
  String? avatarUrl,
  bool deleted,
});

/// The assistant that sent [message] (a person's message only), or null.
DelegatedBy? delegatedByOf(RaftMessage message) {
  if (message.string('senderType') != 'user') return null;
  return readDelegatedBy(message.json['delegatedBy']);
}

DelegatedBy? readDelegatedBy(Object? value) {
  if (value is! Map) return null;
  final id = value['id'];
  if (id is! String || id.isEmpty) return null;
  final display = value['displayName'];
  final name = display is String && display.trim().isNotEmpty
      ? display
      : value['name'] is String
      ? value['name'] as String
      : '';
  return (
    id: id,
    name: name,
    avatarUrl: value['avatarUrl'] is String
        ? value['avatarUrl'] as String
        : null,
    // No name left to show reads as deleted too, so the words never go blank.
    deleted: value['deleted'] == true || name.isEmpty,
  );
}

/// Grouping key: a delegated message never continues the sender's own run.
String delegatedGroupKey(RaftMessage message) =>
    readDelegatedBy(message.json['delegatedBy'])?.id ?? '';

/// "sent by Friday" after the sender, or "(sent by Friday)" at the end of a
/// continuation; "sent by a deleted assistant" once it is gone.
String? delegatedByLabel(
  BuildContext context,
  RaftMessage message, {
  required bool continuation,
}) {
  final by = delegatedByOf(message);
  if (by == null) return null;
  if (by.deleted) {
    return raftText(
      context,
      continuation
          ? '(sent by a deleted assistant)'
          : 'sent by a deleted assistant',
    );
  }
  return raftFormat(
    context,
    continuation ? '(sent by {name})' : 'sent by {name}',
    {'name': by.name},
  );
}

/// What a deleted or hidden message still shows: its place and time (a deleted
/// one its sender too); none of the words it replaced, and no reactions or
/// attachments (Web MessageItem draws `{...message, content: "", attachments:
/// [], reactions: []}` and sets `actionable` false).
///
/// Emptying the content is what keeps a permalink in those words from
/// resolving to a quoted card under the notice, and the words themselves out
/// of what a screen reader reads; [messageRowText] gives the row the line it
/// shows instead.
RaftMessage withoutDeletedParts(RaftMessage message) =>
    message.deletedPlaceholder
    ? RaftMessage({
        ...message.json,
        'content': '',
        'reactions': const [],
        'attachments': const [],
      })
    : message;

/// The one muted line a row shows in place of its body, for a message whose
/// [RaftMessage.deletedPlaceholder] says it has one (Web messageMutation.ts
/// `formatDeletedNotice`, design 2c; the quote card's line too, 2h).
///
/// A message this reader hid keeps its place only while its thread has replies
/// (#proj-chat:#65); the line says it is gone for them alone. A deleted one is
/// worded by who deleted it: its author (#proj-chat:#55), or the owner who
/// retracted what their assistant sent for them (RFC 077), whose line stays as
/// it was. [senderName] is the row's own author name, named in the line a
/// reader who is not that author sees; each surface resolves it its own way,
/// as Web's timeline and quote card do.
///
/// `deletedBy` decides, as it does in Web, which reads the same field.
/// Server 1.63 fills it on every deleted row (messageService.ts), so its
/// absence means the server predates an author's own delete: every `deletedAt`
/// such a server sets is RFC 077's retraction. Web asks the
/// `message_edit_delete_v0` flag instead of reading that from the row; this
/// client never evaluates the flag and never deletes a message itself, so the
/// row is the only source it has and the one it needs.
String messageDeletedNotice(
  BuildContext context,
  RaftMessage message, {
  required String senderName,
  String? viewerId,
}) {
  assert(message.deletedPlaceholder, 'this message shows its own body');
  if (message.hiddenForMe) {
    return raftText(context, 'You deleted this message (only for you)');
  }
  if (message.deletedBy != MessageDeletedBy.author) {
    return raftText(context, 'This message was retracted.');
  }
  return viewerId != null &&
          message.string('senderType') == 'user' &&
          message.senderId == viewerId
      ? raftText(context, 'You deleted this message')
      : raftFormat(context, '{name} deleted a message', {'name': senderName});
}
