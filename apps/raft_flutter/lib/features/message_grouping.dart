import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import 'delegated_message.dart';

bool messageContinuesGroup(
  RaftMessage? previous,
  RaftMessage message, {
  required String Function(DateTime) dayKey,
  required bool Function(RaftMessage) standalone,
}) {
  if (previous == null) return false;
  if (previous.string('messageType') == 'system' ||
      message.string('messageType') == 'system') {
    return false;
  }
  final before = previous.createdAt, now = message.createdAt;
  if (before == null || now == null || dayKey(before) != dayKey(now)) {
    return false;
  }
  if (standalone(previous) || standalone(message)) return false;
  return sameMessageSender(previous, message);
}

bool sameMessageSender(RaftMessage a, RaftMessage b) {
  if (a.string('senderType') != b.string('senderType') ||
      a.string('senderId') != b.string('senderId') ||
      delegatedGroupKey(a) != delegatedGroupKey(b)) {
    return false;
  }
  if (a.string('senderType') != 'external_projection') return true;
  final left = a.json['externalAuthor'], right = b.json['externalAuthor'];
  if (left is! Map || right is! Map) return left is! Map && right is! Map;
  return left['displayName'] == right['displayName'] &&
      left['avatarUrl'] == right['avatarUrl'] &&
      left['avatarDigest'] == right['avatarDigest'];
}

RaftMessageFollowedBy? messageFollowedBy(
  RaftMessage message,
  RaftMessage? following, {
  required String Function(DateTime) dayKey,
  required bool Function(RaftMessage) standalone,
}) {
  if (following == null) return null;
  if (following.string('messageType') == 'system') {
    return RaftMessageFollowedBy.group;
  }
  return messageContinuesGroup(
        message,
        following,
        dayKey: dayKey,
        standalone: standalone,
      )
      ? RaftMessageFollowedBy.compact
      : RaftMessageFollowedBy.group;
}
