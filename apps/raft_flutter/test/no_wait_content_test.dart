import 'dart:async';

import 'dart:convert';

import 'package:dio/dio.dart' show RequestOptions;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/attachment_comments_view.dart';
import 'package:raft_flutter/features/attachment_preview_dialog.dart';
import 'package:raft_flutter/features/attachment_preview_gate.dart';
import 'package:raft_flutter/features/attachment_view.dart';
import 'package:raft_flutter/features/source_channel_files_actions.dart';
import 'package:raft_flutter/data/source_channel_files_store.dart';
import 'package:raft_flutter/features/message_action_card.dart';
import 'package:raft_flutter/data/search_memory.dart';
import 'package:raft_flutter/features/message_presentation.dart';
import 'package:raft_flutter/features/resource_view.dart';
import 'package:raft_flutter/features/tasks_page/tasks_list_view.dart';
import 'package:raft_flutter/features/workspace_view.dart';
import 'package:raft_ui/raft_ui.dart';

import 'activity_incremental_refresh_test.dart'
    show ActivityClient, ActivityWorkspace, skeleton;
import 'message_presentation_test.dart' show card, host;
import 'task_snapshot_navigation_test.dart' show taskRow;
import 'support/close_support.dart';
import 'support/search_text.dart';
import 'support/server_tasks_wire.dart';
import 'flutter_test_config.dart' show leakDebt;

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAIAAACQkWg2AAAAGUlEQVR4nGP8V7uCgRTARJLqUQ2jGoaUBgC7qgJDBU0aZAAAAABJRU5ErkJggg==',
);

List<Map<String, dynamic>> _tasks() => [
  for (var n = 12; n > 0; n--) taskRow(n, 'todo'),
];

/// The server Tasks page's lanes and their counts.
final _serverTasks = () {
  final routes = <String, FutureOr<dynamic> Function(RequestOptions)>{};
  serveServerTasks(routes, _tasks);
  return routes;
}();

/// Activity, Saved, Search and Tasks reads that can be held open.
class _Content extends ActivityWorkspace {
  _Content(super.client);
  @override
  Future<dynamic> query(String path, {Map<String, dynamic>? query}) async {
    if (path.startsWith('/tasks/')) {
      final gate = hold;
      if (gate != null) await gate.future;
      final server = _serverTasks['GET $path'];
      if (server != null) {
        return server(RequestOptions(path: path, queryParameters: query));
      }
      final status = query?['status'];
      return {
        'tasks': [
          for (final task in _tasks())
            if (status == null || status == 'todo') task,
        ],
        'next_cursor': null,
      };
    }
    if (path == '/messages/search') {
      final gate = hold;
      if (gate != null) await gate.future;
    }
    return super.query(path, query: query);
  }
}

class _SyncMemory
    implements SearchMemoryStorage, SynchronousSearchMemoryStorage {
  final values = <String, String>{};
  @override
  bool get ready => true;
  @override
  String? readSync(String key) => values[key];
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

MessagePresentation _presentation(
  WorkspaceController w, {
  Map<String, dynamic>? Function(int)? taskByNumber,
  ValueChanged<Map<String, dynamic>>? onOpenTask,
}) => MessagePresentation(
  controller: w,
  message: RaftMessage({
    'id': 'link-host',
    'channelId': 'c1',
    'content': 'see links',
  }),
  onExternalLink: (_) {},
  taskByNumber: taskByNumber,
  onOpenTask: onOpenTask,
);

void main() {
  // Leak debt (dialog notifier): see docs/development.md, Leak tracking.
  leakDebt(const ['ValueNotifier<Map<String, dynamic>?>']);
  group('message links and references open from what is loaded', () {
    testWidgets('computer: and app: references are retired (Web 1.24): '
        'opening one reads nothing and navigates nowhere', (t) async {
      final (w, api) = await mountWorkspace(t, const Size(1280, 800));
      final before = w.section;
      final calls = api.calls.length;
      final external = <String>[];
      final presentation = MessagePresentation(
        controller: w,
        message: RaftMessage({
          'id': 'link-host',
          'channelId': 'c1',
          'content': 'see links',
        }),
        onExternalLink: external.add,
      );
      final context = t.element(find.byType(WorkspaceView));
      await presentation.open(context, 'computer:box1');
      await presentation.open(context, 'app:github');
      await frames(t, 3);
      expect(w.section, before);
      expect(
        api.calls
            .skip(calls)
            .where(
              (c) =>
                  c.path == '/feature-flags/evaluate' ||
                  c.path.endsWith('/apps') ||
                  c.path.endsWith('/machines'),
            ),
        isEmpty,
      );
    });

    testWidgets('a task reference opens its dialog before the task arrives', (
      t,
    ) async {
      final (w, api) = await mountWorkspace(t, const Size(1280, 800));
      final reply = Completer<dynamic>();
      api.routes['GET /tasks/channel/c1/number/7'] = (_) => reply.future;
      final context = t.element(find.byType(WorkspaceView));
      unawaited(_presentation(w).open(context, 'raft-ref://task/7'));
      await frames(t, 4);
      expect(find.text('task #7'), findsOneWidget, reason: 'skeleton dialog');
      reply.complete({
        'task': {'id': 'k7', 'title': 'Ship it', 'status': 'todo'},
      });
      await frames(t, 4);
      expect(find.text('task #7 · Ship it'), findsOneWidget);
    });

    testWidgets('a task reference known to the loaded tasks opens it at once', (
      t,
    ) async {
      final (w, api) = await mountWorkspace(t, const Size(1280, 800));
      Map<String, dynamic>? opened;
      api.hangAll = true;
      unawaited(
        _presentation(
          w,
          taskByNumber: (n) => {'id': 'k$n', 'taskNumber': n, 'title': 'T$n'},
          onOpenTask: (task) => opened = task,
        ).open(t.element(find.byType(WorkspaceView)), 'raft-ref://task/3'),
      );
      await frames(t, 2);
      expect(opened?['id'], 'k3');
      api.hangAll = false;
    });
  });

  group('action cards', () {
    testWidgets('Create channel opens its form without any request', (t) async {
      final (w, api) = await mountWorkspace(t, const Size(1280, 800));
      await t.pumpWidget(
        host(MessageActionCard(controller: w, message: card('channel:create'))),
      );
      await frames(t, 3);
      api.hangAll = true;
      await t.tap(find.text('Create Channel').last);
      await frames(t, 6);
      expect(find.byKey(const ValueKey('field-name')), findsOneWidget);
      api.hangAll = false;
    });
  });

  group('revisiting a page shows what it held, with no loading state', () {
    late ActivityClient client;
    late _Content w;
    setUp(() {
      client = ActivityClient()..user = RaftRecord({'id': 'alice'});
      client.selectServer('s1');
      w = _Content(client)
        ..server = RaftRecord({'id': 's1', 'role': 'owner'})
        ..channels = [
          for (var i = 0; i < 60; i++)
            RaftChannel({'id': 'ch$i', 'name': 'Channel $i', 'joined': true}),
        ];
    });
    tearDown(() async {
      w.dispose();
      await client.dispose();
    });

    Widget page(
      String section, {
      String? channelId,
      String? initialQuery,
      SearchMemoryStore? memory,
    }) => MaterialApp(
      theme: raftTheme(),
      home: RaftDensityScope(
        density: RaftDensity.desktop,
        child: Scaffold(
          body: ResourceView(
            controller: w,
            section: section,
            channelId: channelId,
            initialQuery: initialQuery,
            searchMemory: memory,
            onMessage: (_, _) async {},
          ),
        ),
      ),
    );
    final away = MaterialApp(
      theme: raftTheme(),
      home: const Scaffold(body: SizedBox.expand()),
    );

    bool resourceLoading(WidgetTester t) =>
        (t.state(find.byType(ResourceView)) as dynamic).loading as bool;
    // The server Tasks page is TasksPage, which reads through its own store:
    // its loading state is its skeleton.
    bool tasksPageLoading(WidgetTester t) => find
        .byWidgetPredicate(
          (w) =>
              w is TasksListSkeleton ||
              w.key == const ValueKey('tasks-page-loading'),
        )
        .evaluate()
        .isNotEmpty;

    final cases =
        <(String, Widget Function(), Finder, bool Function(WidgetTester))>[
          (
            'Activity',
            () => page('activity'),
            find.textContaining('Channel 0', findRichText: true),
            resourceLoading,
          ),
          (
            'Saved',
            () => page('saved'),
            find.textContaining('Saved body 0', findRichText: true),
            resourceLoading,
          ),
          (
            'server Tasks',
            () => page('tasks'),
            find.textContaining('Task 12', findRichText: true),
            tasksPageLoading,
          ),
          (
            'channel Tasks',
            () => page('tasks', channelId: 'ch1'),
            find.textContaining('Task 12', findRichText: true),
            resourceLoading,
          ),
          (
            'Search with its query',
            () => page('search', initialQuery: 'body'),
            findSearchText('Search body 0'),
            resourceLoading,
          ),
        ];
    for (final (label, build, content, loading) in cases) {
      testWidgets('$label: the first frame of a revisit is final', (t) async {
        await t.pumpWidget(build());
        await t.pumpAndSettle();
        expect(content, findsWidgets);
        await t.pumpWidget(away);
        await t.pumpAndSettle();

        w.hold = Completer<void>();
        await t.pumpWidget(build());
        expect(loading(t), isFalse, reason: 'first frame is not loading');
        expect(skeleton, findsNothing);
        expect(
          content,
          findsWidgets,
          reason: 'the cached rows are on screen at the first frame',
        );
        await t.pump(const Duration(milliseconds: 16));
        expect(skeleton, findsNothing);
        w.hold!.complete();
        w.hold = null;
        await t.pumpAndSettle();
        expect(content, findsWidgets);
      });
    }

    for (final device in [false, true]) {
      testWidgets(
        'Search restored from ${device ? 'the device' : 'memory'} reopens on '
        'its query and results at the first frame',
        (t) async {
          final storage = _SyncMemory();
          var memory = SearchMemoryStore(storage: storage);
          await t.pumpWidget(
            page('search', initialQuery: 'body', memory: memory),
          );
          await t.pumpAndSettle();
          final content = findSearchText('Search body 0');
          expect(content, findsWidgets);
          await t.pumpWidget(away);
          await t.pumpAndSettle();
          await t.runAsync(memory.flush);
          // A restart reads the same storage with a new store.
          if (device) memory = SearchMemoryStore(storage: storage);

          w.hold = Completer<void>();
          await t.pumpWidget(page('search', memory: memory));
          final dynamic state = t.state(find.byType(ResourceView));
          expect(state.query.text, 'body');
          expect(state.loading, isFalse);
          expect(skeleton, findsNothing);
          expect(content, findsWidgets);
          w.hold!.complete();
          w.hold = null;
          await t.pumpAndSettle();
          expect(content, findsWidgets);
        },
      );
    }
  });

  group('attachments', () {
    testWidgets('a document preview opens before the preview gate answers', (
      t,
    ) async {
      final (w, api) = await mountWorkspace(t, const Size(1280, 800));
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(
            body: AttachmentView(
              controller: w,
              metadata: const {
                'id': 'doc1',
                'filename': 'notes.md',
                'mimeType': 'text/markdown',
              },
            ),
          ),
        ),
      );
      await frames(t, 3);
      api.hangAll = true;
      await t.tap(find.text('notes.md'));
      await frames(t, 4);
      expect(find.byType(AttachmentPreviewDialog), findsOneWidget);
      api.hangAll = false;
    });

    testWidgets('a gate seen disabled before still downloads, not previews', (
      t,
    ) async {
      final (w, api) = await mountWorkspace(t, const Size(1280, 800));
      api.routes['GET /messages/attachment-preview/enabled'] = (_) => {
        'enabled': false,
      };
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(
            body: AttachmentView(
              controller: w,
              metadata: const {
                'id': 'doc1',
                'filename': 'notes.md',
                'mimeType': 'text/markdown',
              },
            ),
          ),
        ),
      );
      await t.runAsync(() => readAttachmentPreviewGate(w));
      expect(knownAttachmentPreviewGate(w), isFalse);
      await t.tap(find.text('notes.md'));
      await frames(t, 6);
      expect(find.byType(AttachmentPreviewDialog), findsNothing);
      await t.pumpWidget(const SizedBox());
      await frames(t, 40);
    });

    testWidgets('the Files lightbox opens before the original arrives', (
      t,
    ) async {
      final (w, _) = await mountWorkspace(t, const Size(1280, 800));
      final original = Completer<SourceChannelImageLease?>();
      var released = 0;
      final context = t.element(find.byType(WorkspaceView));
      final actions = SourceChannelFilesActions(
        controller: w,
        authorized: (_) => true,
        context: () => context,
        acquireImage: (file, authorized, rendition) => original.future,
      );
      addTearDown(actions.dispose);
      unawaited(
        actions.preview(
          const SourceChannelFileEntry(
            {
              'id': 'f1',
              'filename': 'shot.png',
              'mimeType': 'image/png',
              'sizeBytes': 1024,
              'width': 400,
              'height': 300,
            },
            'm1',
            'c1',
            'c1',
            null,
            'channel',
            '2026-06-22T00:00:00Z',
          ),
        ),
      );
      await frames(t, 4);
      expect(find.byType(RaftAttachmentLightbox), findsOneWidget);
      expect(find.byType(RaftTransferPlaceholder), findsOneWidget);
      original.complete(
        SourceChannelImageLease(
          provider: MemoryImage(_png),
          release: () async => released++,
        ),
      );
      await frames(t, 4);
      expect(find.byType(RaftTransferPlaceholder), findsNothing);
      expect(find.byType(Image), findsWidgets);
      Navigator.of(context, rootNavigator: true).pop();
      await frames(t, 20);
      expect(find.byType(RaftAttachmentLightbox), findsNothing);
      expect(released, 1, reason: 'the image is handed back on close');
    });

    testWidgets('attachment comments revisit shows the last read at once', (
      t,
    ) async {
      final (w, api) = await mountWorkspace(t, const Size(1280, 800));
      api.routes['GET /attachments/a1/comments'] = (_) => {
        'comments': [
          {
            'id': 'cm1',
            'senderId': 'bob',
            'senderType': 'user',
            'senderName': 'Bob',
            'content': 'Looks good',
            'createdAt': '2026-06-22T02:30:00.000Z',
          },
        ],
        'viewer': {'canComment': true},
      };
      Widget comments() => MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: AttachmentCommentsView(
            controller: w,
            attachmentId: 'a1',
            filename: 'notes.md',
          ),
        ),
      );
      await t.pumpWidget(comments());
      await frames(t, 4);
      expect(find.text('Looks good'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      api.hangAll = true;
      await t.pumpWidget(comments());
      expect(find.text('Looks good'), findsOneWidget, reason: 'first frame');
      api.hangAll = false;
      await t.pumpWidget(const SizedBox());
      await frames(t, 40);
    });
  });
}
