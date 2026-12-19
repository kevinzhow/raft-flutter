import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/source_activity_unread_store.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/resource_view.dart';
import 'package:raft_flutter/features/workspace_view.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'activity_incremental_refresh_test.dart'
    show
        ActivityClient,
        ActivityWorkspace,
        activityFixture,
        channelRow,
        shown,
        skeleton;
import 'support/app_services_fixture.dart';

void _remoteDone(
  ActivityWorkspace workspace,
  String id,
  String? position, {
  String server = 's1',
  String kind = 'channel',
  bool done = true,
}) {
  (workspace.client as ActivityClient).emit('activity_done:updated', {
    'serverId': server,
    'rowKind': kind,
    'rowId': id,
    'done': done,
    'position': position,
  });
}

void main() {
  Future<(ActivityWorkspace, SourceActivityUnreadStore, dynamic)> mountOwned(
    WidgetTester tester, {
    void Function(int?)? onUnreadAccepted,
  }) async {
    final (_, workspace) = (await tester.runAsync(() async {
      final fixture = activityFixture();
      await fixture.$1.login('fixture', 'fixture');
      return fixture;
    }))!;
    addTearDown(workspace.dispose);
    final store = workspace.activityUnread;
    final boot = store.refresh();
    await tester.pump();
    await boot;
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: ResourceView(
            controller: workspace,
            section: 'activity',
            onMessage: (_, _) async {},
            onActivityUnreadAccepted: onUnreadAccepted,
            onActivityWindowAccepted:
                (window, {firstPage = false, local = false}) {
                  if (window != null) {
                    store.acceptWindow(
                      window,
                      scope: store.scope,
                      firstPage: firstPage,
                      local: local,
                    );
                  }
                },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (workspace, store, tester.state(find.byType(ResourceView)));
  }

  testWidgets('remote Done drops a row only reached by paging', (tester) async {
    final (workspace, store, state) = await mountOwned(tester);
    workspace.inbox[45] = channelRow(45, unread: 3, seq: 1046);
    await state.load();
    await state.load(append: true);
    await tester.pumpAndSettle();
    expect(state.rows, hasLength(60));
    expect(store.totalUnreadCount, 5);
    final reads = workspace.inboxQueries.length;
    _remoteDone(workspace, 'ch45', '1046');
    await tester.pumpAndSettle();
    expect(
      (state.rows as List).map((r) => r['channelId']),
      isNot(contains('ch45')),
    );
    expect(state.totalCount, 59);
    expect(store.totalUnreadCount, 2);
    expect(workspace.inboxQueries, hasLength(reads));
  });

  testWidgets('remote Done follows the visible filtered list', (tester) async {
    final (workspace, store, state) = await mountOwned(tester);
    state.filter = 'mentions';
    workspace.inbox = [
      channelRow(40, unread: 2, seq: 1030),
      channelRow(3, unread: 1),
    ];
    await state.load();
    await tester.pumpAndSettle();
    expect(shown('Preview 40'), findsOneWidget);
    _remoteDone(workspace, 'ch40', '1030');
    await tester.pumpAndSettle();
    expect(shown('Preview 40'), findsNothing);
    expect(state.totalCount, 1);
    expect(state.totalUnreadCount, 1);
    expect(store.totalUnreadCount, 1);
    await state.load(keep: true);
    await tester.pumpAndSettle();
    expect(shown('Preview 40'), findsNothing);
  });

  testWidgets(
    'remote Done does not move a first-page row into the retained tail',
    (tester) async {
      final (workspace, store, state) = await mountOwned(tester);
      workspace.inbox[0] = channelRow(0, unread: 1, seq: 1010);
      await state.load();
      await state.load(append: true);
      await tester.pumpAndSettle();
      expect(state.rows, hasLength(60));
      expect(state.rows.first['channelId'], 'ch0');
      _remoteDone(workspace, 'ch0', '1010');
      await tester.pumpAndSettle();
      final rows = (state.rows as List).cast<Map>();
      expect(rows.map((row) => row['channelId']), [
        for (var i = 1; i < 60; i++) 'ch$i',
      ]);
      expect(store.totalUnreadCount, 2);
    },
  );

  testWidgets('remote Done drops a read row kept in the Unread visit', (
    tester,
  ) async {
    final (workspace, store, state) = await mountOwned(tester);
    final covered = channelRow(3, unread: 2, seq: 1030);
    final other = channelRow(4, unread: 1, seq: 1040);
    workspace.inbox = [covered, other];
    await state.load();
    state.filter = 'unread';
    await state.load();
    await tester.pumpAndSettle();
    state.activityUnreadSnapshots.noteRead(['channel:ch3']);
    workspace.inbox = [other];
    await state.load(keep: true);
    await tester.pumpAndSettle();
    expect(state.activityUnreadSnapshots.current.kept, contains('channel:ch3'));
    expect(shown('Preview 3'), findsOneWidget);

    _remoteDone(workspace, 'ch3', '1030');
    await tester.pumpAndSettle();
    expect(store.totalUnreadCount, 1);
    expect(shown('Preview 3'), findsNothing);
    await state.load(keep: true);
    await tester.pumpAndSettle();
    expect(shown('Preview 3'), findsNothing);
    expect(shown('Preview 4'), findsOneWidget);
  });

  testWidgets('stale Activity facets cannot restore the remote Done total', (
    tester,
  ) async {
    final totals = <int?>[];
    final (workspace, store, state) = await mountOwned(
      tester,
      onUnreadAccepted: totals.add,
    );
    workspace.inbox = [
      channelRow(3, unread: 2, seq: 1030),
      channelRow(4, unread: 1, seq: 1040),
    ];
    await state.load();
    _remoteDone(workspace, 'ch3', '1030');
    await tester.pumpAndSettle();
    expect(store.totalUnreadCount, 1);
    totals.clear();
    await state.loadActivityFacets(state.authority);
    expect(totals, [1]);
  });

  testWidgets(
    'remote Done drops one held row and fences a stale inbox answer',
    (tester) async {
      final (workspace, store, state) = await mountOwned(tester);
      const covered = '9007199254740993';
      workspace.inbox = [
        {...channelRow(3, unread: 2), 'latestActivitySeq': covered},
        channelRow(4, unread: 1),
      ];
      await state.load();
      await tester.pumpAndSettle();
      expect(shown('Preview 3'), findsOneWidget);
      expect(store.totalUnreadCount, 3);
      final reads = workspace.inboxQueries.length;

      _remoteDone(workspace, 'ch3', covered);
      _remoteDone(workspace, 'ch3', covered);
      await tester.pumpAndSettle();
      expect(shown('Preview 3'), findsNothing);
      expect(shown('Preview 4'), findsOneWidget);
      expect(store.totalUnreadCount, 1);
      expect(workspace.inboxQueries, hasLength(reads));

      await state.load(keep: true);
      await tester.pumpAndSettle();
      expect(shown('Preview 3'), findsNothing);
      expect(store.totalUnreadCount, 1);

      workspace.inbox[0]['latestActivitySeq'] = '9007199254740994';
      await state.load(keep: true);
      await tester.pumpAndSettle();
      expect(shown('Preview 3'), findsOneWidget);
      expect(store.totalUnreadCount, 3);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'remote Done respects sequence, joint domain and server identity',
    (tester) async {
      final (workspace, store, state) = await mountOwned(tester);
      workspace.inbox = [
        channelRow(3, unread: 2, seq: 1030),
        {...channelRow(4, unread: 1, seq: 1010), 'channelType': 'joint'},
        channelRow(5, unread: 1, seq: 1001),
      ];
      await state.load();
      await tester.pumpAndSettle();
      final reads = workspace.inboxQueries.length;

      _remoteDone(workspace, 'ch3', '1029');
      _remoteDone(workspace, 'ch4', null);
      _remoteDone(workspace, 'ch5', '1008', server: 'other');
      _remoteDone(workspace, 'ch5', '01');
      await tester.pumpAndSettle();

      expect(shown('Preview 3'), findsOneWidget);
      expect(shown('Preview 4'), findsOneWidget);
      expect(shown('Preview 5'), findsOneWidget);
      expect(store.totalUnreadCount, 4);
      expect(workspace.inboxQueries, hasLength(reads));
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('remote Undo lets the next inbox answer restore the held row', (
    tester,
  ) async {
    final (workspace, store, state) = await mountOwned(tester);
    workspace.inbox = [channelRow(3, unread: 2, seq: 1030)];
    await state.load();
    await tester.pumpAndSettle();
    _remoteDone(workspace, 'ch3', '1030');
    await tester.pumpAndSettle();
    expect(shown('Preview 3'), findsNothing);
    final reads = workspace.inboxQueries.length;

    _remoteDone(workspace, 'ch3', null, kind: 'dm', done: false);
    await tester.pumpAndSettle();
    expect(workspace.inboxQueries, hasLength(reads));
    await state.load(keep: true);
    await tester.pumpAndSettle();
    expect(shown('Preview 3'), findsOneWidget);
    expect(store.totalUnreadCount, 2);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a disposed session cannot recreate its Activity store', (
    tester,
  ) async {
    final (_, workspace) = activityFixture();
    workspace.dispose();
    try {
      expect(() => workspace.activityUnread, throwsStateError);
      expect(workspace.activityUnreadIfBound, isNull);
    } finally {
      // Retire the old implementation's incorrectly recreated projection too.
      workspace.activityUnreadIfBound?.dispose();
    }
  });

  testWidgets('a disposed presentation cannot borrow a live session store', (
    tester,
  ) async {
    final (_, workspace) = activityFixture();
    addTearDown(workspace.dispose);
    final store = workspace.activityUnread;
    final mirror = WorkspaceController(
      workspace.client,
      presentationSource: workspace,
      ownsClient: false,
    );
    mirror.dispose();
    expect(() => mirror.activityUnread, throwsStateError);
    expect(mirror.activityUnreadIfBound, isNull);
    expect(workspace.activityUnreadIfBound, same(store));
  });

  for (final phone in [false, true]) {
    testWidgets(
      '${phone ? 'phone' : 'desktop'} page refresh replaces the session first page before remount',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = phone
            ? const Size(390, 844)
            : const Size(1440, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final (_, workspace) = (await tester.runAsync(() async {
          final fixture = activityFixture();
          await fixture.$1.login('fixture', 'fixture');
          return fixture;
        }))!;
        addTearDown(workspace.dispose);
        workspace
          ..loading = false
          ..section = 'activity'
          ..inbox = [channelRow(9, unread: 3)];
        final store = workspace.activityUnread;
        final boot = store.refresh();
        await tester.pump();
        await boot;
        workspace.inbox = [channelRow(10, unread: 4)];
        Widget page() => MaterialApp(
          theme: raftTheme(),
          home: withAppServices(
            WorkspaceView(
              controller: workspace,
              appearance: const RaftAppearance(),
              onAppearance: (_) async {},
              onLogout: () async {},
            ),
          ),
        );

        await tester.pumpWidget(page());
        await tester.pumpAndSettle();
        expect(shown('Preview 10'), findsOneWidget);
        expect(store.acceptedRows.single['channelId'], 'ch10');
        await tester.pumpWidget(const SizedBox());
        // Evict page-local presentation state. The session cache must still
        // own the latest accepted first page and survive this eviction.
        workspace.resourceSnapshots.clear();
        final gate = workspace.hold = Completer<void>();
        try {
          await tester.pumpWidget(page());
          expect(shown('Preview 10'), findsOneWidget);
          expect(shown('Preview 9'), findsNothing);
          expect(skeleton, findsNothing);
          expect(store.windowSince(0)!['items'].single['channelId'], 'ch10');
        } finally {
          gate.complete();
          workspace.hold = null;
          await tester.pumpAndSettle();
          await tester.pumpWidget(const SizedBox());
        }
      },
    );
  }

  testWidgets('default Activity accepts one canonical window per owned event', (
    tester,
  ) async {
    final (client, workspace) = (await tester.runAsync(() async {
      final fixture = activityFixture();
      await fixture.$1.login('fixture', 'fixture');
      return fixture;
    }))!;
    addTearDown(workspace.dispose);
    workspace.inbox = [channelRow(3, unread: 2)];
    final store = workspace.activityUnread..start();
    // The realtime read is throttled from the last read on the store's clock.
    SourceActivityUnreadStore.clock = tester.binding.clock.now;
    addTearDown(() => SourceActivityUnreadStore.clock = DateTime.now);
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: ResourceView(
            controller: workspace,
            section: 'activity',
            onMessage: (_, _) async {},
            onActivityWindowAccepted:
                (window, {firstPage = false, local = false}) {
                  if (window != null) {
                    store.acceptWindow(
                      window,
                      scope: store.scope,
                      firstPage: firstPage,
                      local: local,
                    );
                  }
                },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    var acceptances = 0;
    store.addListener(() => acceptances++);
    final before = workspace.inboxQueries.length;
    workspace.inbox = [channelRow(3, unread: 5, seq: 5000)];
    client.emit('message:new', {
      'id': 'm3',
      'channelId': 'ch3',
      'seq': 5000,
      'senderId': 'bob',
      'senderType': 'user',
    });
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pumpAndSettle();
    expect(workspace.inboxQueries, hasLength(before + 1));
    expect(store.totalUnreadCount, 5);
    expect(acceptances, 1);
    final dynamic state = tester.state(find.byType(ResourceView));
    expect(state.totalUnreadCount, 5);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'filtered and appended windows cannot replace the default cache',
    (tester) async {
      final (workspace, store, state) = await mountOwned(tester);
      final serial = store.windowSerial;
      state.filter = 'unread';
      await state.load();
      expect(store.windowSerial, serial);
      expect(workspace.inboxQueries.last['filter'], 'unread');
      state.filter = 'all';
      await state.load();
      final firstPage = store.windowSince(0)!;
      final firstPageSerial = store.windowSerial;
      await state.load(append: true);
      expect(state.rows, hasLength(60));
      expect(workspace.inboxQueries.last['offset'], 50);
      expect(store.windowSerial, firstPageSerial);
      expect(store.windowSince(0), firstPage);

      workspace.inbox[0] = {
        ...workspace.inbox[0],
        'lastMessagePreview': 'Updated',
      };
      await state.load(keep: true);
      expect(workspace.inboxQueries.last['limit'], 60);
      expect(state.rows, hasLength(60));
      final window = store.windowSince(0)!;
      expect(window['items'], hasLength(30));
      expect(window['items'].first['lastMessagePreview'], 'Updated');
      expect(window['hasMore'], isTrue);
      await tester.pumpWidget(const SizedBox());
    },
  );

  for (final name in [
    'message:updated',
    'message:deleted',
    'read_state:updated',
    'scope_read:updated',
    'thread:deleted',
  ]) {
    testWidgets('mounted Activity still reconciles $name through its owner', (
      tester,
    ) async {
      final (workspace, _, _) = await mountOwned(tester);
      final before = workspace.inboxQueries.length;
      final client = workspace.client;
      // All these facts need the page's existing canonical reconcile. They
      // must not disappear when the page stops listening to the raw socket.
      (client as dynamic).emit(name, {
        'id': 'm3',
        'channelId': 'ch3',
        'scopeId': 'ch3',
        'threadChannelId': 't3',
        'maxReadSeq': 1,
      });
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pumpAndSettle();
      expect(workspace.inboxQueries, hasLength(before + 1));
      expect(skeleton, findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('a fresh first page cannot suppress filtered resume refresh', (
    tester,
  ) async {
    final (workspace, store, state) = await mountOwned(tester);
    state.filter = 'unread';
    await state.load();
    expect(store.isFresh, isTrue);
    final before = workspace.inboxQueries.length;
    (workspace.client as dynamic).emit('sync:resume:response', {});
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pumpAndSettle();
    expect(workspace.inboxQueries, hasLength(before + 1));
    expect(workspace.inboxQueries.last['filter'], 'unread');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('page-only events add no background reads after unmount', (
    tester,
  ) async {
    final (workspace, store, _) = await mountOwned(tester);
    await tester.pumpWidget(const SizedBox());
    final before = workspace.inboxQueries.length;
    for (final name in [
      'message:updated',
      'read_state:updated',
      'scope_read:updated',
      'thread:deleted',
      'sync:resume:response',
    ]) {
      (workspace.client as dynamic).emit(name, {
        'id': 'm3',
        'channelId': 'ch3',
      });
    }
    await tester.pump(const Duration(seconds: 3));
    expect(workspace.inboxQueries, hasLength(before));
    expect(workspace.activityUnreadIfBound, same(store));
  });

  // #418: the page read and the store read run side by side (open, resume).
  testWidgets(
    'a store window accepted during a page read reaches the page and outlives its older answer',
    (tester) async {
      final (workspace, store, state) = await mountOwned(tester);
      final older = workspace.inbox;
      final gate = workspace.hold = Completer<void>();
      final pageRead = state.load(keep: true);
      await tester.pump();
      workspace.hold = null;
      // Another device's message lands; the store reads it while the page's
      // request (sent before it) is still out.
      workspace.inbox = [
        {
          ...channelRow(59, unread: 1, seq: 2000),
          'lastMessagePreview': 'Fresh',
        },
        ...older.where((row) => row['channelId'] != 'ch59'),
      ];
      final storeRead = store.refresh();
      await tester.pump();
      await storeRead;
      expect(store.windowSince(0)!['items'].first['channelId'], 'ch59');
      workspace.inbox = older;
      gate.complete();
      await pageRead;
      await tester.pumpAndSettle();
      expect(
        store.windowSince(0)!['items'].first['channelId'],
        'ch59',
        reason:
            'the page answer read before it cannot replace the newer window',
      );
      expect(state.rows.first['lastMessagePreview'], 'Fresh');
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'a resume reply reloads the page when the store read it waited for is not taken',
    (tester) async {
      SourceActivityUnreadStore.clock = tester.binding.clock.now;
      addTearDown(() => SourceActivityUnreadStore.clock = DateTime.now);
      final (workspace, store, state) = await mountOwned(tester);
      // A first page the store's window covers (at most 30 rows).
      workspace.inbox = workspace.inbox.take(20).toList();
      await state.load();
      await tester.pumpAndSettle();
      expect(state.rows, hasLength(20));
      await tester.pump(const Duration(seconds: 6));
      expect(store.isFresh, isFalse);
      final gate = workspace.hold = Completer<void>();
      final storeRead = store.refresh();
      await tester.pump();
      workspace.hold = null;
      final before = workspace.inboxQueries.length;
      (workspace.client as dynamic).emit('sync:resume:response', {});
      // The unread-count reload of the same resume accepts a read made on
      // another device while the store's window is out.
      workspace.readState.consumeUpdate(
        {
          'serverId': 's1',
          'scopeId': 'ch3',
          'maxReadSeq': 997,
          'readStateVersion': 1,
        },
        serverId: 's1',
        principalId: 'alice',
      );
      workspace.inbox = [
        {
          ...channelRow(59, unread: 1, seq: 2000),
          'lastMessagePreview': 'Fresh',
        },
        ...workspace.inbox.where((row) => row['channelId'] != 'ch59'),
      ];
      gate.complete();
      await storeRead;
      // Well inside the store's own throttled re-read (2.5 s).
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        workspace.inboxQueries.skip(before).where((q) => q['limit'] != 30),
        isNotEmpty,
        reason: 'the page reloads itself',
      );
      expect(state.rows.first['lastMessagePreview'], 'Fresh');
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
    },
  );
}
