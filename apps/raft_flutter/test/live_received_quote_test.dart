import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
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
  @override
  Stream<RaftEvent> get events => incoming.stream;
}

void main() {
  for (final outcome in ['verified', 'edited', 'revoked', 'denied']) {
    testWidgets('live quote from a mounted channel, $outcome', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final api = MessageAdapter();
      late final _Client client;
      late final Completer<Object> response;
      late final Completer<void> requested;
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
        'POST /channels/c1/read': (_) => {},
        'GET /messages/channel/c1': (_) => {
          'messages': [
            {...row(_target, 'c1', 2), 'content': 'Earlier. $_excerpt. Later.'},
          ],
        },
        'GET $_path': (_) {
          if (!requested.isCompleted) requested.complete();
          return response.future;
        },
      });

      final workspace = (await tester.runAsync(() async {
        client = _Client(api);
        response = Completer<Object>();
        requested = Completer<void>();
        await client.login('fixture', 'fixture');
        client.selectServer('s1');
        final channel = RaftChannel({
          'id': 'c1',
          'name': 'one',
          'joined': true,
        });
        final w = WorkspaceController(client);
        w.server = RaftRecord({'id': 's1', 'role': 'owner'});
        w.loading = false;
        w.messageDomain.ledger.switchServer('s1');
        w.section = 'chat';
        w.channels = [channel];
        await w.selectChannel(channel);
        return w;
      }))!;
      final semantics = tester.ensureSemantics();
      final candidate = {
        ...row(_carrier, 'c1', 3),
        'senderId': 'other-person',
        'content': '> $_excerpt\n> msg=0b0b0b0b\n\n$_reply',
      };
      final action = find.bySemanticsLabel(
        'Quote from Bob: …$_excerpt. Go to the quoted message',
      );
      Iterable<RequestOptions> requests() =>
          api.calls.where((request) => request.path == _path);
      Future<void> emit(String type, Map<String, dynamic> fields) async {
        await tester.runAsync(() async {
          client.incoming.add(RaftEvent(type, fields));
          await Future<void>.delayed(const Duration(milliseconds: 5));
        });
        await tester.pumpAndSettle();
      }

      try {
        await mountPage(tester, workspace, false);
        expect(paintedMessage(tester, _target), isNotNull);
        expect(requests(), isEmpty);
        await emit('message:new', candidate);
        expect(paintedMessage(tester, _carrier), isNotNull);
        expect(find.text(_reply, findRichText: true), findsOneWidget);
        expect(action, findsNothing);
        await tester.runAsync(
          () => requested.future.timeout(
            const Duration(seconds: 1),
            onTimeout: () {},
          ),
        );
        expect(requests(), hasLength(1));
        expect(requests().single.method, 'GET');
        expect(requests().single.headers['X-Server-Id'], 's1');

        if (outcome == 'verified') {
          await emit('message:new', candidate);
          expect(requests(), hasLength(1));
        } else if (outcome == 'edited') {
          await emit('message:updated', {
            ...candidate,
            'content': 'Edited without a quote.',
            'updatedAt': '2026-11-20T10:45:00.000Z',
          });
        } else if (outcome == 'revoked') {
          api.routes['GET /channels/c1'] = (_) => (403, {'error': 'Denied'});
          await tester.runAsync(() => workspace.refreshChannel('c1'));
          await tester.pumpAndSettle();
        }
        await tester.runAsync(() async {
          response.complete(
            outcome == 'denied' ? (404, {'error': 'Not found'}) : _resolved,
          );
          await Future<void>.delayed(const Duration(milliseconds: 5));
        });
        await tester.pumpAndSettle();

        if (outcome == 'verified') {
          expect(action.hitTestable(), findsOneWidget);
          await emit('message:new', candidate);
          expect(requests(), hasLength(1));
          expect(action.hitTestable(), findsOneWidget);
          await tester.tap(action.hitTestable());
          await tester.pumpAndSettle();
          expect(workspace.messageDomain.state.highlightedMessageId, _target);
        } else {
          expect(action, findsNothing);
        }
        if (outcome == 'denied') {
          expect(find.text(_reply, findRichText: true), findsOneWidget);
          expect(find.textContaining('Not found'), findsNothing);
        }
        expect(
          workspace.messageDomain.ledger.message('c1', _carrier),
          isNot(contains('resolvedQuotes')),
        );
      } finally {
        if (!response.isCompleted) response.complete(_resolved);
        semantics.dispose();
        await tester.pumpWidget(const SizedBox());
        workspace.dispose();
        await tester.runAsync(client.incoming.close);
        await tester.pump(const Duration(seconds: 5));
      }
    });
  }
}
