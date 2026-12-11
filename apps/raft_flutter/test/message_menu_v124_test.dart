import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/chat_view.dart';
import 'package:raft_flutter/features/forward_composer_page.dart';
import 'package:raft_flutter/features/message_hover_toolbar.dart';
import 'package:raft_ui/raft_ui.dart';

import 'message_presentation_test.dart' show MessageAdapter, fixture;

/// Web v1.24 MessageItem context menu (MessageItem.tsx:4777-5000): the
/// sections keep going here (reply / follow / mark thread unread / task),
/// take it elsewhere (copy link / copy Markdown / select text / forward /
/// select), just for me (save / translate / mark the conversation unread).
void main() {
  Map<String, dynamic> message(String id, int seq, String channelId) => {
    'id': id,
    'channelId': channelId,
    'seq': seq,
    'senderId': 'bob',
    'senderType': 'user',
    'senderName': 'Bob',
    'content': '$id body',
    'createdAt': '2026-06-22T02:30:00Z',
  };

  int posts(MessageAdapter a, String path) =>
      a.calls.where((o) => o.method == 'POST' && o.path == path).length;

  void routes(
    MessageAdapter a, {
    List<Map<String, dynamic>> followed = const [],
  }) {
    a.routes['GET /channels/threads/followed'] = (_) => {'threads': followed};
    a.routes['GET /agents'] = (_) => [];
    a.routes['GET /servers/s1/members'] = (_) => [];
    a.routes['GET /channels/unread'] = (_) => {'channels': {}};
    for (final id in ['c1', 'd1', 'thread-c1']) {
      a.routes['POST /channels/$id/unread'] = (_) => {
        'unreadCount': 1,
        'readStateVersion': 2,
        'maxReadSeq': '0',
      };
    }
  }

  Future<void> mount(
    WidgetTester t,
    Widget view, {
    TargetPlatform platform = TargetPlatform.linux,
  }) async {
    t.view.physicalSize = const Size(1200, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme().copyWith(platform: platform),
        home: Scaffold(body: view),
      ),
    );
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await t.pumpAndSettle();
  }

  Widget threadView(WorkspaceController w) => RaftConversationSurface(
    role: RaftConversationSurfaceRole.threadTimeline,
    child: RaftChatView(controller: w, thread: true),
  );

  Future<void> openMenu(WidgetTester t, String body) async {
    await t.tapAt(
      t.getCenter(find.text(body)),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await t.pumpAndSettle();
  }

  Future<void> pick(WidgetTester t, String id) async {
    await t.tap(find.byKey(ValueKey('message-menu-$id')));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await t.pumpAndSettle();
  }

  Future<void> submitDraft(WidgetTester t) async {
    await t.tap(find.byKey(const Key('composer-submit')));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await t.pumpAndSettle();
  }

  List<RaftMessageContextMenuItem> items(WidgetTester t) => [
    for (final section
        in t
            .widget<RaftMessageContextMenu>(find.byType(RaftMessageContextMenu))
            .sections)
      ...section,
  ];

  List<String> menuIds(WidgetTester t) => [
    for (final item in items(t))
      (item.key! as ValueKey<String>).value.substring('message-menu-'.length),
  ];

  String label(WidgetTester t, String id) =>
      items(t)
          .singleWhere((item) => item.key == ValueKey('message-menu-$id'))
          .label;

  Future<(WorkspaceController, MessageAdapter)> channel(
    WidgetTester t, {
    List<Map<String, dynamic>> followed = const [],
    Map<String, dynamic>? extra,
  }) async {
    final (w, a) = (await t.runAsync(() => fixture('owner')))!;
    addTearDown(w.dispose);
    w.server = RaftRecord({'id': 's1', 'role': 'owner', 'slug': 'acme'});
    w.messageDomain.ledger.switchServer('s1');
    w.messageDomain.ledger.ingest([
      {...message('m1', 1, 'c1'), ...?extra},
    ], expectedGeneration: w.messageDomain.ledger.generation);
    w.messageDomain.visibleIds['c1'] = {'m1'};
    routes(a, followed: followed);
    return (w, a);
  }

  testWidgets(
    'a channel row lists the Web sections and marks the channel unread',
    (t) async {
      final (w, a) = await channel(t);
      await mount(t, RaftChatView(controller: w));
      await openMenu(t, 'm1 body');
      final ids = menuIds(t);
      // Reply, then copy link / copy Markdown / forward / select, then save
      // and the conversation's Mark as Unread, last.
      expect(ids.indexOf('thread'), lessThan(ids.indexOf('copy-link')));
      expect(
        [
          for (final id in ids)
            if (id.startsWith('copy') || id == 'forward' || id == 'select') id,
        ],
        ['copy-link', 'copy-markdown', 'forward', 'select'],
      );
      expect(ids.indexOf('select'), lessThan(ids.indexOf('save')));
      expect(ids.last, 'mark-conversation-unread');
      expect(label(t, 'thread'), 'Reply in thread');
      expect(label(t, 'mark-conversation-unread'), 'Mark channel as unread');
      // Mark Thread as Unread needs a followed thread; Select text a touch.
      expect(ids, isNot(contains('mark-thread-unread')));
      expect(ids, isNot(contains('select-text')));
      await pick(t, 'mark-conversation-unread');
      expect(posts(a, '/channels/c1/unread'), 1);
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Forward in the menu opens the forward composer for the row', (
    t,
  ) async {
    final (w, _) = await channel(t);
    await mount(t, RaftChatView(controller: w));
    await openMenu(t, 'm1 body');
    await pick(t, 'forward');
    expect(find.byType(ForwardComposerPage), findsOneWidget);
    expect(
      t
          .widget<ForwardComposerPage>(find.byType(ForwardComposerPage))
          .messages
          .map((m) => m.id),
      ['m1'],
    );
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a DM row offers Mark DM as unread', (t) async {
    final (w, a) = (await t.runAsync(() => fixture('owner')))!;
    addTearDown(w.dispose);
    w.server = RaftRecord({'id': 's1', 'role': 'owner', 'slug': 'acme'});
    w.channel = RaftChannel({'id': 'd1', 'type': 'dm', 'name': 'bob'});
    w.dms = [w.channel!];
    w.messageDomain.ledger.switchServer('s1');
    w.messageDomain.ledger.ingest([
      message('m1', 1, 'd1'),
    ], expectedGeneration: w.messageDomain.ledger.generation);
    w.messageDomain.visibleIds['d1'] = {'m1'};
    routes(a);
    await mount(t, RaftChatView(controller: w));
    await openMenu(t, 'm1 body');
    expect(label(t, 'mark-conversation-unread'), 'Mark DM as unread');
    expect(menuIds(t), contains('forward'));
    await pick(t, 'mark-conversation-unread');
    expect(posts(a, '/channels/d1/unread'), 1);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('quoting a DM message keeps its draft across a send retry', (
    t,
  ) async {
    final (w, a) = (await t.runAsync(() => fixture('owner')))!;
    addTearDown(w.dispose);
    const id = 'ca010203-0000-4000-8000-000000000002';
    w.server = RaftRecord({'id': 's1', 'role': 'owner', 'slug': 'acme'});
    w.channel = RaftChannel({'id': 'd1', 'type': 'dm', 'name': 'bob'});
    w.dms = [w.channel!];
    w.messageDomain.ledger.switchServer('s1');
    w.messageDomain.ledger.ingest([
      message(id, 1, 'd1'),
    ], expectedGeneration: w.messageDomain.ledger.generation);
    w.messageDomain.visibleIds['d1'] = {id};
    routes(a);
    await mount(t, RaftChatView(controller: w));
    try {
      await openMenu(t, '$id body');
      expect(menuIds(t), contains('quote'));
      await pick(t, 'quote');
      expect(find.byType(RaftComposerQuoteChip), findsOneWidget);
      expect(w.drafts['d1'], contains('> msg=ca010203'));
      expect(w.drafts['c1'], isNull);

      const reply = '> $id body\n> msg=ca010203\n\nDM follow-up';
      final sends = <(Object?, Object?)>[];
      a.routes['POST /v2/messages'] = (request) {
        final body = request.data as Map;
        sends.add((body['channelId'], body['content']));
        if (sends.length == 1) return (503, {'error': 'Retry fixture'});
        return {
          'message': {...message('sent-dm', 2, 'd1'), 'content': reply},
        };
      };
      await t.enterText(find.byType(EditableText).last, 'DM follow-up');
      await t.pump();
      await submitDraft(t);
      expect(sends, [('d1', reply)]);
      expect(w.drafts['d1'], reply);
      expect(find.byType(RaftComposerQuoteChip), findsOneWidget);
      await submitDraft(t);
      expect(sends, [('d1', reply), ('d1', reply)]);
      expect(find.byType(RaftComposerQuoteChip), findsNothing);
      expect(w.drafts['c1'], isNull);
    } finally {
      await t.pumpWidget(const SizedBox());
      await t.pump();
    }
  });

  for (final (name, role, fields) in [
    ('archived', 'owner', {'archivedAt': '2026-01-01T00:00:00Z'}),
    ('frozen', 'owner', {'externalFreezeAt': '2026-01-01T00:00:00Z'}),
    ('read-only', 'owner', {'readOnlyReason': 'Read-only fixture'}),
    ('guest', 'guest', <String, Object>{}),
    ('service agent', 'owner', {'peerId': 'svc', 'peerType': 'agent'}),
  ]) {
    testWidgets('a $name DM has no structured Quote action', (t) async {
      final (w, a) = (await t.runAsync(() => fixture(role)))!;
      addTearDown(w.dispose);
      const id = 'ca010203-0000-4000-8000-000000000002';
      w.server = RaftRecord({'id': 's1', 'role': role, 'slug': 'acme'});
      w.channel = RaftChannel({
        'id': 'd1',
        'type': 'dm',
        'name': 'bob',
        ...fields,
      });
      w.dms = [w.channel!];
      w.messageDomain.ledger.switchServer('s1');
      w.messageDomain.ledger.ingest([
        message(id, 1, 'd1'),
      ], expectedGeneration: w.messageDomain.ledger.generation);
      w.messageDomain.visibleIds['d1'] = {id};
      routes(a);
      if (name == 'service agent') {
        a.routes['GET /agents'] = (_) => [
          {'id': 'svc', 'name': 'svc', 'raftbenchService': true},
        ];
        await t.runAsync(w.entityDirectory.preload);
      }
      await mount(t, RaftChatView(controller: w));
      final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      try {
        await mouse.addPointer(location: Offset.zero);
        await mouse.moveTo(t.getCenter(find.text('$id body')));
        await t.pumpAndSettle();
        expect(
          t
              .widget<MessageHoverToolbar>(find.byType(MessageHoverToolbar))
              .onQuote,
          isNull,
        );
        await openMenu(t, '$id body');
        expect(menuIds(t), isNot(contains('quote')));
      } finally {
        final menu = find.byType(RaftMessageContextMenu);
        if (menu.evaluate().isNotEmpty) {
          Navigator.of(t.element(menu)).pop();
          await t.pumpAndSettle();
        }
        await t.pumpWidget(const SizedBox());
      }
    });
  }

  for (final type in ['channel', 'dm']) {
    testWidgets('a writable $type offers guarded selection quotes', (t) async {
      final (w, a) = await channel(t);
      const id = 'ca010203-0000-4000-8000-000000000002';
      const source = 'Selected source paragraph';
      w.channel = RaftChannel({'id': 'c1', 'type': type, 'joined': true});
      w.messageDomain.ledger.ingest([
        {...message(id, 2, 'c1'), 'content': source},
      ], expectedGeneration: w.messageDomain.ledger.generation);
      w.messageDomain.visibleIds['c1'] = {id};
      await mount(t, RaftChatView(controller: w));
      try {
        final body = t.element(find.text(source));
        final shortcut = RaftSelectionShortcutScope.maybeOf(body)?.onQuote;
        expect(shortcut, isNotNull);
        shortcut!('Selected source');
        await t.pumpAndSettle();
        final chip = t.widget<RaftComposerQuoteChip>(
          find.byType(RaftComposerQuoteChip),
        );
        expect(chip.excerpt, 'Selected source');
        expect(w.drafts['c1'], '> Selected source\n> msg=ca010203');
        expect(posts(a, '/v2/messages'), 0);
      } finally {
        await t.pumpWidget(const SizedBox());
        await t.pump();
      }
    });
  }

  const missingThread = (
    404,
    {'code': 'THREAD_NOT_FOUND', 'error': 'No thread found for this message'},
  );

  testWidgets('R2 an open thread gains Quote as its conversation resolves', (
    t,
  ) async {
    final (w, a) = await channel(t);
    const parentId = 'ca010203-0000-4000-8000-000000000001';
    const threadId = 'thread-c1';
    const source = 'Parent waiting for a thread';
    const quoted = '> $source\n> msg=ca010203';
    a.routes['GET /messages/context/$parentId'] = (_) => {
      'messages': [
        {...message(parentId, 1, 'c1'), 'content': source},
      ],
    };
    a.routes['GET /channels/c1/threads/$parentId'] = (_) => missingThread;
    a.routes['POST /channels/c1/threads'] = (_) => {
      'threadChannelId': threadId,
    };
    final sent = <(String, String)>[];
    a.routes['POST /v2/messages'] = (request) {
      final body = request.data as Map;
      sent.add((body['channelId'] as String, body['content'] as String));
      return {
        'message': {
          ...message('posted', 2, threadId),
          'content': body['content'],
        },
      };
    };

    await t.runAsync(
      () => w.openThreadIdentity(
        parentChannelId: 'c1',
        parentMessageId: parentId,
        navigate: false,
      ),
    );
    await mount(t, threadView(w));
    try {
      final composer = find.byType(RaftComposer);
      final parentBody = find.text(source);
      final priorDraft = w.draftRevision(thread: true);
      expect(w.threadChannelId, isNull);
      expect(t.widget<RaftComposer>(composer).structuredQuotes, isFalse);
      expect(parentBody, findsOneWidget);

      expect(await t.runAsync(w.messageDomain.threads.ensureThread), threadId);
      await t.pumpAndSettle();
      expect(w.draftRevision(thread: true), priorDraft);
      expect(t.widget<RaftComposer>(composer).structuredQuotes, isTrue);
      expect(parentBody, findsOneWidget);
      final shortcut = RaftSelectionShortcutScope.maybeOf(t.element(parentBody))
          ?.onQuote;
      expect(shortcut, isNotNull);
      shortcut!(source);
      await t.pumpAndSettle();
      expect(
        t
            .widget<RaftComposerQuoteChip>(find.byType(RaftComposerQuoteChip))
            .excerpt,
        source,
      );
      expect(w.drafts['thread:$parentId'], quoted);
      expect(w.drafts['c1'], isNull);

      await t.enterText(find.byType(EditableText).last, 'Follow-up');
      await t.pump();
      await submitDraft(t);
      expect(sent, [(threadId, '$quoted\n\nFollow-up')]);
      expect(w.drafts['thread:$parentId'] ?? '', isEmpty);
    } finally {
      await t.pumpWidget(const SizedBox());
      await t.pump();
    }
  });

  testWidgets('plain selection requires the current thread root or reply', (
    t,
  ) async {
    final (w, a) = await channel(t);
    const parent = 'legacy-parent';
    const reply = 'legacy-reply';
    const threadId = 'thread-c1';
    final root = message(parent, 1, 'c1');
    a.routes['GET /messages/context/$parent'] = (_) => {
      'messages': [root],
    };
    a.routes['GET /messages/channel/$threadId'] = (_) => {
      'messages': [message(reply, 2, threadId)],
    };
    await t.runAsync(
      () => w.openThreadIdentity(
        parentChannelId: 'c1',
        parentMessageId: parent,
        initialThreadChannelId: threadId,
        navigate: false,
      ),
    );
    await mount(t, threadView(w));
    try {
      ValueChanged<String> quote(String body) =>
          RaftSelectionShortcutScope.maybeOf(t.element(find.text(body)))!
              .onQuote!;
      final rootQuote = quote('$parent body');
      final replyQuote = quote('$reply body');
      w.messageDomain.state.threadParent = RaftMessage({
        ...root,
        'content': 'Edited root',
      });
      rootQuote('Stale selection');
      expect(w.drafts['thread:$parent'] ?? '', isEmpty);

      replyQuote('Reply selection');
      expect(w.drafts['thread:$parent'], '> Reply selection\n\n');
      expect(w.drafts['c1'] ?? '', isEmpty);
      expect(find.byType(RaftComposerQuoteChip), findsNothing);
    } finally {
      await t.pumpWidget(const SizedBox());
      await t.pump();
    }
  });

  testWidgets(
    'R2 an unresolved thread offers no selection quote and old callbacks keep their scope',
    (t) async {
      final (w, a) = await channel(t);
      const first = 'ca010203-0000-4000-8000-000000000001';
      const second = 'ca010204-0000-4000-8000-000000000001';
      Future<void> open(String parentId, {String? threadId}) async {
        a.routes['GET /messages/context/$parentId'] = (_) => {
          'messages': [message(parentId, 1, 'c1')],
        };
        a.routes['GET /channels/c1/threads/$parentId'] = (_) => missingThread;
        if (threadId != null) {
          a.routes['GET /messages/channel/$threadId'] = (_) => {'messages': []};
        }
        await t.runAsync(() async {
          await w.openThreadIdentity(
            parentChannelId: 'c1',
            parentMessageId: parentId,
            initialThreadChannelId: threadId,
            navigate: false,
          );
          for (var i = 0; i < 40 && w.messageDomain.threadParentLoading; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 5));
          }
        });
        expect(w.presentedThreadParent?.id, parentId);
      }

      await open(first, threadId: 'thread-c1');
      await mount(t, threadView(w));
      try {
        final stale = RaftSelectionShortcutScope.maybeOf(
          t.element(find.text('$first body')),
        )?.onQuote;
        expect(stale, isNotNull);

        await open(second);
        await t.pumpAndSettle();
        stale!('Stale first-thread selection');
        await t.pumpAndSettle();
        expect(w.drafts['thread:$first'] ?? '', isEmpty);
        expect(w.drafts['thread:$second'] ?? '', isEmpty);
        expect(find.byType(RaftComposerQuoteChip), findsNothing);
        expect(
          RaftSelectionShortcutScope.maybeOf(
            t.element(find.text('$second body')),
          )?.onQuote,
          isNull,
        );
      } finally {
        await t.pumpWidget(const SizedBox());
        await t.pump();
      }
    },
  );

  for (final (name, role, type, fields) in [
    ('guest DM', 'guest', 'dm', <String, Object>{}),
    ('read-only DM', 'owner', 'dm', {'readOnlyReason': 'Fixture'}),
    ('service DM', 'owner', 'dm', {'peerType': 'agent', 'peerId': 'svc'}),
    ('removed DM', 'owner', 'dm', {'deletedAt': '2026-01-01T00:00:00Z'}),
    (
      'archived channel',
      'owner',
      'channel',
      {'archivedAt': '2026-01-01T00:00:00Z'},
    ),
    (
      'frozen channel',
      'owner',
      'channel',
      {'externalFreezeAt': '2026-01-01T00:00:00Z'},
    ),
    (
      'frozen joint channel',
      'owner',
      'joint',
      {'externalFreezeAt': '2026-01-01T00:00:00Z'},
    ),
    ('unjoined channel', 'owner', 'channel', {'joined': false}),
  ]) {
    testWidgets(
      'R2 a $name thread offers neither message nor selection Quote',
      (t) async {
        final (w, a) = (await t.runAsync(() => fixture(role)))!;
        addTearDown(w.dispose);
        routes(a);
        w.server = RaftRecord({'id': 's1', 'role': role, 'slug': 'acme'});
        final origin = RaftChannel({
          'id': 'd1',
          'name': 'Origin',
          'type': type,
          'joined': true,
          ...fields,
        });
        if (type == 'dm') {
          w.dms = [origin];
        } else {
          w.channels = [...w.channels, origin];
        }
        if (name == 'service DM') {
          a.routes['GET /agents'] = (_) => [
            {'id': 'svc', 'name': 'svc', 'raftbenchService': true},
          ];
          await t.runAsync(w.entityDirectory.preload);
        }
        w.messageDomain.ledger.switchServer('s1');
        const parent = 'ca010203-0000-4000-8000-000000000001';
        const reply = 'b0010203-0000-4000-8000-000000000002';
        a.routes['GET /messages/context/$parent'] = (_) => {
          'messages': [message(parent, 1, origin.id)],
        };
        a.routes['GET /messages/channel/thread-c1'] = (_) => {
          'messages': [message(reply, 2, 'thread-c1')],
        };
        await t.runAsync(
          () => w.openThreadIdentity(
            parentChannelId: origin.id,
            parentMessageId: parent,
            initialThreadChannelId: 'thread-c1',
            navigate: false,
          ),
        );
        await mount(t, threadView(w));
        try {
          await openMenu(t, '$reply body');
          expect(menuIds(t), isNot(contains('quote')));
          expect(
            RaftSelectionShortcutScope.maybeOf(
              t.element(find.text('$reply body')),
            )?.onQuote,
            isNull,
          );
          expect(w.drafts['thread:$parent'] ?? '', isEmpty);
        } finally {
          final menu = find.byType(RaftMessageContextMenu);
          if (menu.evaluate().isNotEmpty) {
            Navigator.of(t.element(menu)).pop();
            await t.pumpAndSettle();
          }
          await t.pumpWidget(const SizedBox());
          await t.pump();
        }
      },
    );
  }

  testWidgets('thread parent and reply quotes go to the mounted thread draft', (
    t,
  ) async {
    final (w, a) = await channel(t);
    const parentId = 'ca010203-0000-4000-8000-000000000001';
    const replyId = 'b0010203-0000-4000-8000-000000000002';
    const threadChannel = 'thread-c1';
    final parent = {
      ...message(parentId, 1, 'c1'),
      'content': 'Parent source',
      'senderId': 'alice',
      'senderName': 'Alice',
    };
    a.routes['GET /messages/context/$parentId'] = (_) => {
      'messages': [parent],
    };
    a.routes['GET /messages/channel/$threadChannel'] = (_) => {
      'messages': [
        {...message(replyId, 2, threadChannel), 'content': 'Thread reply'},
      ],
    };
    Future<void> openResolvedThread() async {
      await t.runAsync(
        () => w.openThreadIdentity(
          parentChannelId: 'c1',
          parentMessageId: parentId,
          initialThreadChannelId: threadChannel,
          navigate: false,
        ),
      );
    }

    await openResolvedThread();
    expect(w.threadIdentity?.parentMessageId, parentId);
    expect(w.threadChannelId, threadChannel);
    await mount(
      t,
      RaftConversationSurface(
        role: RaftConversationSurfaceRole.threadTimeline,
        child: RaftChatView(controller: w, thread: true),
      ),
    );

    try {
      await openMenu(t, 'Parent source');
      expect(menuIds(t), contains('quote'));
      await openResolvedThread();
      await t.pumpAndSettle();
      await pick(t, 'quote');
      expect(w.drafts['thread:$parentId'] ?? '', isEmpty);
      expect(find.byType(RaftComposerQuoteChip), findsNothing);

      await openMenu(t, 'Parent source');
      await pick(t, 'quote');
      await openMenu(t, 'Thread reply');
      expect(menuIds(t), contains('quote'));
      await pick(t, 'quote');

      expect(
        t
            .widgetList<RaftComposerQuoteChip>(
              find.byType(RaftComposerQuoteChip),
            )
            .map((chip) => (chip.author, chip.excerpt)),
        [('Alice', 'Parent source'), ('Bob', 'Thread reply')],
      );
      const quoted =
          '> Parent source\n> msg=ca010203\n\n'
          '> Thread reply\n> msg=b0010203';
      expect(w.drafts['thread:$parentId'], quoted);
      expect(w.drafts['c1'], isNull);
      expect(w.drafts[threadChannel], isNull);

      final sent = <(String, String)>[];
      a.routes['POST /v2/messages'] = (request) {
        final body = request.data as Map;
        sent.add((body['channelId'] as String, body['content'] as String));
        return {
          'message': {
            ...message('posted', 3, threadChannel),
            'content': body['content'],
          },
        };
      };
      await t.enterText(find.byType(EditableText).last, 'Follow-up');
      await t.pump();
      await submitDraft(t);
      expect(sent, [(threadChannel, '$quoted\n\nFollow-up')]);
      expect(w.drafts['c1'], isNull);
    } finally {
      final contextMenu = find.byType(RaftMessageContextMenu);
      if (contextMenu.evaluate().isNotEmpty) {
        Navigator.of(t.element(contextMenu)).pop();
        await t.pumpAndSettle();
      }
      await t.pumpWidget(const SizedBox());
      await t.pump();
    }
  });

  testWidgets(
    'a channel row whose thread is followed marks that thread unread',
    (t) async {
      final (w, a) = await channel(
        t,
        followed: [
          {'parentMessageId': 'm1', 'threadChannelId': 'thread-c1'},
        ],
        extra: {'threadChannelId': 'thread-c1'},
      );
      await mount(t, RaftChatView(controller: w));
      await openMenu(t, 'm1 body');
      final ids = menuIds(t);
      expect(ids, contains('mark-thread-unread'));
      // Keep going here: after Unfollow, before Copy link.
      expect(
        ids.indexOf('unfollow'),
        lessThan(ids.indexOf('mark-thread-unread')),
      );
      expect(
        ids.indexOf('mark-thread-unread'),
        lessThan(ids.indexOf('copy-link')),
      );
      expect(label(t, 'mark-thread-unread'), 'Mark thread as unread');
      await pick(t, 'mark-thread-unread');
      expect(posts(a, '/channels/thread-c1/unread'), 1);
      expect(posts(a, '/channels/c1/unread'), 0);
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'a reply in a followed thread panel marks the thread unread and forwards',
    (t) async {
      final (w, a) = (await t.runAsync(() => fixture('owner')))!;
      addTearDown(w.dispose);
      w.server = RaftRecord({'id': 's1', 'role': 'owner', 'slug': 'acme'});
      w.messageDomain.ledger.switchServer('s1');
      w.messageDomain.state.threadParent = RaftMessage(
        message('parent', 1, 'c1'),
      );
      w.threadChannelId = 'thread-c1';
      w.messageDomain.ledger.ingest([
        message('reply', 2, 'thread-c1'),
      ], expectedGeneration: w.messageDomain.ledger.generation);
      w.messageDomain.visibleIds['thread-c1'] = {'reply'};
      routes(
        a,
        followed: [
          {'parentMessageId': 'parent', 'threadChannelId': 'thread-c1'},
        ],
      );
      w.services.followedThreads.ensure();
      await mount(
        t,
        RaftConversationSurface(
          role: RaftConversationSurfaceRole.threadTimeline,
          child: RaftChatView(controller: w, thread: true),
        ),
      );
      await openMenu(t, 'reply body');
      final ids = menuIds(t);
      expect(ids, contains('mark-thread-unread'));
      expect(ids, contains('forward'));
      // The thread panel acts on the thread, not on the channel.
      expect(ids, isNot(contains('mark-conversation-unread')));
      await pick(t, 'mark-thread-unread');
      expect(posts(a, '/channels/thread-c1/unread'), 1);
      await openMenu(t, 'reply body');
      await pick(t, 'forward');
      expect(find.byType(ForwardComposerPage), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Select text is offered on touch only', (t) async {
    final (w, _) = await channel(t);
    await mount(
      t,
      RaftChatView(controller: w),
      platform: TargetPlatform.android,
    );
    // A long press on the text selects it; the menu is the row's whitespace.
    final row = t.getRect(find.byKey(const ValueKey('message-m1')).first);
    await t.longPressAt(Offset(row.right - 8, row.center.dy));
    await t.pumpAndSettle();
    final ids = menuIds(t);
    expect(
      [
        for (final id in ids)
          if (id.startsWith('copy') ||
              id.startsWith('select') ||
              id == 'forward')
            id,
      ],
      ['copy-link', 'copy-markdown', 'select-text', 'forward', 'select'],
    );
    expect(label(t, 'select-text'), 'Select text');
    await pick(t, 'select-text');
    expect(find.text('Press and hold to select text.'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
