import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import 'delegated_message.dart';

typedef MessageRowGrouping = ({
  bool showDay,
  bool firstDay,
  bool continuation,
  RaftMessageFollowedBy? followedBy,
  bool followsSystem,
});

MessageRowGrouping messageRowGrouping(
  RaftMessage message,
  (RaftMessage?, RaftMessage?) neighbours, {
  required bool showDates,
  required String Function(DateTime) dayKey,
  required bool Function(RaftMessage) standalone,
  bool Function(RaftMessage)? opensOwnGroup,
}) {
  final (previous, following) = neighbours;
  final before = previous?.createdAt, stamp = message.createdAt;
  return (
    showDay:
        showDates &&
        stamp != null &&
        (before == null || dayKey(before) != dayKey(stamp)),
    firstDay: before == null,
    continuation: messageContinuesGroup(
      previous,
      message,
      dayKey: dayKey,
      standalone: standalone,
      opensOwnGroup: opensOwnGroup,
    ),
    followedBy: messageFollowedBy(
      message,
      following,
      dayKey: dayKey,
      standalone: standalone,
      opensOwnGroup: opensOwnGroup,
    ),
    followsSystem: previous?.string('messageType') == 'system',
  );
}

/// Source `messageGrouping.ts` computeMessageGrouping: [message] continues
/// [previous]'s sender group when both are chat rows from the same sender on
/// the same calendar day and neither is [standalone] (a thread reply or a task
/// renders on its own with its own header).
///
/// Rule 4, with message edit/delete on: [opensOwnGroup] names a message that
/// starts a group of its own. Web applies it to the message itself and never
/// to the one before it, so the row after an edited one continues as usual;
/// with the feature off nothing is passed and a list groups as it always did.
bool messageContinuesGroup(
  RaftMessage? previous,
  RaftMessage message, {
  required String Function(DateTime) dayKey,
  required bool Function(RaftMessage) standalone,
  bool Function(RaftMessage)? opensOwnGroup,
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
  if (opensOwnGroup?.call(message) ?? false) return false;
  return sameMessageSender(previous, message);
}

/// Source `messageGrouping.ts` isSameSender: same sender and the same
/// assistant sending for them, if any (RFC 077); an external author is the
/// same only with the same shown name and picture (a bot can change them per
/// message).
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

/// Source `messageGrouping.ts` followedByFor: the kind of row that follows
/// [message] (a system note always breaks the run), null at the list end. The
/// row writes it as `data-followed-by` for the rhythm of its bottom padding.
RaftMessageFollowedBy? messageFollowedBy(
  RaftMessage message,
  RaftMessage? following, {
  required String Function(DateTime) dayKey,
  required bool Function(RaftMessage) standalone,
  bool Function(RaftMessage)? opensOwnGroup,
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
        opensOwnGroup: opensOwnGroup,
      )
      ? RaftMessageFollowedBy.compact
      : RaftMessageFollowedBy.group;
}
