import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/raft_location.dart';
import 'package:raft_flutter/features/task_surface.dart';
import 'package:raft_flutter/features/workspace_view.dart';
import 'package:raft_ui/raft_ui.dart';

import 'message_context_transition_test.dart' show row;
import 'support/app_services_fixture.dart';
import 'task_surface_test.dart' show modernTask, taskRoutes, flush;
import 'workspace_source_location_contract_test.dart' show pageFixture;

// Web TaskConversationDialog.tsx:323-337: the task bar's ⋯ menu offers "View
// in channel", which leaves the task for the message it hangs under, in its
// channel (the channel itself for a task with no message) -- never for that
// message's thread. Every task's bar has it (ThreadOverflowMenu.tsx:108); the
// read-only legacy panel has no menu at all.
void main() {
  const overflow = ValueKey('task-overflow-trigger');

  Future<void> viewInChannel(WidgetTester t) async {
    await t.tap(find.byKey(overflow));
    await t.pumpAndSettle();
    await t.tap(find.text('View in channel'));
    await flush(t);
    await t.pump(const Duration(milliseconds: 500));
  }

  Future<(dynamic, dynamic)> openTask(
    WidgetTester t,
    double width,
    Map<String, dynamic> task,
  ) async {
    t.view.physicalSize = Size(width, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final (w, api) = await pageFixture(t, section: 'tasks');
    taskRoutes(api, task);
    api.routes['GET /tasks/channel/c1'] = (_) => {
      'tasks': [task],
    };
    api.routes['GET /channels/c1/threads/task-parent'] = (_) => {
      'threadChannelId': 'task-thread',
    };
    api.routes['GET /messages/channel/c1'] = (_) => {
      'messages': [row('task-parent', 'c1', 1)],
    };
    api.routes['GET /messages/context/task-parent'] = (_) => {
      'messages': [row('task-parent', 'c1', 1)],
    };
    api.routes['POST /channels/c1/read'] = (_) => {};
    w.navigation.navigateTask(
      w.location.withQuery({
        task['isLegacy'] == true ? 'legacyTask' : 'task':
            'c1:${task['isLegacy'] == true ? task['id'] : 'task-parent'}',
      }),
    );
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: withAppServices(
          WorkspaceView(
            controller: w,
            appearance: RaftAppearance(),
            onAppearance: (_) async {},
            onLogout: () async {},
          ),
        ),
      ),
    );
    await flush(t);
    addTearDown(() async {
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(milliseconds: 300));
    });
    return (w, api);
  }

  for (final width in [390.0, 1280.0]) {
    testWidgets(
      'View in channel opens the task\'s message, not its thread ($width)',
      (t) async {
        final (w, api) = await openTask(t, width, {
          ...modernTask,
          'sourceMessageId': 'task-parent',
        });
        expect(find.byType(SourceTaskSurface), findsOneWidget);
        await viewInChannel(t);
        expect(find.byType(SourceTaskSurface), findsNothing);
        final RaftLocation location = w.location;
        expect(location.task, isNull);
        expect(location.route, RaftRoute.channel);
        expect(location.entityId, 'c1');
        expect(location.messageId, 'task-parent');
        // The message in its channel, not the thread hanging off it.
        expect(location.thread, isNull);
        expect(w.threadIdentity, isNull);
        expect(t.takeException(), isNull);
        expect(api.calls.where((r) => r.method == 'PATCH'), isEmpty);
      },
    );
  }

  testWidgets('a task with no message opens its channel', (t) async {
    final (w, _) = await openTask(t, 1280, modernTask);
    expect(find.byType(SourceTaskSurface), findsOneWidget);
    await viewInChannel(t);
    expect(find.byType(SourceTaskSurface), findsNothing);
    final RaftLocation location = w.location;
    expect(location.route, RaftRoute.channel);
    expect(location.entityId, 'c1');
    expect(location.messageId, isNull);
    expect(location.thread, isNull);
  });

  testWidgets('the read-only legacy panel has no task actions', (t) async {
    await openTask(t, 1280, {
      ...modernTask,
      'id': 'legacy-id',
      'isLegacy': true,
    });
    expect(find.byKey(const ValueKey('legacy-task-panel')), findsOneWidget);
    expect(find.byKey(overflow), findsNothing);
    expect(find.text('View in channel'), findsNothing);
  });

  testWidgets('a task on a thread reply is offered it too', (t) async {
    await openTask(t, 1280, {...modernTask, 'channelType': 'thread'});
    expect(find.byType(SourceTaskSurface), findsOneWidget);
    await t.tap(find.byKey(overflow));
    await t.pumpAndSettle();
    expect(find.text('View in channel'), findsOneWidget);
  });
}
