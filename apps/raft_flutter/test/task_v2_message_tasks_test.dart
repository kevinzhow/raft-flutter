// Task v2 (Web ChatPanel `taskListsByMessageId` + TaskChipList): a message
// may be the source of many tasks; they hang under it as one list, replacing
// the single footer chip. A task with no source message hangs under none, so
// the message it was posted as keeps its chip. A task in Backlog is shown,
// not dropped. New task without a source message is a message the person
// sends (CreateTaskMessageDialog).
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show SemanticsAction;

import 'package:dio/dio.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind, kTouchSlop;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/chat_view.dart';
import 'package:raft_flutter/features/create_task_dialog.dart';
import 'package:raft_ui/raft_ui.dart';

class _Adapter implements HttpClientAdapter {
  final calls = <RequestOptions>[];
  final routes = <String, (int, Object?) Function(RequestOptions)>{};
  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? s,
    Future<void>? c,
  ) async {
    calls.add(o);
    final route = routes['${o.method} ${o.path}'];
    final (status, body) = route == null
        ? (404, {'error': 'Unexpected endpoint'})
        : route(o);
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _task(
  String id,
  int number,
  String status, {
  bool v2 = true,
  String? source = 'm',
}) => {
  'id': id,
  'taskNumber': number,
  'title': 'Task $number',
  'status': status,
  'channelId': 'c1',
  'messageId': v2 ? id : 'm',
  'hostMessageId': v2 ? null : 'm',
  'sourceMessageId': source,
  'conversationAnchored': v2,
  'conversationChannelId': v2 ? 'conv-$id' : null,
  'conversationReplyCount': v2 ? 3 : 0,
  'isLegacy': false,
};

Future<(WorkspaceController, _Adapter)> _fixture({
  required bool flag,
  required List<Map<String, dynamic>> tasks,
}) async {
  final a = _Adapter();
  a.routes['POST /auth/login'] = (_) => (
    200,
    {
      'accessToken': 'fixture-only',
      'refreshToken': 'fixture-only',
      'user': {'id': 'alice'},
    },
  );
  a.routes['POST /feature-flags/evaluate'] = (_) => (
    200,
    {
      'evaluations': [
        {'key': 'task_v2_conversations_v0', 'enabled': flag},
      ],
    },
  );
  a.routes['GET /tasks/channel/c1'] = (_) => (200, {'tasks': tasks});
  final client = RaftClient(
    origin: 'https://example.invalid',
    sessionStore: MemorySessionStore(),
    transport: Dio()..httpClientAdapter = a,
  );
  await client.login('fixture', 'fixture');
  client.selectServer('s1');
  final w = WorkspaceController(client);
  w.server = RaftRecord({'id': 's1', 'role': 'owner'});
  w.channel = RaftChannel({
    'id': 'c1',
    'name': 'test',
    'type': 'channel',
    'joined': true,
  });
  w.channels = [w.channel!];
  return (w, a);
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<List<Map<String, dynamic>>> _chat(
  WidgetTester t,
  WorkspaceController w, {
  Size size = const Size(1280, 900),
}) async {
  t.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(t.view.reset);
  w.messageDomain.ledger.switchServer('s1');
  w.messageDomain.ledger.ingest([
    {
      'id': 'm',
      'channelId': 'c1',
      'seq': '1',
      'messageType': 'chat',
      'content': 'Plan the release',
      'senderName': 'Alice',
    },
  ], expectedGeneration: w.messageDomain.ledger.generation);
  w.messageDomain.visibleIds['c1'] = {'m'};
  final opened = <Map<String, dynamic>>[];
  await t.pumpWidget(
    MaterialApp(
      theme: raftTheme(),
      home: Scaffold(
        body: RaftChatView(
          controller: w,
          onTask: (task, _) => opened.add(task),
        ),
      ),
    ),
  );
  await _settle(t);
  return opened;
}

void main() {
  for (final (platform, size) in [
    (TargetPlatform.android, const Size(856, 944)),
    (TargetPlatform.android, const Size(944, 856)),
    (TargetPlatform.linux, const Size(390, 844)),
  ]) {
    final touch = platform == TargetPlatform.android;
    final kind = touch ? PointerDeviceKind.touch : PointerDeviceKind.mouse;
    final variant = TargetPlatformVariant({platform});

    testWidgets('a boxed task press released over prose cancels at $size', (
      t,
    ) async {
      final (w, _) = (await t.runAsync(
        () => _fixture(
          flag: true,
          tasks: [_task('t1', 11, 'todo'), _task('t2', 12, 'backlog')],
        ),
      ))!;
      addTearDown(w.dispose);
      final opened = await _chat(t, w, size: size);
      final body = find.text('Plan the release', findRichText: true);
      final firstChip = find.byKey(const ValueKey('message-task-chip-t1'));
      final secondChip = find.byKey(const ValueKey('message-task-chip-t2'));
      expect(body, findsOneWidget);
      expect(firstChip, findsOneWidget);
      expect(secondChip, findsOneWidget);
      try {
        final prose = t.getRect(body);
        final chip = t.getRect(firstChip);
        final down = Offset(prose.left + 10, chip.top + 1);
        final up = Offset(down.dx, prose.bottom - 1);
        expect(chip.contains(down), isTrue);
        expect(prose.contains(up), isTrue);
        expect((down - up).distance, lessThan(kTouchSlop));
        final gesture = await t.startGesture(down, kind: kind);
        await gesture.moveTo(up);
        await gesture.up();
        await t.pump(const Duration(milliseconds: 300));
        expect(
          opened.map((task) => task['id']),
          isEmpty,
          reason: 'A press on the chip released over prose must cancel.',
        );
        expect(w.threadIdentity, isNull);

        await t.tap(secondChip, kind: kind);
        await t.pump(const Duration(milliseconds: 300));
        expect(opened.map((task) => task['id']), ['t2']);
        expect(w.threadIdentity, isNull);

        final first = t.getRect(firstChip);
        await t.tapAt(Offset(first.center.dx, first.bottom - 1), kind: kind);
        await t.pump(const Duration(milliseconds: 300));
        expect(opened.map((task) => task['id']), ['t2', 't1']);

        if (!touch) {
          await t.sendKeyEvent(LogicalKeyboardKey.enter);
          await t.pump();
          expect(opened.map((task) => task['id']), ['t2', 't1', 't1']);
        }
        opened.clear();
        final taskButton = t.getSemantics(
          find.bySemanticsLabel(RegExp(r'^Open task #11: Task 11')),
        );
        taskButton.owner!.performAction(taskButton.id, SemanticsAction.tap);
        await t.pump();
        expect(opened.map((task) => task['id']), ['t1']);
      } finally {
        await t.pumpWidget(const SizedBox());
      }
    }, variant: variant);
  }

  testWidgets('a mounted task chip shows unread from the followed feed', (
    t,
  ) async {
    final (w, a) = (await t.runAsync(
      () => _fixture(flag: false, tasks: [_task('t1', 11, 'todo')]),
    ))!;
    addTearDown(w.dispose);
    final task = <String, dynamic>{
      'kind': 'task',
      'parentMessageId': null,
      'threadChannelId': 'local-task-conversation',
      'parentChannelId': 'c1',
      'taskId': 't1',
      'taskNumber': 11,
      'taskTitle': 'Task 11',
      'unreadCount': 0,
      'latestActivitySeq': '3',
    };
    a.routes['GET /channels/threads/followed'] = (_) => (
      200,
      {
        'threads': [task],
      },
    );
    await t.runAsync(w.followedThreads.refresh);
    await _chat(t, w);
    expect(find.text('Task 11'), findsOneWidget);
    final unread = find.byKey(const ValueKey('message-task-chip-unread'));
    expect(unread, findsNothing);

    try {
      task.addAll({'unreadCount': 1, 'latestActivitySeq': '4'});
      await t.runAsync(w.followedThreads.refresh);
      expect(w.followedThreads.threads.single['unreadCount'], 1);
      await t.pump();
      expect(unread, findsOneWidget);
      w.followedThreads.acknowledgeTask(
        'local-task-conversation',
        following: false,
      );
      await t.pump();
      expect(unread, findsNothing);
    } finally {
      await t.pumpWidget(const SizedBox());
    }
  });

  testWidgets('task v2: every task created from a message hangs under it, '
      'Backlog included', (t) async {
    final (w, _) = (await t.runAsync(
      () => _fixture(
        flag: true,
        tasks: [_task('t2', 12, 'backlog'), _task('t1', 11, 'todo')],
      ),
    ))!;
    addTearDown(w.dispose);
    final opened = await _chat(t, w);
    final list = find.byType(RaftTaskChipList);
    expect(list, findsOneWidget);
    expect(find.byType(RaftMountedMessageTaskChip), findsNothing);
    // By task number, each with its own conversation's size.
    final rows = t.widget<RaftTaskChipList>(list).tasks;
    expect([for (final r in rows) r.number], [11, 12]);
    expect([for (final r in rows) r.status], ['todo', 'backlog']);
    expect([for (final r in rows) r.replyCount], [3, 3]);
    expect(find.text('Task 11'), findsOneWidget);
    expect(find.text('Backlog'), findsOneWidget);
    await t.tap(find.text('Task 12'));
    await t.pump();
    expect(opened.single['id'], 't2');
    await t.pumpWidget(const SizedBox());
  });

  // A task with no source message hangs under none, so the message it was
  // posted as keeps its single footer chip.
  testWidgets('a Backlog task\'s footer chip says Backlog, not Todo', (
    t,
  ) async {
    final (w, _) = (await t.runAsync(
      () => _fixture(
        flag: true,
        tasks: [_task('t1', 11, 'backlog', v2: false, source: null)],
      ),
    ))!;
    addTearDown(w.dispose);
    await _chat(t, w);
    expect(
      t
          .widget<RaftMountedMessageTaskChip>(
            find.byType(RaftMountedMessageTaskChip),
          )
          .status,
      RaftMessageTaskStatus.backlog,
    );
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a task from an older server lists under its host message', (
    t,
  ) async {
    final (w, _) = (await t.runAsync(
      () => _fixture(flag: true, tasks: [_task('t1', 11, 'todo', v2: false)]),
    ))!;
    addTearDown(w.dispose);
    await _chat(t, w);
    expect(find.byType(RaftTaskChipList), findsOneWidget);
    expect(find.byType(RaftMountedMessageTaskChip), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('task v2 New task is a message: first line title, the rest '
      'description, the chosen status and a reusable source key', (t) async {
    final (w, a) = (await t.runAsync(() => _fixture(flag: true, tasks: [])))!;
    addTearDown(w.dispose);
    var fail = true;
    a.routes['POST /tasks/channel/c1'] = (o) {
      if (fail) {
        fail = false;
        return (500, {'error': 'Temporary failure'});
      }
      return (200, {'tasks': <dynamic>[]});
    };
    await _chat(t, w);
    final context = t.element(find.byType(RaftChatView));
    unawaited(CreateTaskDialog.show(context, controller: w, channelId: 'c1'));
    await _settle(t);
    expect(
      find.byKey(const ValueKey('create-task-message-dialog')),
      findsOneWidget,
    );
    expect(find.text('In #test'), findsOneWidget);
    await t.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('create-task-message')),
        matching: find.byType(EditableText),
      ),
      'Ship it\nwith release notes',
    );
    await t.tap(find.byKey(const ValueKey('create-task-status')));
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('create-task-status-backlog')).last);
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('create-task-submit')));
    await _settle(t);
    // A failed send stays, with the reason; the retry reuses the key so the
    // message the server may have posted is not posted twice.
    expect(
      find.byKey(const ValueKey('create-task-message-dialog')),
      findsOneWidget,
    );
    await t.tap(find.byKey(const ValueKey('create-task-submit')));
    await _settle(t);
    final posts = [
      for (final c in a.calls)
        if (c.method == 'POST' && c.path == '/tasks/channel/c1') c.data as Map,
    ];
    expect(posts, hasLength(2));
    expect(posts.first['tasks'], [
      {'title': 'Ship it', 'description': 'with release notes'},
    ]);
    expect(posts.first['status'], 'backlog');
    expect(posts.first['sourceRandomId'], isA<String>());
    expect(posts.last['sourceRandomId'], posts.first['sourceRandomId']);
    expect(
      find.byKey(const ValueKey('create-task-message-dialog')),
      findsNothing,
    );
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('create from message: the status applies to every title', (
    t,
  ) async {
    final (w, a) = (await t.runAsync(() => _fixture(flag: true, tasks: [])))!;
    addTearDown(w.dispose);
    a.routes['POST /tasks/channel/c1'] = (_) => (200, {'tasks': <dynamic>[]});
    await _chat(t, w);
    final context = t.element(find.byType(RaftChatView));
    unawaited(
      CreateTaskDialog.show(
        context,
        controller: w,
        channelId: 'c1',
        sourceMessage: (id: 'm', senderName: 'Alice', text: 'Plan it'),
      ),
    );
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('create-task-add-row')));
    await t.pump();
    await t.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('create-task-title-1')),
        matching: find.byType(EditableText),
      ),
      'Write notes',
    );
    await t.pump();
    expect(find.text('Status applies to all 2 tasks.'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('create-task-status')));
    await _settle(t);
    await t.tap(
      find.byKey(const ValueKey('create-task-status-in_progress')).last,
    );
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('create-task-submit')));
    await _settle(t);
    final post = a.calls.lastWhere((c) => c.path == '/tasks/channel/c1');
    expect(post.data, {
      'tasks': [
        {'title': 'Plan it', 'sourceMessageId': 'm'},
        {'title': 'Write notes', 'sourceMessageId': 'm'},
      ],
      'status': 'in_progress',
    });
    await t.pumpWidget(const SizedBox());
  });
}
