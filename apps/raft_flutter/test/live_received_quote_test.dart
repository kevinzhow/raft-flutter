import 'dart:async';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/received_message_quote.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/platform/workspace_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'chat_focus_receipt_test.dart' show paintedMessage;
import 'message_context_transition_test.dart' show row;
import 'message_presentation_test.dart' show MessageAdapter;
import 'mounted_message_navigation_test.dart' show mountPage;

const _target = '0b0b0b0b-0000-4000-8000-000000000002';
const _carrier = 'aaaaaaaa-0000-4000-8000-000000000003';
const _excerpt = 'Original passage';
const _reply = 'Answer from the live socket.';
const _path = '/messages/$_carrier/resolved-quotes';
const _resolved = {
  'resolvedQuotes': {
    '0': {
      'messageId': _target,
      'shortId': '0b0b0b0b',
      'author': {'name': 'Bob', 'type': 'user'},
      'createdAt': '2026-11-20T10:42:00.000Z',
      'isPartial': true,
    },
  },
};

class _Client extends RaftClient {
  _Client(MessageAdapter adapter)
    : super(
        origin: 'https://example.invalid',
        sessionStore: MemorySessionStore(),
        transport: Dio()..httpClientAdapter = adapter,
      );

  final incoming = StreamController<RaftEvent>.broadcast(sync: true);
  Future<dynamic> Function()? readLiveQuote;
  Future<void> _liveQuoteRead = Future<void>.value();

  Future<void> waitForLiveQuoteRead() async {
    await _liveQuoteRead.timeout(const Duration(seconds: 5));
    await Future<void>.delayed(Duration.zero);
  }

  @override
  Future<dynamic> get(String path, {Map<String, dynamic>? query}) {
    final future = path == _path && readLiveQuote != null
        ? readLiveQuote!()
        : super.get(path, query: query);
    if (path == _path) {
      _liveQuoteRead = future.then<void>((_) {}, onError: (_) {});
    }
    return future;
  }

  @override
  Stream<RaftEvent> get events => incoming.stream;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (type, outcome) in [
    ('channel', 'verified'),
    ('channel', 'edited'),
    ('channel', 'revoked'),
    ('channel', 'denied'),
    ('channel', 'rejected'),
    ('dm', 'verified'),
    ('dm', 'edited'),
    ('dm', 'revoked'),
    ('dm', 'redacted'),
  ]) {
    testWidgets('live quote from a mounted $type, $outcome', (tester) async {
      final fixture = _Fixture(type: type);
      final workspace = (await tester.runAsync(fixture.open))!;
      final channelId = fixture.channelId;
      final semantics = tester.ensureSemantics();
      try {
        if (outcome == 'rejected') {
          fixture.client.readLiveQuote = () async {
            fixture.requested.complete();
            return fixture.response.future;
          };
        }
        final candidate = fixture.candidate;
        final action = fixture.action;
        final api = fixture.api;
        await mountPage(tester, workspace, false);
        if (type == 'dm') {
          expect(workspace.location.uri.path, endsWith('/dm/$channelId'));
        }
        expect(paintedMessage(tester, _target), isNotNull);
        expect(fixture.requests, isEmpty);
        await fixture.emit(tester, 'message:new', candidate);
        expect(paintedMessage(tester, _carrier), isNotNull);
        expect(find.text(_reply, findRichText: true), findsOneWidget);
        expect(action, findsNothing);
        await tester.runAsync(
          () => fixture.requested.future.timeout(
            const Duration(seconds: 1),
            onTimeout: () {},
          ),
        );
        expect(fixture.requested.isCompleted, isTrue);
        if (outcome != 'rejected') {
          expect(fixture.requests, hasLength(1));
          expect(fixture.requests.single.method, 'GET');
          expect(fixture.requests.single.headers['X-Server-Id'], 's1');
        }

        if (outcome == 'verified') {
          await fixture.emit(tester, 'message:new', candidate);
          expect(fixture.requests, hasLength(1));
        } else if (outcome == 'edited') {
          await fixture.emit(tester, 'message:updated', {
            ...candidate,
            'content': 'Edited without a quote.',
            'updatedAt': '2026-11-20T10:45:00.000Z',
          });
        } else if (outcome == 'revoked') {
          api.routes['GET /channels/$channelId'] = (_) =>
              (403, {'error': 'Denied'});
          await tester.runAsync(() => workspace.refreshChannel(channelId));
          await tester.pumpAndSettle();
          expect(
            workspace.messageDomain.ledger.message(channelId, _carrier),
            isNull,
          );
        }
        await tester.runAsync(() async {
          if (outcome == 'rejected') {
            fixture.response.completeError(
              StateError('Fixture rejected the read'),
            );
          } else {
            fixture.response.complete(switch (outcome) {
              'denied' => (404, {'error': 'Not found'}),
              'redacted' => {'resolvedQuotes': <String, dynamic>{}},
              _ => _resolved,
            });
          }
          await fixture.client.waitForLiveQuoteRead();
        });
        await tester.pumpAndSettle();

        if (outcome == 'verified') {
          expect(action.hitTestable(), findsOneWidget);
          await fixture.emit(tester, 'message:new', candidate);
          expect(fixture.requests, hasLength(1));
          expect(action.hitTestable(), findsOneWidget);
          await tester.tap(action.hitTestable());
          await tester.pumpAndSettle();
          expect(workspace.messageDomain.state.highlightedMessageId, _target);
        } else {
          expect(action, findsNothing);
        }
        if (const {'denied', 'rejected', 'redacted'}.contains(outcome)) {
          expect(find.text(_reply, findRichText: true), findsOneWidget);
          if (outcome != 'rejected') {
            expect(find.text(_excerpt, findRichText: true), findsOneWidget);
          }
          expect(find.textContaining('Not found'), findsNothing);
        }
        expect(
          workspace.messageDomain.ledger.message(channelId, _carrier),
          isNot(contains('resolvedQuotes')),
        );
      } finally {
        semantics.dispose();
        await fixture.unmount(tester);
      }
    });
  }

  for (final (type, first, closeBeforeResolution) in [
    ('channel', 'thread:updated', false),
    ('channel', 'message:new', false),
    ('channel', 'thread:updated', true),
    ('private', 'thread:updated', false),
  ]) {
    testWidgets(
      'live quote in an open joined $type thread: $first, close $closeBeforeResolution',
      (tester) async {
        final fixture = _Fixture(type: type, thread: true);
        final workspace = (await tester.runAsync(fixture.open))!;
        final semantics = tester.ensureSemantics();
        try {
          await mountPage(tester, workspace, false);
          expect(paintedMessage(tester, _target), isNotNull);
          expect(fixture.requests, isEmpty);
          final broadcast = {
            ...fixture.candidate,
            'conversationContext': {'parentChannelId': 'c1'},
            ..._resolved,
          };
          final updated = {
            'threadChannelId': 't1',
            'parentMessageId': 'thread-root',
            'replyCount': 2,
            'latestReply': broadcast,
          };
          Future<void> emit(String type) => fixture.emit(
            tester,
            type,
            type == 'thread:updated' ? updated : broadcast,
          );
          await emit(first);
          expect(paintedMessage(tester, _carrier), isNotNull);
          expect(find.text(_reply, findRichText: true), findsOneWidget);
          expect(
            fixture.action,
            findsNothing,
            reason: 'broadcast has no authority',
          );
          // Private channel members who do not follow the thread can
          // receive only thread:updated.
          if (type != 'private') {
            await emit(
              first == 'thread:updated' ? 'message:new' : 'thread:updated',
            );
          }
          await tester.runAsync(
            () => fixture.requested.future.timeout(
              const Duration(seconds: 1),
              onTimeout: () {},
            ),
          );
          expect(fixture.requests, hasLength(1));
          expect(fixture.requests.single.headers['X-Server-Id'], 's1');
          final held = workspace.replies.last;
          expect(held.id, _carrier);
          expect(held.json, isNot(contains('resolvedQuotes')));
          final summary = workspace.messageDomain.threadSummariesFor(
            'c1',
          )['thread-root'];
          expect(summary['latestReply'], isNot(contains('resolvedQuotes')));
          if (closeBeforeResolution) {
            workspace.closeThread();
            await tester.pumpAndSettle();
          }
          await tester.runAsync(() async {
            fixture.response.complete(_resolved);
            await fixture.client.waitForLiveQuoteRead();
          });
          await tester.pumpAndSettle();
          if (closeBeforeResolution) {
            expect(fixture.action, findsNothing);
            expect(receivedQuotes(workspace.messageDomain, held), isEmpty);
          } else {
            expect(fixture.action.hitTestable(), findsOneWidget);
            await emit(first);
            expect(fixture.requests, hasLength(1));
            expect(
              workspace.replies.where((row) => row.id == _carrier),
              hasLength(1),
            );
            await tester.tap(fixture.action.hitTestable());
            await tester.pumpAndSettle();
            expect(workspace.messageDomain.state.highlightedMessageId, _target);
          }
        } finally {
          semantics.dispose();
          await fixture.unmount(tester);
        }
      },
    );
  }

  testWidgets('redelivery preserves the verified tail quote', (tester) async {
    final fixture = _Fixture();
    final workspace = (await tester.runAsync(
      () => fixture.open(tailHasQuote: true),
    ))!;
    final semantics = tester.ensureSemantics();
    try {
      await mountPage(tester, workspace, false);
      expect(fixture.action.hitTestable(), findsOneWidget);

      await fixture.emit(tester, 'message:new', fixture.candidate);

      expect(fixture.action.hitTestable(), findsOneWidget);
      expect(fixture.requests, isEmpty);
    } finally {
      semantics.dispose();
      await fixture.unmount(tester);
    }
  });

  for (final (socketFirst, postHasProof) in [
    (false, true),
    (true, true),
    (true, false),
  ]) {
    final order = socketFirst ? 'socket first' : 'HTTP first';
    test('own quote remains verified, $order, HTTP proof $postHasProof', () async {
      final fixture = _Fixture();
      final cache = DriftWorkspaceCache(
        NativeDatabase.memory(),
        automaticHistoryMaintenance: false,
      );
      final workspace = await fixture.open(cache: cache);
      final view = Object();
      workspace.setChatTabPresentation(view, true);
      workspace.setConversationPresentation(view, main: true, thread: false);
      final domain = workspace.messageDomain;
      addTearDown(() async {
        await fixture.close();
        await cache.close();
      });

      const randomId = 'bbbbbbbb-0000-4000-8000-000000000004';
      final own = {
        ...fixture.candidate,
        'senderId': 'alice',
        'randomId': randomId,
      };
      final requestedPost = Completer<void>();
      final post = Completer<Map<String, dynamic>>();
      fixture.api.routes['POST /v2/messages'] = (request) {
        expect(request.data['channelId'], 'c1');
        expect(request.data['content'], own['content']);
        expect(request.data['randomId'], randomId);
        requestedPost.complete();
        return post.future;
      };
      final verified = Completer<void>();
      Iterable<String> quotes() => domain.messages
          .where((m) => m.id == _carrier)
          .expand(
            (m) => receivedQuotes(domain, m).values.map((q) => q.messageId),
          );
      workspace.addListener(() {
        if (!verified.isCompleted && quotes().contains(_target)) {
          verified.complete();
        }
      });

      final sending = workspace.send(
        own['content'] as String,
        randomId: randomId,
      );
      try {
        await requestedPost.future.timeout(const Duration(seconds: 3));
        if (socketFirst) {
          fixture.client.incoming.add(RaftEvent('message:new', own));
          await fixture.requested.future.timeout(const Duration(seconds: 3));
          expect(fixture.requests, hasLength(1));
          expect(quotes(), isEmpty);
        }

        post.complete({
          'message': {...own, if (postHasProof) ..._resolved},
        });
        expect(await sending.timeout(const Duration(seconds: 3)), isTrue);
        final canonical = domain.ledger.message('c1', _carrier);
        expect(canonical, isNotNull);
        expect(canonical, isNot(contains('resolvedQuotes')));
        expect(quotes(), postHasProof ? [_target] : isEmpty);
        await workspace.flushCache();
        final saved = await cache
            .customSelect(
              "SELECT payload FROM raft_history_rows WHERE message_id = '$_carrier'",
            )
            .getSingle();
        expect(saved.read<String>('payload'), contains(_reply));
        expect(
          saved.read<String>('payload'),
          isNot(contains('resolvedQuotes')),
        );

        if (socketFirst) {
          fixture.response.complete(_resolved);
          await verified.future.timeout(const Duration(seconds: 3));
        } else {
          fixture.client.incoming.add(RaftEvent('message:new', own));
        }
        expect(quotes(), [_target]);
        expect(fixture.requests, hasLength(socketFirst ? 1 : 0));
        expect(domain.messages.where((m) => m.id == _carrier), hasLength(1));
      } finally {
        if (!post.isCompleted) post.complete({'message': own});
        await sending.timeout(const Duration(seconds: 3));
      }
    });
  }
}

class _Fixture {
  _Fixture({this.type = 'channel', this.thread = false});

  final String type;
  final bool thread;
  bool get dm => type == 'dm';
  String get channelId => dm ? 'd1' : 'c1';
  String get storageId => thread ? 't1' : channelId;

  final api = MessageAdapter();
  final response = Completer<Object>();
  final requested = Completer<void>();
  late final _Client client;
  late final WorkspaceController workspace;

  late final candidate = {
    ...row(_carrier, storageId, 3),
    'senderId': 'other-person',
    'content': '> $_excerpt\n> msg=0b0b0b0b\n\n$_reply',
  };
  Finder get action => find.bySemanticsLabel(
    'Quote from Bob: …$_excerpt. Go to the quoted message',
  );
  Iterable<RequestOptions> get requests =>
      api.calls.where((request) => request.path == _path);

  Future<WorkspaceController> open({
    DriftWorkspaceCache? cache,
    bool tailHasQuote = false,
  }) async {
    SharedPreferences.setMockInitialValues({});
    api.routes.addAll({
      'POST /auth/login': (_) => {
        'accessToken': 'fixture-only',
        'refreshToken': 'fixture-only',
        'user': {'id': 'alice'},
      },
      'GET /servers/s1/setup-projection': (_) => {
        'phase': 'complete',
        'surface': 'complete',
        'blocksChat': false,
      },
      'GET /announcements/active': (_) => {'announcements': []},
      'GET /channels/threads/followed': (_) => {'threads': []},
      'POST /feature-flags/evaluate': (_) => {'evaluations': []},
      'POST /channels/$channelId/read': (_) => {},
      'GET /messages/channel/$channelId': (_) => {
        'messages': [
          {
            ...row(_target, channelId, 2),
            'content': 'Earlier. $_excerpt. Later.',
          },
          if (tailHasQuote) {...candidate, ..._resolved},
        ],
      },
      if (thread) ...{
        'GET /messages/channel/t1': (_) => {
          'messages': [
            {...row(_target, 't1', 2), 'content': 'Earlier. $_excerpt. Later.'},
          ],
        },
        'GET /messages/context/thread-root': (_) => {
          'messages': [row('thread-root', channelId, 1)],
        },
        'POST /channels/t1/read': (_) => {},
      },
      'GET $_path': (_) {
        if (!requested.isCompleted) requested.complete();
        return response.future;
      },
    });

    client = _Client(api);
    await client.login('fixture', 'fixture');
    client.selectServer('s1');
    final channel = RaftChannel({
      'id': channelId,
      'type': type,
      'name': 'one',
      if (!dm) 'joined': true,
    });
    workspace = WorkspaceController(client, cache: cache);
    workspace.server = RaftRecord({'id': 's1', 'role': 'owner'});
    workspace.loading = false;
    workspace.messageDomain.ledger.switchServer('s1');
    workspace.section = 'chat';
    if (dm) {
      workspace.dms = [channel];
    } else {
      workspace.channels = [channel];
    }
    await workspace.selectChannel(channel);
    if (thread) {
      await workspace.openThreadIdentity(
        parentChannelId: channelId,
        parentMessageId: 'thread-root',
        initialThreadChannelId: 't1',
      );
    }
    return workspace;
  }

  Future<void> emit(
    WidgetTester tester,
    String type,
    Map<String, dynamic> fields,
  ) async {
    await tester.runAsync(() async {
      client.incoming.add(RaftEvent(type, fields));
      await Future<void>.delayed(const Duration(milliseconds: 5));
    });
    await tester.pumpAndSettle();
  }

  Future<void> close() async {
    if (!response.isCompleted) response.complete(_resolved);
    workspace.dispose();
    await client.incoming.close();
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(close);
    await tester.pump(const Duration(seconds: 5));
  }
}
