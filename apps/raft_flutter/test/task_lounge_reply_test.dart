// An Agent Lounge in the task surfaces (Web v1.45). Nobody is a member of a
// Lounge, so whoever may post there replies in a Lounge task's discussion
// (useThreadParentChannel `parentJoined`, ThreadPanelComposer), and one who
// may only read gets the read-only composer, never "Join channel to reply".
// The Tasks page's channel picker lists ordinary channels only, as Web's
// `channels` store holds no Lounge (createTaskForm.ts).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/create_task_channel.dart';
import 'package:raft_flutter/features/task_surface.dart';
import 'package:raft_flutter/features/task_surface_controller.dart';
import 'package:raft_ui/raft_ui.dart';

import 'message_presentation_test.dart' as messages;
import 'support/tasks_page_harness.dart';
import 'task_surface_test.dart' as details;

RaftChannel _lounge({required bool canPost}) => RaftChannel({
  'id': 'c1',
  'name': 'agent-lounge-a1',
  'type': 'channel',
  'joined': false,
  'loungeAgentId': 'a1',
  'canPost': canPost,
});

void main() {
  test('the create-task channel picker leaves out Agent Lounges', () async {
    final (w, _) = await messages.fixture('member');
    addTearDown(w.dispose);
    w.channels = [
      RaftChannel({'id': 'c2', 'name': 'design', 'joined': true}),
      _lounge(canPost: true),
    ];
    expect(createTaskChannelOptions(w).map((o) => o.label), ['#design']);
  });

  for (final canPost in [true, false]) {
    testWidgets('a Lounge task where the viewer ${canPost ? 'may' : 'may not'} '
        'post shows ${canPost ? 'the composer' : 'the read-only composer'}', (
      t,
    ) async {
      final (w, api) = (await t.runAsync(() => messages.fixture('member')))!;
      w.channel = _lounge(canPost: canPost);
      w.channels = [w.channel!];
      final task = {
        ...details.modernTask,
        'channelName': 'agent-lounge-a1',
        'conversationAnchored': true,
        'conversationChannelId': 'task-thread',
        'revision': 4,
      };
      details.taskRoutes(api, task);
      final owner = TaskSurfaceController(
        parent: w,
        row: task,
        valid: () => true,
      );
      owner.openDiscussion();
      sizeWindow(t, const Size(1280, 900));
      try {
        await t.pumpWidget(
          tasksApp(
            SourceTaskSurface(
              owner: owner,
              onClose: () {},
              onTask: null,
              onViewBilling: null,
            ),
          ),
        );
        await settleTasks(t);
        expect(find.text('Join channel to reply'), findsNothing);
        expect(find.byType(RaftChannelJoinFooter), findsNothing);
        if (canPost) {
          expect(
            t.widget<RaftComposer>(find.byType(RaftComposer)).enabled,
            isTrue,
          );
        } else {
          expect(find.byType(RaftComposer), findsNothing);
          expect(
            find.byKey(const ValueKey('channel-read-only-composer')),
            findsOneWidget,
          );
        }
      } finally {
        await t.pumpWidget(const SizedBox.shrink());
        owner.dispose();
        w.dispose();
      }
    });
  }
}
