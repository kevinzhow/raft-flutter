import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import 'support/server_tasks_wire.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/resource_view.dart';
import 'package:raft_flutter/features/task_surface.dart';
import 'package:raft_ui/test_themes.dart';

import 'flutter_test_config.dart' show leakDebt;
import 'support/search_text.dart';

class _Adapter implements HttpClientAdapter {
  final calls = <RequestOptions>[];
  final statuses = <String, int>{};
  final routes = <String, FutureOr<dynamic> Function(RequestOptions)>{};
  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) async {
    calls.add(o);
    final route = routes['${o.method} ${o.path}'];
    return ResponseBody.fromString(
      jsonEncode(
        route == null ? {'error': 'Unexpected request'} : await route(o),
      ),
      route == null ? 404 : statuses['${o.method} ${o.path}'] ?? 200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _EventsClient extends RaftClient {
  _EventsClient({
    required super.origin,
    required super.sessionStore,
    required super.transport,
  });
  final forwarded = StreamController<RaftEvent>.broadcast(sync: true);
  @override
  Stream<RaftEvent> get events => forwarded.stream;
  @override
  Future<void> dispose() async {
    await forwarded.close();
    await super.dispose();
  }
}

class _Workspace extends WorkspaceController {
  _Workspace(super.client);
  int refreshes = 0;
  @override
  Future<void> refreshUnread() async {
    refreshes++;
  }
}

Future<(_Workspace, _Adapter)> _fixture() async {
  final adapter = _Adapter();
  adapter.routes['POST /auth/login'] = (_) => {
    'accessToken': '_fixture',
    'refreshToken': '_fixture',
    'user': {'id': 'alice'},
  };
  final client = _EventsClient(
    origin: 'https://example.invalid',
    sessionStore: MemorySessionStore(),
    transport: Dio()..httpClientAdapter = adapter,
  );
  await client.login('_fixture', '_fixture');
  client.selectServer('s1');
  final w = _Workspace(client);
  w.server = RaftRecord({'id': 's1', 'role': 'owner'});
  w.channels = [
    RaftChannel({
      'id': 'c1',
      'name': 'Private channel',
      'joined': true,
      'isPrivate': true,
    }),
  ];
  return (w, adapter);
}

Widget _host(
  _Workspace w,
  String section, {
  String? channelId,
  bool dark = false,
}) => MaterialApp(
  theme: raftTheme(dark: dark),
  home: Scaffold(
    body: ResourceView(
      controller: w,
      section: section,
      channelId: channelId,
      onMessage: (_, _) async {},
    ),
  ),
);
void _role(_Workspace w, String next) {
  w.server = RaftRecord({'id': 's1', 'role': next});
  w.notifyListeners();
}

final task = <String, dynamic>{
  'id': 't1',
  'taskNumber': 1,
  'title': 'Private task',
  'description': 'Private details',
  'channelId': 'c1',
  'channelName': 'Private channel',
  'status': 'todo',
  'createdById': 'alice',
  'createdByType': 'user',
  'createdByName': 'Alice',
};
void _taskRoutes(_Workspace w, _Adapter a) {
  a.routes['GET /servers/s1/members'] = (_) => <dynamic>[];
  a.routes['GET /agents'] = (_) => <dynamic>[];
  serveServerTasks(
    a.routes,
    () => w.server?.string('role') == 'guest' || w.channels.isEmpty
        ? []
        : [task],
  );
  // The channel's Tasks tab reads the channel's own list (ResourceView
  // `taskPath`); the server-wide page is the v2 TasksPage.
  a.routes['GET /tasks/channel/c1'] = (o) {
    final rows = w.server?.string('role') == 'guest' || w.channels.isEmpty
        ? <Map<String, dynamic>>[]
        : [task];
    final status = o.queryParameters['status'] as String?;
    return {
      'tasks': [
        for (final row in rows)
          if (status == null || status.split(',').contains(row['status'])) row,
      ],
      'next_cursor': null,
    };
  };
  a.routes['GET /tasks/channel/c1/number/1'] = (_) => {'task': task};
  a.routes['GET /tasks/t1/history'] = (_) => {'events': <dynamic>[]};
}

void main() {
  // Leak debt (open task dialog): see docs/development.md, Leak tracking.
  leakDebt(const ['TaskSurfaceController']);
  for (final dark in raftThemeMatrix([false, true])) {
    testWidgets(
      '[K10a] immediate task dialog while both requests are held ${dark ? 'dark' : 'light'}',
      (tester) async {
        final (w, a) = (await tester.runAsync(_fixture))!;
        addTearDown(w.dispose);
        _taskRoutes(w, a);
        final details = Completer<dynamic>(), history = Completer<dynamic>();
        a.routes['GET /tasks/channel/c1/number/1'] = (_) => details.future;
        a.routes['GET /tasks/t1/history'] = (_) => history.future;
        await tester.pumpWidget(_host(w, 'tasks', dark: dark));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Private task'));
        await tester.pump();
        // MainLayout.tsx1132–1195 mounts TaskModalHead independently of
        // task-history loading; the 24/16 skeleton is only lazy-module fallback.
        expect(find.byType(SourceTaskSurface), findsOneWidget);
        expect(find.byKey(const ValueKey('task-modal-title')), findsOneWidget);
        expect(find.text('History'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('task-modal-description')),
          findsOneWidget,
        );
        details.complete({'task': task});
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1));
        expect(find.byType(SourceTaskSurface), findsOneWidget);
        expect(find.text('History'), findsOneWidget);
        history.complete({
          'events': [
            {'eventType': 'created', 'actorName': 'Alice'},
          ],
        });
        await tester.pumpAndSettle();
        expect(find.byType(SourceTaskSurface), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(SourceTaskSurface),
            matching: find.text('Private details'),
          ),
          findsOneWidget,
        );
        expect(find.text('History'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('task-properties-history')));
        await tester.pumpAndSettle();
        expect(find.text('Created task'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets(
      '[K10c] closing a pending task rejects late details ${dark ? 'dark' : 'light'}',
      (tester) async {
        final (w, a) = (await tester.runAsync(_fixture))!;
        addTearDown(w.dispose);
        _taskRoutes(w, a);
        final details = Completer<dynamic>();
        a.routes['GET /tasks/channel/c1/number/1'] = (_) => details.future;
        await tester.pumpWidget(_host(w, 'tasks', dark: dark));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Private task'));
        await tester.pump();
        expect(find.byType(SourceTaskSurface), findsOneWidget);
        await tester.tap(find.byTooltip('Close task'));
        await tester.pumpAndSettle();
        details.complete({'task': task});
        await tester.pumpAndSettle();
        expect(find.byType(SourceTaskSurface), findsNothing);
        expect(
          find.descendant(
            of: find.byType(SourceTaskSurface),
            matching: find.text('Private details'),
          ),
          findsNothing,
        );
        expect(a.calls.where((o) => o.path.endsWith('/history')), isEmpty);
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets(
      '[K10c] revocation closes a pending task before late lookup ${dark ? 'dark' : 'light'}',
      (tester) async {
        final (w, a) = (await tester.runAsync(_fixture))!;
        addTearDown(w.dispose);
        _taskRoutes(w, a);
        final details = Completer<dynamic>();
        a.routes['GET /tasks/channel/c1/number/1'] = (_) => details.future;
        await tester.pumpWidget(_host(w, 'tasks', dark: dark));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Private task'));
        await tester.pump();
        expect(find.byType(SourceTaskSurface), findsOneWidget);
        w.channels = [];
        w.notifyListeners();
        await tester.pumpAndSettle();
        expect(find.byType(SourceTaskSurface), findsNothing);
        details.complete({'task': task});
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(SourceTaskSurface),
            matching: find.text('Private details'),
          ),
          findsNothing,
        );
        expect(a.calls.where((o) => o.path.endsWith('/history')), isEmpty);
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets(
      'pending task history failure remains an error ${dark ? 'dark' : 'light'}',
      (tester) async {
        final (w, a) = (await tester.runAsync(_fixture))!;
        addTearDown(w.dispose);
        _taskRoutes(w, a);
        final history = Completer<dynamic>();
        a.routes['GET /tasks/t1/history'] = (_) => history.future;
        a.statuses['GET /tasks/t1/history'] = 500;
        await tester.pumpWidget(_host(w, 'tasks', dark: dark));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Private task'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1));
        expect(find.byType(SourceTaskSurface), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('task-properties-history')));
        await tester.pump();
        history.complete({'error': 'History failed'});
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('task-history-error')),
          findsOneWidget,
        );
        expect(find.text('History'), findsOneWidget);
        expect(
          (tester.state(find.byType(ResourceView)) as dynamic).error,
          isNull,
        );
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets(
      'closed task discards late history failure ${dark ? 'dark' : 'light'}',
      (tester) async {
        final (w, a) = (await tester.runAsync(_fixture))!;
        addTearDown(w.dispose);
        _taskRoutes(w, a);
        final history = Completer<dynamic>();
        a.routes['GET /tasks/t1/history'] = (_) => history.future;
        a.statuses['GET /tasks/t1/history'] = 500;
        await tester.pumpWidget(_host(w, 'tasks', dark: dark));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Private task'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1));
        await tester.tap(find.byTooltip('Close task'));
        await tester.pumpAndSettle();
        history.complete({'error': 'Late history failed'});
        await tester.pumpAndSettle();
        expect(find.byType(SourceTaskSurface), findsNothing);
        expect(
          (tester.state(find.byType(ResourceView)) as dynamic).error,
          isNull,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'authority changes close private task filter menus and reject a stale Activity action',
    (tester) async {
      final (w, a) = (await tester.runAsync(_fixture))!;
      addTearDown(w.dispose);
      _taskRoutes(w, a);
      // The task filter menus are the channel Tasks tab's toolbar; the
      // server-wide page has the v2 toolbar (tasks_page_toolbar_test).
      await tester.pumpWidget(_host(w, 'tasks', channelId: 'c1'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Filter tasks by creator'));
      await tester.pumpAndSettle();
      final popup = find.byKey(
        const ValueKey('task-selection-creator-popover'),
      );
      expect(popup, findsOneWidget);
      expect(find.text('Created by me'), findsOneWidget);
      _role(w, 'guest');
      await tester.pumpAndSettle();
      expect(popup, findsNothing);
      expect(find.text('Created by me'), findsNothing);
      a.routes['GET /channels/inbox'] = (_) => {
        'items': <dynamic>[],
        'hasMore': false,
        'totalUnreadCount': 1,
      };
      _role(w, 'owner');
      await tester.pumpWidget(_host(w, 'activity'));
      await tester.pumpAndSettle();
      final action = tester.widget<RaftInteractive>(
        find.byWidgetPredicate(
          (widget) =>
              widget is RaftInteractive &&
              widget.semanticLabel == 'Mark all read',
        ),
      );
      _role(w, 'member');
      await tester.pumpAndSettle();
      action.onPressed!();
      await tester.pumpAndSettle();
      expect(
        a.calls.where((o) => o.path == '/channels/inbox/read-all'),
        isEmpty,
      );
    },
  );

  testWidgets(
    'Source task properties retain creator facts without inventing a Delete control',
    (tester) async {
      final (w, a) = (await tester.runAsync(_fixture))!;
      addTearDown(w.dispose);
      _role(w, 'member');
      _taskRoutes(w, a);
      await tester.pumpWidget(_host(w, 'tasks'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Private task'));
      await tester.pumpAndSettle();
      // TaskModalHead.tsx/TaskProperties.tsx: creator is a fact, not a
      // modal Delete/Claim/Release action. Server delete authority is unchanged.
      expect(find.text('@Alice'), findsOneWidget);
      expect(find.text('Delete'), findsNothing);
      expect(a.calls.where((c) => c.method == 'DELETE'), isEmpty);
    },
  );

  testWidgets(
    'a mounted channel membership event clears private rows before authorization refresh completes',
    (tester) async {
      final (w, a) = (await tester.runAsync(_fixture))!;
      addTearDown(w.dispose);
      final replacement = Completer<dynamic>(), channels = Completer<dynamic>();
      var first = true;
      a.routes['GET /channels/saved'] = (_) {
        if (first) {
          first = false;
          return {
            'saved': [
              {
                'messageId': 'm1',
                'channelId': 'c1',
                'content': 'Private saved body',
              },
            ],
            'hasMore': false,
          };
        }
        return replacement.future;
      };
      a.routes['GET /channels'] = (_) => channels.future;
      a.routes['GET /channels/dm'] = (_) => channels.future;
      await tester.pumpWidget(_host(w, 'saved'));
      await tester.pumpAndSettle();
      (w.client as _EventsClient).forwarded.add(
        const RaftEvent('channel:members-updated', {'channelId': 'c1'}),
      );
      await tester.pump();
      expect(find.text('Private saved body'), findsNothing);
      replacement.complete({'saved': <dynamic>[], 'hasMore': false});
      channels.complete(<dynamic>[]);
      await tester.pumpAndSettle();
    },
  );
  testWidgets(
    'late task board lane pagination cannot repopulate revoked rows',
    (tester) async {
      final (w, a) = (await tester.runAsync(_fixture))!;
      addTearDown(w.dispose);
      _taskRoutes(w, a);
      final page = Completer<dynamic>();
      a.routes['GET /tasks/channel/c1'] = (o) {
        if (o.queryParameters['cursor'] != null) return page.future;
        final visible =
            w.server?.string('role') == 'owner' &&
            (o.queryParameters['status'] == null ||
                o.queryParameters['status'] == 'todo');
        return {
          'tasks': visible ? [task] : <dynamic>[],
          'next_cursor': visible && o.queryParameters['status'] != null
              ? 'next'
              : null,
        };
      };
      await tester.pumpWidget(_host(w, 'tasks', channelId: 'c1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Board'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Load more'));
      await tester.pump();
      _role(w, 'guest');
      await tester.pumpAndSettle();
      page.complete({
        'tasks': [
          {...task, 'id': 't2', 'title': 'Late board private task'},
        ],
        'next_cursor': null,
      });
      await tester.pumpAndSettle();
      expect(find.text('Late board private task'), findsNothing);
      expect(find.text('Private task'), findsNothing);
    },
  );

  testWidgets(
    'same-generation role change clears saved rows and rejects late pagination',
    (tester) async {
      final (w, a) = (await tester.runAsync(_fixture))!;
      addTearDown(w.dispose);
      final page = Completer<dynamic>(), replacement = Completer<dynamic>();
      a.routes['GET /channels/saved'] = (o) =>
          w.server?.string('role') != 'owner'
          ? replacement.future
          : o.queryParameters['offset'] == 0
          ? {
              'saved': [
                {
                  'messageId': 'm1',
                  'channelId': 'c1',
                  'content': 'Private saved body',
                },
              ],
              'hasMore': true,
            }
          : page.future;
      await tester.pumpWidget(_host(w, 'saved'));
      await tester.pumpAndSettle();
      expect(find.text('Private saved body'), findsOneWidget);
      // SavedPanel pages by infinite scroll: the sentinel already requested
      // the next page.
      final generation = w.client.generation;
      _role(w, 'member');
      await tester.pump();
      expect(w.client.generation, generation);
      expect(find.text('Private saved body'), findsNothing);
      page.complete({
        'saved': [
          {'messageId': 'm2', 'content': 'Late private body'},
        ],
        'hasMore': false,
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.text('Late private body'), findsNothing);
      replacement.complete({'saved': <dynamic>[], 'hasMore': false});
      await tester.pumpAndSettle();
    },
  );
  testWidgets(
    'channel revocation rejects late task details before history lookup or modal',
    (tester) async {
      final (w, a) = (await tester.runAsync(_fixture))!;
      addTearDown(w.dispose);
      _taskRoutes(w, a);
      final details = Completer<dynamic>();
      a.routes['GET /tasks/channel/c1/number/1'] = (_) => details.future;
      await tester.pumpWidget(_host(w, 'tasks', channelId: 'c1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Private task'));
      await tester.pump();
      w.channels = [];
      w.notifyListeners();
      await tester.pumpAndSettle();
      details.complete({'task': task});
      await tester.pumpAndSettle();
      expect(find.text('Private task'), findsNothing);
      expect(find.text('Private details'), findsNothing);
      expect(a.calls.where((o) => o.path.endsWith('/history')), isEmpty);
      expect(find.byType(SourceTaskSurface), findsNothing);
    },
  );
  testWidgets(
    'late task assignee lookup cannot open private people under downgraded role',
    (tester) async {
      final (w, a) = (await tester.runAsync(_fixture))!;
      addTearDown(w.dispose);
      _taskRoutes(w, a);
      final people = Completer<dynamic>();
      a.routes['GET /channels/c1/members'] = (_) => people.future;
      await tester.pumpWidget(_host(w, 'tasks'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Private task'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('task-properties-assignee')));
      await tester.pump();
      _role(w, 'guest');
      await tester.pumpAndSettle();
      people.complete({
        'humans': [
          {'id': 'private-person', 'displayName': 'Private colleague'},
        ],
        'agents': <dynamic>[],
      });
      await tester.pumpAndSettle();
      expect(find.text('Private colleague'), findsNothing);
      expect(find.byType(SimpleDialog), findsNothing);
      expect(a.calls.where((o) => o.method == 'PATCH'), isEmpty);
    },
  );
  testWidgets(
    'task creation form closes on channel authority change and retained submit cannot mutate',
    (tester) async {
      final (w, a) = (await tester.runAsync(_fixture))!;
      addTearDown(w.dispose);
      _taskRoutes(w, a);
      await tester.pumpWidget(_host(w, 'tasks', channelId: 'c1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New task'));
      await tester.pumpAndSettle();
      // Without a source message a task is a message the person sends (Web
      // CreateTaskDialog.tsx:45-52 picks CreateTaskMessageDialog).
      final form = find.byType(RaftCreateTaskMessageDialogView);
      final submit = tester
          .widget<RaftCreateTaskMessageDialogView>(form)
          .onSubmit;
      await tester.enterText(
        find.descendant(of: form, matching: find.byType(EditableText)).first,
        'Private task from the form',
      );
      await tester.pump();
      w.channels = [
        RaftChannel({
          'id': 'c1',
          'name': 'Private channel',
          'joined': false,
          'isPrivate': true,
        }),
      ];
      w.notifyListeners();
      await tester.pumpAndSettle();
      expect(form, findsNothing);
      // The form is gone, so its Send has nothing to send with: it neither
      // posts nor raises (Web CreateTaskMessageDialog.tsx:66 leaves a submit
      // it cannot complete alone).
      await Future.sync(submit);
      await tester.pumpAndSettle();
      expect(
        a.calls.where(
          (o) => o.method == 'POST' && o.path.startsWith('/tasks/'),
        ),
        isEmpty,
      );
    },
  );
  testWidgets(
    'old accepted mutation cannot refresh or reload the next authority',
    (tester) async {
      final (w, a) = (await tester.runAsync(_fixture))!;
      addTearDown(w.dispose);
      final mutation = Completer<dynamic>();
      a.routes['GET /channels/saved'] = (_) => {
        'saved': w.server?.string('role') == 'owner'
            ? [
                {
                  'messageId': 'm1',
                  'channelId': 'c1',
                  'content': 'Private saved body',
                },
              ]
            : <dynamic>[],
        'hasMore': false,
      };
      a.routes['DELETE /channels/saved/m1'] = (_) => mutation.future;
      await tester.pumpWidget(_host(w, 'saved'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(RaftSavedToggle));
      await tester.pump();
      _role(w, 'member');
      await tester.pumpAndSettle();
      mutation.complete({'ok': true});
      await tester.pumpAndSettle();
      expect(w.refreshes, 0);
      expect(a.calls.where((o) => o.path == '/channels/saved'), hasLength(2));
      expect(find.text('Private saved body'), findsNothing);
    },
  );
  testWidgets(
    'empty search clears previous results and channel revocation clears an open task modal',
    (tester) async {
      final (w, a) = (await tester.runAsync(_fixture))!;
      addTearDown(w.dispose);
      a.routes['GET /messages/search'] = (_) => {
        'results': [
          {'id': 'm1', 'channelId': 'c1', 'content': 'Private search match'},
        ],
        'hasMore': false,
      };
      await tester.pumpWidget(_host(w, 'search'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'private');
      await tester.pump(const Duration(milliseconds: 210));
      await tester.pumpAndSettle();
      final match = findSearchText('Private search match');
      expect(match, findsOneWidget);
      await tester.enterText(find.byType(TextField), '');
      await tester.pump(const Duration(milliseconds: 210));
      await tester.pumpAndSettle();
      expect(match, findsNothing);
      _taskRoutes(w, a);
      await tester.pumpWidget(_host(w, 'tasks'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Private task'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(SourceTaskSurface),
          matching: find.text('Private details'),
        ),
        findsOneWidget,
      );
      w.channels = [];
      w.notifyListeners();
      await tester.pumpAndSettle();
      expect(find.text('Private details'), findsNothing);
      expect(find.byType(SourceTaskSurface), findsNothing);
    },
  );
}
