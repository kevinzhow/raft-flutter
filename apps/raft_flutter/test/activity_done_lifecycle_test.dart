import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/activity_filter_choice.dart';
import 'package:raft_flutter/features/resource_view.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_ui/test_themes.dart';

import 'support/activity_row_actions.dart';

import 'activity_follow_ack_test.dart' show Client, Workspace, thread;

Map<String, dynamic> doneThread({String authoritySeq = '12'}) => {
  ...thread(),
  'doneFrontierSeq': '12',
  'latestActivitySeq': '999',
  'readState': {
    'kind': 'present',
    'maxReadSeq': '0',
    'readStateVersion': 1,
    'latestActivity': {'messageId': 'reply', 'seq': authoritySeq},
  },
};

Map<String, dynamic> _channelDone({
  bool joint = false,
  String shown = '13',
  String frontier = '12',
  String authority = '12',
}) => {
  ...doneThread(authoritySeq: authority),
  'kind': 'channel',
  'channelId': 'channel',
  'channelType': joint ? 'joint' : 'private',
  'latestActivitySeq': shown,
  'doneFrontierSeq': frontier,
};

Map<String, dynamic> _window(Map<String, dynamic> row) => {
  'items': [row],
  'totalCount': 1,
  'totalUnreadCount': row['unreadCount'],
  'hasMore': false,
};

class _DoneWorkspace extends Workspace {
  _DoneWorkspace(super.client);

  Map<String?, Completer<dynamic>>? heldReads;

  @override
  Future<dynamic> query(String path, {Map<String, dynamic>? query}) async {
    final held = heldReads;
    if (held != null && path == '/channels/inbox') {
      inboxRequests++;
      final scope = query?['scope'] as String?;
      expect(held.containsKey(scope), isFalse);
      return (held[scope] = Completer<dynamic>()).future;
    }
    return super.query(path, query: query);
  }
}

void main() {
  for (final dark in raftThemeMatrix([false, true])) {
    late Client client;
    late _DoneWorkspace workspace;
    setUp(() {
      client = Client()..user = RaftRecord({'id': 'alice'});
      client.selectServer('s');
      workspace = _DoneWorkspace(client)
        ..row = doneThread()
        ..server = RaftRecord({'id': 's', 'role': 'owner'})
        ..channels = [
          RaftChannel({'id': 'channel', 'name': 'General', 'joined': true}),
        ];
    });
    tearDown(() async {
      workspace.dispose();
      await client.dispose();
    });
    Future<dynamic> mount(WidgetTester tester, {bool withToast = false}) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: raftTheme(dark: dark).copyWith(platform: TargetPlatform.linux),
          builder: withToast
              ? (context, child) => RaftToastHost(child: child!)
              : null,
          home: Scaffold(
            body: ResourceView(
              controller: workspace,
              section: 'activity',
              onMessage: (_, _) async {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return tester.state(find.byType(ResourceView));
    }

    for (final (name, joint, shown) in const [
      ('ordinary', false, '13'),
      ('unseen activity', false, '14'),
      ('joint', true, '13'),
    ]) {
      testWidgets('Undo expiry handles an updated $name row (dark=$dark)', (
        tester,
      ) async {
        workspace.row = _channelDone(joint: joint);
        final dynamic state = await mount(tester, withToast: true);
        await clickActivityDone(tester);
        await tester.pumpAndSettle();
        expect(find.text('Marked as done'), findsOneWidget);
        expect(find.byType(RaftInboxItem), findsNothing);
        expect(client.posts, isEmpty);

        workspace.row = _channelDone(
          joint: joint,
          shown: shown,
          frontier: '13',
          authority: shown,
        );
        await state.load(keep: true);
        await tester.pumpAndSettle();
        final admits = !joint && shown == '13';
        expect(
          find.byType(RaftInboxItem),
          admits ? findsNothing : findsOneWidget,
        );
        expect(
          find.text('Marked as done'),
          admits ? findsOneWidget : findsNothing,
        );
        await tester.pump(const Duration(seconds: 8));
        await tester.pumpAndSettle();
        if (admits) {
          expect(client.posts.single.path, '/channels/inbox/done');
          expect(
            client.posts.single.data,
            containsPair('throughActivitySeq', '13'),
          );
          client.pending.single.complete({});
          await tester.pumpAndSettle();
          expect(client.posts, hasLength(1));
          expect(find.byType(RaftInboxItem), findsNothing);
        } else {
          expect(client.posts, isEmpty);
        }
      });
    }

    testWidgets(
      'Done holds shown frontier advance before its POST ACK (dark=$dark)',
      (tester) async {
        workspace.row = _channelDone();
        final dynamic state = await mount(tester);
        await clickActivityDone(tester);
        await tester.pumpAndSettle();
        expect(
          client.posts.single.data,
          containsPair('throughActivitySeq', '12'),
        );

        workspace.row = _channelDone(frontier: '13', authority: '13');
        await state.load(keep: true);
        await tester.pumpAndSettle();
        expect(find.byType(RaftInboxItem), findsNothing);
        expect(client.posts, hasLength(1));
        workspace.row = _channelDone();
        client.pending.single.complete({});
        await tester.pumpAndSettle();
        expect(client.posts, hasLength(2));
        expect(
          client.posts.last.data,
          containsPair('throughActivitySeq', '13'),
        );
        client.pending.last.complete({});
        await tester.pumpAndSettle();
        expect(client.posts, hasLength(2));
      },
    );

    testWidgets(
      'Done keeps the caught-up frontier across a lagging sibling read (dark=$dark)',
      (tester) async {
        workspace.row = _channelDone();
        final dynamic state = await mount(tester);
        state.chooseActivityFilter(ActivityFilterChoice.pinned);
        addTearDown(
          () => ActivityFilterPreference.write('s', ActivityFilterChoice.all),
        );
        await tester.pumpAndSettle();
        await clickActivityDone(tester);
        await tester.pumpAndSettle();
        expect(
          client.posts.single.data,
          containsPair('throughActivitySeq', '12'),
        );

        final responses = workspace.heldReads = {};
        client.pending.single.complete({});
        await tester.pump();
        expect(responses.keys, unorderedEquals([null, 'pinned']));
        responses[null]!.complete(
          _window(_channelDone(frontier: '13', authority: '13')),
        );
        await tester.pump();
        expect(client.posts, hasLength(1));
        workspace.heldReads = null;
        responses['pinned']!.complete(_window(_channelDone()));
        await tester.pumpAndSettle();
        expect(client.posts, hasLength(2));
        expect(
          client.posts.last.data,
          containsPair('throughActivitySeq', '13'),
        );
        expect(find.byType(RaftInboxItem), findsNothing);
        client.pending.last.complete({});
        await tester.pumpAndSettle();
        expect(client.posts, hasLength(2));
      },
    );

    testWidgets(
      '[Activity Done] ${dark ? 'dark' : 'light'} held pre-intent read cannot restore the row after newer ACK reconciliation',
      (tester) async {
        final dynamic state = await mount(tester);
        final stale = Completer<dynamic>();
        // Source-owned page still retains its active row while a background read is in flight.
        workspace.inbox = stale;
        final Future<void> oldRead = state.load(append: true);
        await tester.pump();
        await clickActivityDone(tester);
        await tester.pumpAndSettle();
        workspace.inbox = null;
        client.pending.single.complete({});
        await tester.pumpAndSettle();
        expect(state.rows, isEmpty);
        stale.complete({
          'items': [doneThread()],
          'totalCount': 1,
          'totalUnreadCount': 3,
        });
        await oldRead;
        await tester.pumpAndSettle();
        expect(state.rows, isEmpty);
      },
    );
    testWidgets(
      '[Activity Done] ${dark ? 'dark' : 'light'} failed ACK refresh shows the actual error and retires its bridge before retry',
      (tester) async {
        final dynamic state = await mount(tester);
        await clickActivityDone(tester);
        await tester.pumpAndSettle();
        final failed = Completer<dynamic>();
        workspace.inbox = failed;
        client.pending.single.complete({});
        await tester.pump();
        failed.completeError(
          RaftApiException.response(
            'Refresh failed',
            status: 500,
            body: {'error': 'Refresh failed'},
          ),
        );
        await tester.pumpAndSettle();
        // Web: an empty list whose load failed shows its banner, not the cause.
        expect(find.byKey(const ValueKey('inbox-load-failed')), findsOneWidget);
        workspace.inbox = null;
        await state.load();
        await tester.pumpAndSettle();
        expect(state.rows, hasLength(1));
      },
    );
    testWidgets(
      '[Activity Done] ${dark ? 'dark' : 'light'} first owned refresh stays armed until acceptance then retires suppression',
      (tester) async {
        final dynamic state = await mount(tester);
        await clickActivityDone(tester);
        await tester.pumpAndSettle();
        final held = Completer<dynamic>();
        workspace.inbox = held;
        client.pending.single.complete({});
        await tester.pump();
        expect(state.rows, isEmpty);
        held.complete({
          'items': [doneThread()],
          'totalCount': 1,
          'totalUnreadCount': 3,
        });
        await tester.pumpAndSettle();
        expect(state.rows, isEmpty);
        workspace.inbox = null;
        await state.load();
        await tester.pumpAndSettle();
        expect(
          state.rows,
          hasLength(1),
          reason: 'Source retires the bridge after its owned refresh; it is not a permanent fabricated Done fact.',
        );
      },
    );
    testWidgets(
      '[Activity Done] ${dark ? 'dark' : 'light'} newer authority activity bypasses suppression while POST is pending and after ACK',
      (tester) async {
        final dynamic state = await mount(tester);
        await clickActivityDone(tester);
        await tester.pumpAndSettle();
        workspace.row = doneThread(authoritySeq: '13');
        await state.load();
        await tester.pumpAndSettle();
        expect(state.rows, hasLength(1));
        expect((state.rows.single as Map)['latestActivitySeq'], '999');
        client.pending.single.complete({});
        await tester.pumpAndSettle();
        expect(state.rows, hasLength(1));
        expect(state.totalUnreadCount, 3);
      },
    );
    for (final joint in [false, true]) {
      testWidgets(
        '[Activity Done] ${dark ? 'dark' : 'light'} already shown frontier catch-up repeats only for ordinary rows (joint=$joint)',
        (tester) async {
          final initial = {
            ...doneThread(),
            'kind': 'channel',
            'channelId': 'channel',
            'channelType': joint ? 'joint' : 'private',
            'latestActivitySeq': '13',
          };
          workspace.row = initial;
          final dynamic state = await mount(tester);
          await clickActivityDone(tester);
          await tester.pumpAndSettle();
          expect(
            client.posts.single.data,
            containsPair('throughActivitySeq', '12'),
          );

          workspace.row = {
            ...initial,
            'doneFrontierSeq': '13',
            'readState': doneThread(authoritySeq: '13')['readState'],
          };
          client.pending.single.complete({});
          await tester.pumpAndSettle();
          if (joint) {
            expect(client.posts, hasLength(1));
            expect(state.rows, hasLength(1));
          } else {
            expect(client.posts, hasLength(2));
            expect(
              client.posts.last.data,
              containsPair('throughActivitySeq', '13'),
            );
            expect(state.rows, isEmpty);
            client.pending.last.complete({});
            await tester.pumpAndSettle();
            expect(client.posts, hasLength(2));
            expect(state.rows, isEmpty);
          }
        },
      );
    }
    testWidgets(
      '[Activity Done] ${dark ? 'dark' : 'light'} failed persistence restores canonical row and unread through reconciliation',
      (tester) async {
        final dynamic state = await mount(tester);
        await clickActivityDone(tester);
        await tester.pumpAndSettle();
        expect(state.rows, isEmpty);
        client.pending.single.completeError(
          const RaftApiException('Persistence failed', status: 500),
        );
        await tester.pumpAndSettle();
        expect(state.rows, hasLength(1));
        expect(state.totalUnreadCount, 3);
        expect(find.byType(RaftInboxItem), findsOneWidget);
      },
    );
    testWidgets(
      '[Activity Done] ${dark ? 'dark' : 'light'} principal change rejects late success and old refresh effects',
      (tester) async {
        final dynamic state = await mount(tester);
        await clickActivityDone(tester);
        await tester.pumpAndSettle();
        client.user = RaftRecord({'id': 'bob'});
        workspace.notifyListeners();
        await tester.pumpAndSettle();
        final before = workspace.inboxRequests;
        expect(state.rows, hasLength(1));
        client.pending.single.complete({});
        await tester.pumpAndSettle();
        expect(workspace.inboxRequests, before);
        expect(state.rows, hasLength(1));
        expect(state.totalUnreadCount, 3);
      },
    );
    testWidgets(
      '[Activity Done] ${dark ? 'dark' : 'light'} denied persistence retires rows and never accepts optimistic success',
      (tester) async {
        final dynamic state = await mount(tester);
        await clickActivityDone(tester);
        await tester.pumpAndSettle();
        client.pending.single.completeError(
          RaftApiException.response(
            'Denied',
            status: 403,
            body: {'error': 'Denied'},
          ),
        );
        await tester.pumpAndSettle();
        expect(state.rows, isEmpty);
        expect(state.totalUnreadCount, isNull);
        expect(find.byKey(const ValueKey('inbox-load-failed')), findsOneWidget);
      },
    );
    testWidgets(
      '[Activity Done] ${dark ? 'dark' : 'light'} old success cannot clear the newer Done generation or drive its refresh',
      (tester) async {
        final dynamic state = await mount(tester);
        await clickActivityDone(tester);
        await tester.pumpAndSettle();
        workspace.row = {
          ...doneThread(authoritySeq: '13'),
          'doneFrontierSeq': '13',
          'latestActivitySeq': '1000',
        };
        await state.load();
        await tester.pumpAndSettle();
        expect(find.byType(RaftInboxItem), findsOneWidget);
        await clickActivityDone(tester);
        await tester.pumpAndSettle();
        final before = workspace.inboxRequests;
        client.pending[0].complete({});
        await tester.pumpAndSettle();
        expect(workspace.inboxRequests, before);
        expect(state.rows, isEmpty);
        expect(client.posts[1].data, {
          'threadChannelId': 'thread',
          'throughActivitySeq': '13',
          'frontierSpace': 'storage',
        });
        client.pending[1].complete({});
        await tester.pumpAndSettle();
        expect(state.rows, isEmpty);
        expect(workspace.inboxRequests, before + 1);
      },
    );
    testWidgets(
      '[Activity Done] ${dark ? 'dark' : 'light'} legacy server omits sequence and never sends display units',
      (tester) async {
        workspace.row.remove('doneFrontierSeq');
        final dynamic state = await mount(tester);
        await clickActivityDone(tester);
        await tester.pumpAndSettle();
        expect(client.posts.single.data, {'threadChannelId': 'thread'});
        expect(state.rows, isEmpty);
        client.pending.single.complete({});
        await tester.pumpAndSettle();
        expect(state.rows, isEmpty);
      },
    );
    for (final kind in ['channel', 'dm']) {
      testWidgets(
        '[Activity Done] ${dark ? 'dark' : 'light'} $kind uses inbox Done with their accepted storage frontier',
        (tester) async {
          workspace.row = {
            ...doneThread(),
            'kind': kind,
            'channelId': 'channel',
          };
          final dynamic state = await mount(tester);
          await clickActivityDone(tester);
          await tester.pumpAndSettle();
          expect(client.posts.single.path, '/channels/inbox/done');
          expect(client.posts.single.data, {
            'channelId': 'channel',
            'throughActivitySeq': '12',
            'frontierSpace': 'storage',
          });
          expect(workspace.conversationReads.unread['channel'], 0);
          client.pending.single.complete({});
          await tester.pumpAndSettle();
          expect(state.rows, isEmpty);
        },
      );
    }
    testWidgets(
      '[Activity Done] ${dark ? 'dark' : 'light'} intent removes exact row before POST and stale ACK refresh stays removed',
      (tester) async {
        final dynamic state = await mount(tester);
        await clickActivityDone(tester);
        await tester.pumpAndSettle();
        expect(client.posts.single.path, '/channels/threads/done');
        expect(client.posts.single.data, {
          'threadChannelId': 'thread',
          'throughActivitySeq': '12',
          'frontierSpace': 'storage',
        });
        expect(
          state.rows,
          isEmpty,
          reason:
              'Source removes the accepted row at intent, before persistence.',
        );
        expect(state.totalUnreadCount, 0);
        client.pending.single.complete({});
        await tester.pumpAndSettle();
        expect(workspace.inboxRequests, 2);
        expect(
          state.rows,
          isEmpty,
          reason: 'The first ACK refresh is projected while its exact authority marker remains armed.',
        );
        expect(find.byType(RaftInboxItem), findsNothing);
      },
    );
  }
}
