import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/message_mutation.dart';

/// Who is offered Edit, Delete (for everyone) and Delete for me, and when
/// (#proj-chat:#55 and #65). Ported from Web tests/messageMutation.test.ts
/// (v1.63): the cases of messageMutation.ts `canDeleteForEveryone`,
/// `canHideForMe`, `canEditMessage`, `mutationWindowMinutes` and
/// messageDeleteUndo.ts `sendsDeleteAtOnce`.
void main() {
  const sent = '2026-12-02T09:00:00.000Z';
  const until = '2026-12-02T09:02:00.000Z';
  final sentAt = DateTime.parse(sent);
  final untilAt = DateTime.parse(until);

  RaftMessage own([Map<String, dynamic> overrides = const {}]) => RaftMessage({
    'id': 'm1',
    'channelId': 'ch',
    'senderType': 'user',
    'senderId': 'me',
    'messageType': 'chat',
    'content': 'hello',
    'createdAt': sent,
    'deletedAt': null,
    'mutableUntil': until,
    ...overrides,
  });

  test("Delete is offered on your own chat message only while the server's "
      'window is open', () {
    expect(
      canDeleteForEveryone(own(), 'me', sentAt.add(const Duration(minutes: 1))),
      isTrue,
      reason: 'a minute in',
    );
    expect(
      canDeleteForEveryone(own(), 'me', untilAt),
      isFalse,
      reason: 'at the end of the window',
    );
    expect(
      canDeleteForEveryone(own(), 'me', sentAt.add(const Duration(minutes: 5))),
      isFalse,
      reason: 'after it',
    );
    expect(
      canDeleteForEveryone(own({'mutableUntil': null}), 'me', sentAt),
      isFalse,
      reason: 'a server that sends no window',
    );
  });

  test("Delete is not offered on anyone else's message, a system line, a "
      'card, a deleted or a delegated message', () {
    final now = sentAt.add(const Duration(seconds: 1));
    final cases = <String, (RaftMessage, String?)>{
      "another person's": (own(), 'someone-else'),
      'signed out': (own(), null),
      'an agent with the same id': (own({'senderType': 'agent'}), 'me'),
      'a system line': (own({'messageType': 'system'}), 'me'),
      'an action card': (
        own({
          'actionMetadata': {'kind': 'action-card'},
        }),
        'me',
      ),
      'a message card': (
        own({
          'actionMetadata': {
            'kind': 'message-card',
            'revision': 1,
            'card': {'root': 'r', 'elements': <String, dynamic>{}},
          },
        }),
        'me',
      ),
      'already deleted': (own({'deletedAt': sent}), 'me'),
      'sent by your assistant: RFC 077 keeps its own retract': (
        own({
          'delegatedBy': {
            'id': 'a1',
            'name': 'Friday',
            'avatarUrl': null,
            'deleted': false,
          },
        }),
        'me',
      ),
      'sent by your assistant, its label not resolved: the server decides '
          'on delegatedByAgentId': (
        own({'delegatedByAgentId': 'a1'}),
        'me',
      ),
    };
    for (final MapEntry(key: reason, value: (message, viewer))
        in cases.entries) {
      expect(
        canDeleteForEveryone(message, viewer, now),
        isFalse,
        reason: reason,
      );
    }
  });

  test('the window length comes from the message itself', () {
    expect(mutationWindowMinutes(own()), 2);
    expect(
      mutationWindowMinutes(own({'mutableUntil': '2026-12-02T09:10:00.000Z'})),
      10,
    );
    expect(mutationWindowMinutes(own({'mutableUntil': null})), isNull);
    expect(
      mutationWindowMinutes(own({'mutableUntil': sent})),
      isNull,
      reason: 'no window at all',
    );
  });

  test('Edit is offered where Delete is, until this client knows the message '
      'was edited ten times', () {
    final now = sentAt.add(const Duration(seconds: 1));
    expect(canEditMessage(own(), 'me', now), isTrue);
    expect(
      canEditMessage(own({'bodyRevision': '10'}), 'me', now),
      isTrue,
      reason: 'nine edits so far',
    );
    expect(
      canEditMessage(own({'bodyRevision': '11'}), 'me', now),
      isFalse,
      reason: 'ten edits',
    );
    expect(
      canEditMessage(
        own({
          'delegatedBy': {
            'id': 'a1',
            'name': 'Friday',
            'avatarUrl': null,
            'deleted': false,
          },
        }),
        'me',
        now,
      ),
      isFalse,
      reason: 'sent by your assistant',
    );
    expect(
      canEditMessage(
        own({
          'actionMetadata': {'kind': 'action-card'},
        }),
        'me',
        now,
      ),
      isFalse,
      reason: 'a card',
    );
    expect(
      canEditMessage(own(), 'me', untilAt),
      isFalse,
      reason: 'past the window',
    );
  });

  test('Delete for me is offered on any message one can see but a system '
      'line or one already deleted', () {
    expect(
      canHideForMe(own({'senderId': 'someone-else'})),
      isTrue,
      reason: "someone else's",
    );
    expect(
      canHideForMe(own({'mutableUntil': sent})),
      isTrue,
      reason: 'your own, past the window',
    );
    expect(canHideForMe(own({'messageType': 'system'})), isFalse);
    expect(canHideForMe(own({'deletedAt': until})), isFalse);
    expect(
      canHideForMe(
        RaftMessage({
          'id': 'm1',
          'channelId': 'ch',
          'hiddenForMe': true,
          'content': '',
        }),
      ),
      isFalse,
      reason: 'a thread root this reader already hid',
    );
  });

  test('a delete for everyone close to its window end skips the Undo wait; '
      'one for me never does', () {
    expect(
      sendsDeleteAtOnce(
        own(),
        MessageDeleteScope.everyone,
        untilAt.subtract(const Duration(minutes: 1)),
      ),
      isFalse,
      reason: 'a minute left',
    );
    expect(
      sendsDeleteAtOnce(
        own(),
        MessageDeleteScope.everyone,
        untilAt.subtract(const Duration(seconds: 4)),
      ),
      isTrue,
      reason: "less than the toast's time left",
    );
    expect(
      sendsDeleteAtOnce(
        own(),
        MessageDeleteScope.everyone,
        untilAt.subtract(messageDeleteUndoWait + messageDeleteSendMargin),
      ),
      isTrue,
      reason: 'exactly the wait and the margin left',
    );
    expect(
      sendsDeleteAtOnce(
        own(),
        MessageDeleteScope.me,
        untilAt.add(const Duration(minutes: 1)),
      ),
      isFalse,
      reason: 'for me has no window',
    );
    expect(
      sendsDeleteAtOnce(
        own({'mutableUntil': null}),
        MessageDeleteScope.everyone,
        untilAt,
      ),
      isFalse,
      reason: 'no window known',
    );
  });
}
