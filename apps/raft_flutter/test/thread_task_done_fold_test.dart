// Web v1.45 ThreadPanelReplies.tsx:184 (`foldDoneTasks` on the thread's first
// message, TaskChipList `foldDone`): in the thread, the tasks created from its
// first message list the open ones and fold Done and Closed behind one
// "N completed" row. The same message in the channel lists every task.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'thread_overlay_history_test.dart'
    show frames, openThreadFromBadge, overlayFixture, taskRow, threadTimeline;

Map<String, dynamic> _sourced(int number, String status) => {
  'id': 'src-$number',
  'taskNumber': number,
  'title': 'Sourced $number',
  'channelId': 'c1',
  'messageId': 'src-$number',
  'sourceMessageId': 'p1',
  'conversationChannelId': 'conv-$number',
  'status': status,
  'createdByType': 'user',
  'createdById': 'alice',
};

final _fold = find.byKey(const ValueKey('message-task-chip-done-fold'));

Finder _inThread(Finder f) =>
    find.descendant(of: threadTimeline(), matching: f);

void main() {
  testWidgets('the thread folds its first message\'s Done and Closed tasks; '
      'the channel lists them all', (t) async {
    final f = await overlayFixture(
      t,
      width: 1280,
      task: taskRow('task-parent'),
      moreTasks: [
        _sourced(11, 'done'),
        _sourced(12, 'todo'),
        _sourced(13, 'closed'),
      ],
    );
    expect(find.byKey(const ValueKey('message-task-list-p1')), findsOneWidget);
    for (final n in [11, 12, 13]) {
      expect(find.text('Sourced $n'), findsOneWidget);
    }
    expect(_fold, findsNothing);

    await openThreadFromBadge(t, f);
    expect(_inThread(find.text('Sourced 12')), findsOneWidget);
    expect(_inThread(find.text('Sourced 11')), findsNothing);
    expect(_inThread(find.text('Sourced 13')), findsNothing);
    expect(_inThread(_fold), findsOneWidget);
    expect(_inThread(find.text('2 completed')), findsOneWidget);

    await t.tap(_inThread(_fold));
    await frames(t);
    for (final n in [11, 12, 13]) {
      expect(_inThread(find.text('Sourced $n')), findsOneWidget);
    }
  });
}
