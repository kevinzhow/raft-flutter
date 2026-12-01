import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

typedef DelegatedBy = ({
  String id,
  String name,
  String? avatarUrl,
  bool deleted,
});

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
    deleted: value['deleted'] == true || name.isEmpty,
  );
}

String delegatedGroupKey(RaftMessage message) =>
    readDelegatedBy(message.json['delegatedBy'])?.id ?? '';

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

RaftMessage withoutRetractedParts(RaftMessage message) => message.retracted
    ? RaftMessage({
        ...message.json,
        'reactions': const [],
        'attachments': const [],
      })
    : message;
