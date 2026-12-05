import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_flutter/data/feature_flag_client_facts.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/activity_rollout_flags.dart';
import 'package:raft_flutter/features/resource_view.dart';
import 'package:raft_flutter/features/task_selection_filter.dart';

import 'flutter_test_config.dart' show leakDebt;

Finder _taskPopover(String field) =>
    find.byKey(ValueKey('task-selection-${field.toLowerCase()}-popover'));

Finder _taskOption(String field, String value) => find.descendant(
  of: _taskPopover(field),
  matching: find.byKey(ValueKey('task-filter-$field-$value')),
);

class _Client extends RaftClient {
  _Client()
    : super(origin: 'https://fixture.test', sessionStore: MemorySessionStore());
  static const _evaluateFlags = '/feature-flags/evaluate';
  final mutations = <({String path, dynamic data})>[];

  /// Flag evaluations use POST to read rollout state.
  List<({String path, dynamic data})> get writes => [
    for (final m in mutations)
      if (m.path != _evaluateFlags) m,
  ];

  void expectActivityRollouts() {
    final evaluations = mutations
        .where((request) => request.path == _evaluateFlags)
        .map((request) => request.data as Map<String, dynamic>);
    expect(evaluations.map((data) => data['serverId']), everyElement('s'));
    expect(
      evaluations.expand((data) => data['keys'] as List),
      unorderedEquals([
        ...ActivityRolloutFlags.keys,
        RaftFeatureFlags.toAnswerList,
      ]),
    );
  }

  @override
  Future<dynamic> request(
    String method,
    String path, {
    dynamic data,
    Map<String, dynamic>? query,
    bool authorized = true,
    bool retried = false,
    UploadCancellation? cancellation,
    void Function(int, int)? onSendProgress,
    Map<String, dynamic>? headers,
    bool acceptServerExit = false,
    Duration? receiveTimeout,
  }) async {
    mutations.add((path: path, data: data));
    return {};
  }
}

class _Workspace extends WorkspaceController {
  _Workspace(super.client);
  final calls = <({String path, Map<String, dynamic>? query})>[];
  Completer<dynamic>? people;
  List<Map<String, dynamic>> activity = [];
  int? inboxUnread;
  List<Map<String, dynamic>> tasks = [];
  bool missingTaskSurface = false;
  bool denyTaskHistory = false;
  @override
  Future<void> refreshUnread() async {}
  @override
  Future<dynamic> query(String path, {Map<String, dynamic>? query}) async {
    calls.add((path: path, query: query));
    if (path.endsWith('/members')) {
      return people?.future ??
          [
            {'userId': 'bob', 'displayName': 'Bob'},
          ];
    }
    if (path == '/agents') {
      return [
        {'id': 'agent', 'displayName': 'Writer'},
      ];
    }
    if (path == '/messages/search') {
      return {
        'results': [
          {'id': 'm', 'channelId': 'c', 'content': 'Authorized match'},
        ],
        'hasMore': false,
      };
    }
    if (path == '/channels/saved') return {'saved': [], 'hasMore': false};
    if (path == '/tasks/server') {
      return {
        'tasks': tasks
            .where(
              (row) =>
                  query?['status'] == null || row['status'] == query?['status'],
            )
            .toList(),
        'next_cursor': null,
      };
    }
    if (path == '/tasks/server/counts') {
      final lane = tasks
          .where(
            (row) =>
                query?['status'] == null || row['status'] == query?['status'],
          )
          .toList();
      return {
        'counts': {
          for (final row in lane)
            '${row['status']}': lane
                .where((other) => other['status'] == row['status'])
                .length,
        },
        'relations': {
          'assigned_to_me': 0,
          'created_by_me': tasks.length,
          'from_my_message': 0,
        },
      };
    }
    if (path == '/tasks/channel/c') {
      return {
        'tasks': tasks
            .where(
              (row) =>
                  query?['status'] == null || row['status'] == query?['status'],
            )
            .toList(),
        'next_cursor': null,
      };
    }
    if (path.startsWith('/tasks/channel/')) {
      if (missingTaskSurface) {
        throw const RaftApiException('Channel not found', status: 404);
      }
      return {'task': tasks.first};
    }
    if (path.endsWith('/history')) {
      if (denyTaskHistory) {
        throw const RaftApiException('Task not found', status: 404);
      }
      return {'events': []};
    }
    return {
      'items': activity,
      'hasMore': false,
      if (inboxUnread != null) 'totalUnreadCount': inboxUnread,
    };
  }
}

void main() {
  // Leak debt (open task dialog): see docs/development.md, Leak tracking.
  leakDebt(const ['TaskSurfaceController']);
  late _Client c;
  late _Workspace w;
  setUp(() {
    c = _Client()..user = RaftRecord({'id': 'alice', 'displayName': 'Alice'});
    c.selectServer('s');
    w = _Workspace(c)
      ..server = RaftRecord({'id': 's', 'role': 'owner'})
      ..channels = [
        RaftChannel({'id': 'c', 'name': 'General', 'joined': true}),
      ];
  });
  tearDown(() async {
    w.dispose();
    await c.dispose();
  });

  /// [channelId] mounts a channel's own page: its Tasks tab, where the task
  /// filter toolbar lives (the server-wide Tasks page is the v2 TasksPage,
  /// with the fit toolbar tasks_page_toolbar_test covers).
  Future<void> mount(
    WidgetTester t,
    String section, {
    String? channelId,
  }) async {
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: RaftDensityScope(
          density: RaftDensity.touch,
          child: Scaffold(
            body: ResourceView(
              controller: w,
              section: section,
              channelId: channelId,
              onMessage: (_, _) async {},
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets(
    'classic Source Activity omits unsupported filter and terminal-view controls',
    (t) async {
      w.inboxUnread = 1; // Mark all read shows only while something is unread.
      await mount(t, 'activity');
      expect(find.byTooltip('Filters'), findsNothing);
      expect(find.byTooltip('Activity Actions'), findsNothing);
      expect(find.text('Unfollowed Threads'), findsNothing);
      expect(find.text('Group by Channel'), findsNothing);
      // Web 1.24: one Filter menu (All, Unread, Mentions, Pinned, Saved,
      // Artifacts), not a segmented strip.
      expect(find.text('Filter'), findsOneWidget);
      expect(find.byType(RaftSegmentedControl<String>), findsNothing);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is RaftInteractive &&
              widget.semanticLabel == 'Mark all read',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'task assignee picker searches and selects self then unassigned',
    (t) async {
      await mount(t, 'tasks', channelId: 'c');
      await t.tap(find.byTooltip('Filter tasks by assignee'));
      await t.pumpAndSettle();
      final dialog = _taskPopover('Assignee');
      final search = find.descendant(
        of: dialog,
        matching: find.byType(EditableText),
      );
      await t.enterText(search, 'Assigned to Me');
      await t.pumpAndSettle();
      expect(find.text('Assigned to me'), findsOneWidget);
      await t.tap(_taskOption('Assignee', 'user:alice'));
      await t.pumpAndSettle();
      await t.enterText(search, 'Unassigned');
      await t.pumpAndSettle();
      expect(_taskOption('Assignee', 'unassigned'), findsOneWidget);
      await t.tap(_taskOption('Assignee', 'unassigned'));
      await t.pumpAndSettle();
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      final dynamic state = t.state(find.byType(ResourceView));
      expect(state.taskAdvanced.assignees, {'user:alice', 'unassigned'});
    },
  );

  testWidgets('disposing the resource closes its owned task picker', (t) async {
    final view = ValueNotifier(true);
    addTearDown(view.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ValueListenableBuilder<bool>(
            valueListenable: view,
            builder: (_, mounted, _) => mounted
                ? ResourceView(
                    controller: w,
                    section: 'tasks',
                    channelId: 'c',
                    onMessage: (_, _) async {},
                  )
                : const Text('Home'),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Filter tasks by assignee'));
    await t.pumpAndSettle();
    expect(_taskPopover('Assignee'), findsOneWidget);
    view.value = false;
    await t.pumpAndSettle();
    expect(find.byType(RaftSelectionPopover), findsNothing);
    expect(find.text('Home'), findsOneWidget);
  });

  Future<void> menu(WidgetTester t, String title, String value) async {
    // The search filter chips are one sideways-scrolling strip (Web
    // FitToolbar): bring the chip into view first, as a user scrolls to it.
    final trigger = find.text(title);
    await Scrollable.ensureVisible(t.element(trigger), alignment: 0.5);
    await t.pumpAndSettle();
    await t.tap(trigger.hitTestable());
    await t.pumpAndSettle();
    await t.tap(find.text(value).last);
    await t.pumpAndSettle();
  }

  testWidgets('Search controls send source filters and allow an empty query', (
    t,
  ) async {
    await mount(t, 'search');
    expect(w.calls.where((r) => r.path == '/messages/search'), isEmpty);
    await menu(t, 'Channel', 'General');
    expect(w.calls.last.query!['q'], '');
    expect(w.calls.last.query!['channelId'], 'c');
    expect(find.text('Authorized match'), findsOneWidget);
    await menu(t, 'From', 'Bob · Human');
    expect(w.calls.last.query!['senderId'], 'bob');
    expect(w.calls.last.query!.containsKey('senderType'), false);
    final scope = find.text('Scope');
    await Scrollable.ensureVisible(t.element(scope), alignment: 0.5);
    await t.pumpAndSettle();
    await t.tap(scope.hitTestable());
    await t.pumpAndSettle();
    expect(
      find.descendant(
        of: _taskPopover('Scope'),
        matching: find.text('Mentions Me'),
      ),
      findsOneWidget,
    );
    await t.tap(_taskOption('Scope', 'mentioned'));
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(w.calls.last.query!['mentionTarget'], 'self');
    await menu(t, 'Any time', 'Today');
    expect(w.calls.last.query!['after'], isA<String>());
    await t.enterText(find.byType(TextField), 'hello');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    await menu(t, 'Relevant', 'Recent');
    expect(w.calls.last.query!['sort'], 'recent');
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'revoked private sender popup closes and retained selection cannot query',
    (t) async {
      await mount(t, 'search');
      final button = t.widget<TaskSelectionFilter>(
        find.byWidgetPredicate(
          (widget) =>
              widget is TaskSelectionFilter &&
              widget.tooltip == 'Filter by Sender',
        ),
      );
      await t.tap(find.byTooltip('Filter by Sender'));
      await t.pumpAndSettle();
      expect(find.text('Bob · Human'), findsOneWidget);
      w.server = RaftRecord({'id': 's', 'role': 'guest'});
      w.notifyListeners();
      await t.pumpAndSettle();
      expect(find.text('Bob · Human'), findsNothing);
      final requests = w.calls.length;
      button.onToggle('user:bob');
      await t.pumpAndSettle();
      expect(w.calls.length, requests);
    },
  );
  testWidgets('invalid storage frontier refreshes without a Done mutation', (
    t,
  ) async {
    w.activity = [
      {
        'kind': 'thread',
        'threadChannelId': 't',
        'parentMessageId': 'p',
        'parentChannelId': 'c',
        'parentChannelName': 'General',
        'doneFrontierSeq': null,
        'latestActivitySeq': '999',
      },
    ];
    await mount(t, 'activity');
    // Touch exposes Done through the real row menu.
    await t.longPress(find.byType(RaftInboxItem));
    await t.pumpAndSettle();
    await t.tap(find.text('Mark as Done'));
    await t.pumpAndSettle();
    c.expectActivityRollouts();
    expect(c.writes, isEmpty);
    expect(
      find.text('Refresh Activity before marking this conversation done.'),
      findsOneWidget,
    );
  });
  testWidgets('narrow Search keeps long identity filters within the viewport', (
    t,
  ) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    w.channels = [
      RaftChannel({
        'id': 'c',
        'name': 'A very long accessible conversation name for the native filter menu',
        'joined': true,
      }),
    ];
    await mount(t, 'search');
    await menu(
      t,
      'Channel',
      'A very long accessible conversation name for the native filter menu',
    );
    expect(find.text('Clear all'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'Activity thread actions use thread-specific storage and parent contracts',
    (t) async {
      w.activity = [
        {
          'kind': 'thread',
          'threadChannelId': 't',
          'parentMessageId': 'p',
          'parentChannelId': 'c',
          'parentChannelName': 'General',
          'parentMessagePreview': 'Thread body',
          'doneFrontierSeq': '12',
          'latestActivitySeq': '999',
          'isFollowing': false,
        },
      ];
      await mount(t, 'activity');
      // Follow lives in the row context menu (ThreadsInbox).
      await t.longPress(find.text('Thread body'));
      await t.pumpAndSettle();
      await t.tap(find.text('Follow'));
      await t.pumpAndSettle();
      expect(c.writes.single.path, '/channels/threads/follow');
      expect(c.writes.single.data, {'parentMessageId': 'p'});
      // Touch exposes Done through the real row menu.
      await t.longPress(find.byType(RaftInboxItem));
      await t.pumpAndSettle();
      await t.tap(find.text('Mark as Done'));
      await t.pumpAndSettle();
      // Web inboxStore performs Done, starts a thread read-all, and owns the
      // awaited refresh.
      c.expectActivityRollouts();
      final writes = c.writes;
      expect(writes.map((m) => m.path), [
        '/channels/threads/follow',
        '/channels/threads/done',
        '/channels/t/read-all',
      ]);
      expect(writes[1].data, {
        'threadChannelId': 't',
        'throughActivitySeq': '12',
        'frontierSpace': 'storage',
      });
      expect(writes.last.data, isNull);
    },
  );
  testWidgets('late people lookup cannot repopulate a revoked sender menu', (
    t,
  ) async {
    w.people = Completer<dynamic>();
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: ResourceView(
            controller: w,
            section: 'search',
            onMessage: (_, _) async {},
          ),
        ),
      ),
    );
    await t.pump();
    w.server = RaftRecord({'id': 's', 'role': 'guest'});
    w.notifyListeners();
    await t.pumpAndSettle();
    w.people!.complete([
      {'userId': 'bob', 'displayName': 'Private old Bob'},
    ]);
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Filter by Sender'));
    await t.pumpAndSettle();
    expect(find.textContaining('Private old Bob'), findsNothing);
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'Activity protocol grouping projection and query do not invent API grouping params',
    (t) async {
      w.activity = [
        {
          'kind': 'channel',
          'channelId': 'c',
          'channelName': 'General',
          'lastMessagePreview': 'Activity body',
        },
      ];
      await mount(t, 'activity');
      // This exercises retained protocol/projection behavior, not Source's
      // feature-gated sidebar/switcher, which is not implemented here.
      final dynamic state = t.state(find.byType(ResourceView));
      // Group by Channel is gone with Web 1.24's day groups.
      state.query.text = 'body';
      await state.load();
      await t.pumpAndSettle();
      expect(w.calls.last.query!['q'], 'body');
      expect(w.calls.last.query!.containsKey('groupBy'), false);
    },
  );
  testWidgets(
    'Task filters search names and combine typed multi-selection with Unassigned',
    (t) async {
      w.tasks = [
        {
          'id': 'one',
          'taskNumber': 1,
          'title': 'Human unassigned',
          'channelId': 'c',
          'status': 'todo',
          'createdByType': 'user',
          'createdById': 'bob',
          'createdByName': 'Bob',
        },
        {
          'id': 'two',
          'taskNumber': 2,
          'title': 'Agent same ID',
          'channelId': 'c',
          'status': 'todo',
          'createdByType': 'agent',
          'createdById': 'bob',
          'createdByName': 'Robot Bob',
          'claimedByType': 'agent',
          'claimedById': 'agent',
          'claimedByName': 'Writer',
        },
        {
          'id': 'three',
          'taskNumber': 3,
          'title': 'Human assigned',
          'channelId': 'c',
          'status': 'todo',
          'createdByType': 'user',
          'createdById': 'bob',
          'createdByName': 'Bob',
          'claimedByType': 'user',
          'claimedById': 'alice',
          'claimedByName': 'Alice',
        },
      ];
      await mount(t, 'tasks', channelId: 'c');
      await t.tap(find.byTooltip('Filter tasks by creator'));
      await t.pumpAndSettle();
      await t.enterText(
        find.descendant(
          of: _taskPopover('Creator'),
          matching: find.byType(EditableText),
        ),
        'bob',
      );
      await t.pumpAndSettle();
      expect(_taskOption('Creator', 'agent:agent'), findsNothing);
      await t.tap(_taskOption('Creator', 'user:bob'));
      await t.tap(_taskOption('Creator', 'agent:bob'));
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(find.text('Human unassigned'), findsOneWidget);
      expect(find.text('Agent same ID'), findsOneWidget);
      await t.tap(find.byTooltip('Filter tasks by assignee'));
      await t.pumpAndSettle();
      await t.tap(_taskOption('Assignee', 'unassigned'));
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(find.text('Human unassigned'), findsOneWidget);
      expect(find.text('Agent same ID'), findsNothing);
      expect(find.text('Human assigned'), findsNothing);
      // The channel's list is read whole and the chips filter it here: the
      // selection is never a query parameter.
      final req = w.calls
          .where((r) => r.path == '/tasks/channel/c')
          .last
          .query!;
      expect(req.containsKey('assignee'), false);
      expect(req.containsKey('creator'), false);
    },
  );

  testWidgets(
    'Fresh accessible task missing local parent offers only terminal cleanup',
    (t) async {
      w.missingTaskSurface = true;
      w.tasks = [
        {
          'id': 'orphan',
          'taskNumber': 7,
          'title': 'Old work',
          'channelId': 'gone',
          'status': 'todo',
          'createdByType': 'user',
          'createdById': 'alice',
        },
      ];
      await mount(t, 'tasks', channelId: 'c');
      await t.tap(find.text('Old work'));
      await t.pumpAndSettle();
      expect(find.text('Assign'), findsNothing);
      expect(find.text('Claim'), findsNothing);
      // Terminal cleanup stays freshly authorized; its status uses the same
      // TaskProperties InlineBadgeEditor rather than invented dialog actions.
      await t.tap(find.byKey(const ValueKey('task-properties-status')));
      await t.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(RaftInlineBadgeMenu),
          matching: find.byKey(const ValueKey('done')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(RaftInlineBadgeMenu),
          matching: find.byKey(const ValueKey('closed')),
        ),
        findsOneWidget,
      );
      await t.tap(
        find.descendant(
          of: find.byType(RaftInlineBadgeMenu),
          matching: find.byKey(const ValueKey('done')),
        ),
      );
      await t.pumpAndSettle();
      expect(
        w.calls.any((r) => r.path == '/tasks/channel/gone/number/7'),
        true,
      );
      expect(w.calls.any((r) => r.path == '/tasks/orphan/history'), true);
      expect(c.writes.single.path, '/tasks/orphan/status');
      expect(c.writes.single.data, {'status': 'done'});
    },
  );
  testWidgets(
    'retired anchored task selections cannot affect the current workspace',
    (t) async {
      await mount(t, 'tasks', channelId: 'c');
      await t.tap(find.byTooltip('Filter tasks by creator'));
      await t.pumpAndSettle();
      final select = t
          .widget<RaftInteractive>(
            find.descendant(
              of: _taskOption('Creator', 'user:bob'),
              matching: find.byType(RaftInteractive),
            ),
          )
          .onPressed!;
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      select();
      await t.pumpAndSettle();
      final dynamic state = t.state(find.byType(ResourceView));
      expect(state.taskAdvanced.creators, isEmpty);
      expect(find.byType(ResourceView), findsOneWidget);
      expect(find.byType(RaftSelectionPopover), findsNothing);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'missing task surface never permits cleanup when fresh history is inaccessible',
    (t) async {
      w.missingTaskSurface = true;
      w.denyTaskHistory = true;
      w.tasks = [
        {
          'id': 'missing',
          'taskNumber': 9,
          'title': 'Previously accepted',
          'channelId': 'gone',
          'status': 'todo',
          'createdByType': 'user',
          'createdById': 'alice',
        },
      ];
      await mount(t, 'tasks', channelId: 'c');
      await t.tap(find.text('Previously accepted'));
      await t.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Mark done'), findsNothing);
      expect(find.text('Close task'), findsNothing);
      expect(c.writes, isEmpty);
    },
  );
}
