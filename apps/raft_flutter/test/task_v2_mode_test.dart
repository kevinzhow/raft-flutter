// Task v2 per-task mode and the create helpers (Web v1.24
// utils/taskConversation.ts, taskStatusUi.getTaskStatusOptions,
// createTaskForm.ts).
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/create_task_dialog.dart';
import 'package:raft_flutter/features/create_task_message_dialog.dart';
import 'package:raft_flutter/features/task_status_request.dart';
import 'package:raft_flutter/features/task_v2_mode.dart';

void main() {
  test('a task hangs under its source message, under its host before it', () {
    // Web ChatPanel.tsx:1136: the source when the DTO carries the field (null
    // for a channel-only task), its host message on a server without it.
    expect(
      taskAnchorMessageId({
        'id': 't',
        'messageId': 'host',
        'sourceMessageId': 'src',
      }),
      'src',
    );
    expect(taskAnchorMessageId({'id': 't', 'messageId': 'host'}), 'host');
    expect(
      taskAnchorMessageId({
        'id': 't',
        'messageId': 't',
        'hostMessageId': null,
        'sourceMessageId': null,
      }),
      isNull,
    );
  });

  test('the URL item is task-keyed for every task but a legacy one', () {
    // Web useOpenTask.ts:38: only a legacy task opens its own (read-only)
    // panel; every other task opens its conversation, keyed by the task.
    expect(
      taskSurfaceItemId({'id': 't', 'messageId': 'm', 'hostMessageId': 'm'}),
      'task:t',
    );
    expect(taskSurfaceItemId({'id': 't', 'conversationAnchored': true}), 'task:t');
    expect(taskSurfaceItemId({'id': 'L', 'isLegacy': true}), 'L');
    expect(taskIdOfTaskItem('task:t'), 't');
    expect(taskIdOfTaskItem('m'), isNull);
    expect(taskIdOfTaskItem('task:'), isNull);
  });

  test('directTaskConversationChannelId: not across a joint channel', () {
    expect(
      directTaskConversationChannelId({'conversationChannelId': 'c'}),
      'c',
    );
    expect(
      directTaskConversationChannelId({
        'conversationChannelId': 'c',
        'channelType': 'joint',
      }),
      isNull,
    );
    expect(directTaskConversationChannelId({}), isNull);
  });

  test('Source: the message, "Not recorded", or nothing', () {
    expect(
      taskSourceDisplay({'sourceMessageId': 's', 'sourceRecorded': true}),
      isA<TaskSourceMessage>().having((s) => s.id, 'id', 's'),
    );
    expect(
      taskSourceDisplay({'sourceMessageId': 's', 'sourceRecorded': false}),
      isA<TaskSourceNotRecorded>(),
    );
    expect(
      taskSourceDisplay({'sourceRecorded': true}),
      isA<TaskSourceNotRecorded>(),
    );
    // A server before sourceRecorded: a pre-v2 task's host stands for it.
    expect(
      taskSourceDisplay({'sourceMessageId': 'm', 'messageId': 'm'}),
      isNull,
    );
  });

  test('the task ref names its channel or DM', () {
    expect(
      formatTaskConversationRef({'taskNumber': 7, 'channelName': 'design'}),
      '#design:#7',
    );
    expect(
      formatTaskConversationRef({
        'taskNumber': 7,
        'channelType': 'dm',
      }, dmPeerName: 'bob'),
      'dm:@bob:#7',
    );
    expect(formatTaskConversationRef({'taskNumber': 7}), '#7');
  });

  test('status options: in_review retired, backlog off a legacy task', () {
    // Web taskStatusUi.ts:85: every task but a legacy one is a task v2 task.
    expect(taskStatusOptions({'status': 'todo', 'messageId': 'm'}), [
      'backlog',
      'todo',
      'in_progress',
      'done',
      'closed',
    ]);
    expect(
      taskStatusOptions({'status': 'in_review'}),
      contains('in_review'),
    );
    expect(taskStatusOptions({'status': 'todo', 'isLegacy': true}), [
      'todo',
      'in_progress',
      'in_review',
      'done',
      'closed',
    ]);
    expect(
      taskStatusOptions({'status': 'backlog', 'isLegacy': true}),
      contains('backlog'),
    );
  });

  test('a move into Backlog carries its reason', () {
    final task = {'id': 't', 'status': 'todo', 'claimedById': 'u'};
    expect(taskStatusRequest(task, 'backlog', reason: '  later ').data, {
      'status': 'backlog',
      'reason': 'later',
    });
    expect(taskStatusRequest(task, 'backlog').data, {'status': 'backlog'});
  });

  test('taskFromMessage: first line title, the rest description', () {
    expect(taskFromMessage('   '), isNull);
    expect(taskFromMessage(' Ship it '), (title: 'Ship it', description: null));
    expect(taskFromMessage('Ship it\n\n  with notes\n'), (
      title: 'Ship it',
      description: 'with notes',
    ));
  });

  test('create refusals a person can act on are said in their words', () {
    RaftApiException refusal(String code) => RaftApiException.response(
      'server words',
      status: 409,
      body: {'error': 'server words', 'code': code},
    );
    expect(
      createTaskFailureText(refusal('channel_archived')),
      'This channel is archived: unarchive it to create tasks in it.',
    );
    expect(
      createTaskFailureText(
        refusal('task_source_message_too_long'),
        asMessage: true,
      ),
      'This message is too long to send as a task: shorten it.',
    );
    expect(createTaskFailureText(refusal('other')), 'server words');
  });
}
