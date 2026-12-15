// Editing and deleting your own message, and Delete for me (server 1.63
// routes/messageMutations.ts and services/messageMutationService.ts; Web
// components/message/messageMutationClient.ts): what each call sends, how
// its answer is read, and how every refusal comes back.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:raft_client/raft_client.dart';
import 'package:test/test.dart';

const _until = '2026-12-02T09:02:00.000Z';

class _Adapter implements HttpClientAdapter {
  final calls = <RequestOptions>[];
  final answers = <String, (int, Object?, Map<String, String>)>{};
  bool offline = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    calls.add(options);
    if (offline) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    final (status, body, headers) =
        answers['${options.method} ${options.path}'] ??
        (200, {'ok': true}, const <String, String>{});
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
        for (final entry in headers.entries) entry.key: [entry.value],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Future<(RaftClient, _Adapter, List<Duration>)> _client() async {
  final store = MemorySessionStore();
  await store.write(
    'https://example.invalid',
    Session(accessToken: 'a', refreshToken: 'r', cachedUser: {'id': 'me'}),
  );
  final adapter = _Adapter();
  adapter.answers['GET /auth/me'] = (200, {'id': 'me'}, const {});
  final slept = <Duration>[];
  final client = RaftClient(
    origin: 'https://example.invalid',
    sessionStore: store,
    transport: Dio()..httpClientAdapter = adapter,
    sleep: (d) async => slept.add(d),
  );
  addTearDown(client.dispose);
  await client.restore(cachedFirst: true);
  await client.sessionValidated;
  client.serverId = 'srv-current';
  adapter.calls.clear();
  return (client, adapter, slept);
}

/// A desktop window's credentials, owned by the primary window.
class _SharedAuthority implements SharedSessionAuthority {
  final _changes = StreamController<SharedSessionSnapshot?>.broadcast();
  final _snapshot = SharedSessionSnapshot(
    origin: 'https://example.invalid',
    epoch: 'e1',
    revision: 1,
    session: Session(
      accessToken: 'shared-a',
      refreshToken: 'r',
      cachedUser: const {'id': 'me'},
    ),
  );

  /// The primary window signed out.
  void signOut() => _changes.add(null);

  @override
  Stream<SharedSessionSnapshot?> get changes => _changes.stream;
  @override
  Future<SharedSessionSnapshot?> read() async => _snapshot;
  @override
  Future<SharedSessionSnapshot> refresh(int revision) async => _snapshot;
  @override
  Future<void> end(SessionEndReason reason) async => signOut();
  @override
  Future<SharedSessionSnapshot> synchronizeUser() async => _snapshot;
}

Future<MessageMutationException> _refused(Future<Object?> call) async {
  try {
    await call;
  } on MessageMutationException catch (error) {
    return error;
  }
  throw StateError('expected a refusal');
}

void main() {
  group('the four requests', () {
    test('Begin edit reads the server copy, revision and window', () async {
      final (client, adapter, _) = await _client();
      adapter.answers['GET /messages/m%201/edit'] = (
        200,
        {'content': 'hi', 'bodyRevision': '3', 'mutableUntil': _until},
        const {},
      );
      final start = await client.beginEdit('m 1');
      expect(start.content, 'hi');
      expect(start.bodyRevision, BigInt.from(3));
      expect(start.mutableUntil, DateTime.parse(_until));
      final call = adapter.calls.single;
      expect(call.method, 'GET');
      // The id is one path segment, escaped.
      expect(call.uri.path, endsWith('/messages/m%201/edit'));
    });

    test('a revision may come as a number', () async {
      final (client, adapter, _) = await _client();
      adapter.answers['GET /messages/m1/edit'] = (
        200,
        {'content': 'hi', 'bodyRevision': 3, 'mutableUntil': _until},
        const {},
      );
      expect((await client.beginEdit('m1')).bodyRevision, BigInt.from(3));
    });

    test('Save sends the text, the revision it was made from and its '
        'request id, and reads the new revision', () async {
      final (client, adapter, _) = await _client();
      adapter.answers['PATCH /messages/m1'] = (
        200,
        {
          'messageId': 'm1',
          'bodyRevision': '4',
          'editedAt': _until,
          'readBefore': {'agents': 2},
          'mutationWindowMs': 120000,
        },
        const {},
      );
      final saved = await client.saveEdit(
        'm1',
        content: 'new words',
        expectedRevision: BigInt.from(3),
        requestId: 'r1',
      );
      expect(saved.bodyRevision, BigInt.from(4));
      expect(saved.editedAt, DateTime.parse(_until));
      final call = adapter.calls.single;
      expect(call.method, 'PATCH');
      // The server reads a string or a safe integer; a string keeps every
      // revision exact.
      expect(call.data, {
        'content': 'new words',
        'expectedRevision': '3',
        'requestId': 'r1',
      });
    });

    test('Delete for everyone sends no body and reads deletedAt', () async {
      final (client, adapter, _) = await _client();
      adapter.answers['DELETE /messages/m1'] = (
        200,
        {
          'messageId': 'm1',
          'deletedAt': _until,
          'deletedBy': 'author',
          'readBefore': {'agents': 3},
        },
        const {},
      );
      final deleted = await client.deleteForEveryone('m1');
      expect(deleted.deletedAt, DateTime.parse(_until));
      final call = adapter.calls.single;
      expect(call.method, 'DELETE');
      expect(call.data, isNull);
      expect(call.headers['X-Server-Id'], 'srv-current');
    });

    test('Delete for me sends no body and reads the hide', () async {
      final (client, adapter, _) = await _client();
      adapter.answers['PUT /messages/m1/hidden'] = (
        200,
        {'messageId': 'm1', 'channelId': 'c1', 'hidden': true},
        const {},
      );
      expect(await client.hideForMe('m1'), (
        messageId: 'm1',
        channelId: 'c1',
        hiddenForMe: false,
      ));
      expect(adapter.calls.single.method, 'PUT');
      expect(adapter.calls.single.data, isNull);
      // A thread root that keeps its replies stays as a placeholder.
      adapter.answers['PUT /messages/m1/hidden'] = (
        200,
        {
          'messageId': 'm1',
          'channelId': 'c1',
          'hidden': true,
          'hiddenForMe': true,
        },
        const {},
      );
      expect((await client.hideForMe('m1')).hiddenForMe, isTrue);
    });

    test(
      'a delete made on one server names that server after a switch',
      () async {
        final (client, adapter, _) = await _client();
        adapter.answers['DELETE /messages/m1'] = (
          200,
          {'messageId': 'm1', 'deletedAt': _until},
          const {},
        );
        adapter.answers['PUT /messages/m2/hidden'] = (
          200,
          {'messageId': 'm2', 'channelId': 'c1', 'hidden': true},
          const {},
        );
        client.serverId = 'srv-other';
        await client.deleteForEveryone('m1', serverId: 'srv-a');
        await client.hideForMe('m2', serverId: 'srv-a');
        expect(
          [for (final call in adapter.calls) call.headers['X-Server-Id']],
          ['srv-a', 'srv-a'],
        );
      },
    );

    test(
      'an empty server id names no server: the current one goes, as on '
      'Web (messageMutationClient.ts `onServer`, Martin P3-3 on #964)',
      () async {
        final (client, adapter, _) = await _client();
        adapter.answers['DELETE /messages/m1'] = (
          200,
          {'messageId': 'm1', 'deletedAt': _until},
          const {},
        );
        adapter.answers['PUT /messages/m2/hidden'] = (
          200,
          {'messageId': 'm2', 'channelId': 'c1', 'hidden': true},
          const {},
        );
        client.serverId = 'srv-current';
        await client.deleteForEveryone('m1', serverId: '');
        await client.hideForMe('m2', serverId: '');
        await client.hideForMe('m2', serverId: '', leaving: true);
        expect(
          [for (final call in adapter.calls) call.headers['X-Server-Id']],
          ['srv-current', 'srv-current', 'srv-current'],
        );
      },
    );

    test('a delete sent as the session ends still goes, with that '
        "session's token and its server", () async {
      final (client, adapter, _) = await _client();
      adapter.answers['DELETE /messages/m1'] = (
        200,
        {'messageId': 'm1', 'deletedAt': _until},
        const {},
      );
      adapter.answers['PUT /messages/m2/hidden'] = (
        200,
        {'messageId': 'm2', 'channelId': 'c1', 'hidden': true},
        const {},
      );
      // Web endMessageDeletesForSignOut: what waits is sent as the sign-out
      // starts, and the sign-out goes on at once and clears the session.
      late Future<Object?> deleted, hidden;
      client.whenSessionEnds(() {
        deleted = client.deleteForEveryone(
          'm1',
          serverId: 'srv-a',
          leaving: true,
        );
        hidden = client.hideForMe('m2', leaving: true);
      });
      await client.logout();
      await deleted;
      await hidden;
      expect(
        [
          for (final call in adapter.calls)
            if (call.path.startsWith('/messages/'))
              (
                call.method,
                call.path,
                call.headers['Authorization'],
                call.headers['X-Server-Id'],
              ),
        ],
        [
          ('DELETE', '/messages/m1', 'Bearer a', 'srv-a'),
          ('PUT', '/messages/m2/hidden', 'Bearer a', 'srv-current'),
        ],
      );
    });
  });

  group('an answer this client cannot read is a failure', () {
    Future<void> expectUnknown(
      String route,
      Object? body,
      Future<Object?> Function(RaftClient) call,
    ) async {
      final (client, adapter, _) = await _client();
      adapter.answers[route] = (200, body, const {});
      final error = await _refused(call(client));
      expect(error.refusal, MessageMutationRefusal.unknown, reason: route);
    }

    test('a delete without deletedAt', () async {
      await expectUnknown('DELETE /messages/m1', {
        'messageId': 'm1',
      }, (c) => c.deleteForEveryone('m1'));
      await expectUnknown('DELETE /messages/m1', {
        'messageId': 'm1',
        'deletedAt': 'not a time',
      }, (c) => c.deleteForEveryone('m1'));
    });

    test('a save without bodyRevision or editedAt', () async {
      Future<Object?> save(RaftClient c) => c.saveEdit(
        'm1',
        content: 'x',
        expectedRevision: BigInt.one,
        requestId: 'r',
      );
      await expectUnknown('PATCH /messages/m1', {'editedAt': _until}, save);
      await expectUnknown('PATCH /messages/m1', {'bodyRevision': '2'}, save);
      await expectUnknown('PATCH /messages/m1', {
        'bodyRevision': '0',
        'editedAt': _until,
      }, save);
    });

    test('a begin without its text, revision or window', () async {
      Future<Object?> begin(RaftClient c) => c.beginEdit('m1');
      await expectUnknown('GET /messages/m1/edit', {'content': 'hi'}, begin);
      await expectUnknown('GET /messages/m1/edit', {
        'content': 'hi',
        'bodyRevision': '1',
      }, begin);
      await expectUnknown('GET /messages/m1/edit', {
        'bodyRevision': '1',
        'mutableUntil': _until,
      }, begin);
    });

    test('a hide without its shape', () async {
      await expectUnknown('PUT /messages/m1/hidden', {
        'messageId': 'm1',
      }, (c) => c.hideForMe('m1'));
    });
  });

  group('refusals', () {
    test('a revision conflict carries the current text and revision', () async {
      final (client, adapter, _) = await _client();
      adapter.answers['PATCH /messages/m1'] = (
        409,
        {
          'code': 'message_revision_conflict',
          'error': 'Message changed.',
          'bodyRevision': '2',
          'content': 'theirs',
        },
        const {},
      );
      final error = await _refused(
        client.saveEdit(
          'm1',
          content: 'mine',
          expectedRevision: BigInt.one,
          requestId: 'r',
        ),
      );
      expect(error.refusal, MessageMutationRefusal.revisionConflict);
      expect(error.status, 409);
      expect(error.current?.content, 'theirs');
      expect(error.current?.bodyRevision, BigInt.two);
    });

    test('too many edits comes back at once with its wait, and does not '
        'hold back sending messages', () async {
      final (client, adapter, slept) = await _client();
      adapter.answers['PATCH /messages/m1'] = (
        429,
        {'code': 'rate_limited', 'error': 'Too many edits. Try again later.'},
        const {'retry-after': '60'},
      );
      final error = await _refused(
        client.saveEdit(
          'm1',
          content: 'x',
          expectedRevision: BigInt.one,
          requestId: 'r',
        ),
      );
      expect(error.refusal, MessageMutationRefusal.rateLimited);
      expect(error.retryAfter, const Duration(seconds: 60));
      // Not waited out (60 s is past the longest wait this client takes):
      // one request, no sleep.
      expect(adapter.calls, hasLength(1));
      expect(slept, isEmpty);
      // The server's own edit limit is not the message limiter: sending a
      // message right after goes out at once.
      expect(client.governor.blockedFor(ServerRateLimits.messages.id), isNull);
      await client.post('/messages', data: {'content': 'still here'});
      expect(adapter.calls.map((c) => '${c.method} ${c.path}'), [
        'PATCH /messages/m1',
        'POST /messages',
      ]);
      expect(slept, isEmpty);
    });

    test('too many edits comes back at once even when the wait the server '
        'asks for is short enough to wait out (Martin P3-1 on #964)', () async {
      final (client, adapter, slept) = await _client();
      adapter.answers['PATCH /messages/m1'] = (
        429,
        {'code': 'rate_limited', 'error': 'Too many edits. Try again later.'},
        const {'retry-after': '2'},
      );
      final error = await _refused(
        client.saveEdit(
          'm1',
          content: 'x',
          expectedRevision: BigInt.one,
          requestId: 'r',
        ),
      );
      // The edit shows "Save again in 2 seconds" at once: the client neither
      // sleeps nor asks again.
      expect(error.refusal, MessageMutationRefusal.rateLimited);
      expect(error.retryAfter, const Duration(seconds: 2));
      expect(adapter.calls, hasLength(1));
      expect(slept, isEmpty);
    });

    test('too many edits with no Retry-After names no wait: the edit words '
        'it as a minute, as Web does (Martin P3-1 on #969)', () async {
      final (client, adapter, slept) = await _client();
      adapter.answers['PATCH /messages/m1'] = (
        429,
        {'code': 'rate_limited', 'error': 'Too many edits. Try again later.'},
        const {},
      );
      final error = await _refused(
        client.saveEdit(
          'm1',
          content: 'x',
          expectedRevision: BigInt.one,
          requestId: 'r',
        ),
      );
      expect(error.refusal, MessageMutationRefusal.rateLimited);
      expect(error.retryAfter, isNull);
      expect(adapter.calls, hasLength(1));
      expect(slept, isEmpty);
      expect(client.governor.blockedFor(ServerRateLimits.messages.id), isNull);
    });

    test('a window refusal carries the server window', () async {
      final (client, adapter, _) = await _client();
      adapter.answers['DELETE /messages/m1'] = (
        409,
        {
          'code': 'message_mutation_window_expired',
          'error': 'The time to edit or delete this message has expired.',
          'mutationWindowMs': 120000,
        },
        const {},
      );
      final error = await _refused(client.deleteForEveryone('m1'));
      expect(error.refusal, MessageMutationRefusal.windowExpired);
      expect(error.mutationWindow, const Duration(minutes: 2));
    });

    test('every code the server sends maps to its own refusal', () async {
      const codes = {
        'message_not_found': (404, MessageMutationRefusal.notFound),
        'edit_unavailable': (409, MessageMutationRefusal.editUnavailable),
        'channel_read_only': (403, MessageMutationRefusal.channelReadOnly),
        'message_deleted': (409, MessageMutationRefusal.messageDeleted),
        'message_mutation_window_expired': (
          409,
          MessageMutationRefusal.windowExpired,
        ),
        'edit_limit_reached': (409, MessageMutationRefusal.editLimitReached),
        'message_revision_conflict': (
          409,
          MessageMutationRefusal.revisionConflict,
        ),
        'rate_limited': (429, MessageMutationRefusal.rateLimited),
        'invalid_request': (400, MessageMutationRefusal.invalidRequest),
        'idempotency_conflict': (
          409,
          MessageMutationRefusal.idempotencyConflict,
        ),
        'channel_conversion_in_progress': (
          409,
          MessageMutationRefusal.channelConversionInProgress,
        ),
        'assistant_mutation_forbidden': (
          403,
          MessageMutationRefusal.assistantMutationForbidden,
        ),
      };
      final (client, adapter, _) = await _client();
      for (final MapEntry(key: code, value: (status, refusal))
          in codes.entries) {
        adapter.answers['PATCH /messages/m1'] = (
          status,
          {'code': code, 'error': 'refused'},
          const {},
        );
        final error = await _refused(
          client.saveEdit(
            'm1',
            content: 'x',
            expectedRevision: BigInt.one,
            requestId: 'r',
          ),
        );
        expect(error.refusal, refusal, reason: code);
        expect(error.status, status, reason: code);
      }
    });

    test('an unknown code, a server error and no connection read as '
        'unknown', () async {
      final (client, adapter, _) = await _client();
      adapter.answers['GET /messages/m1/edit'] = (
        400,
        {'code': 'something_new', 'error': '?'},
        const {},
      );
      expect(
        (await _refused(client.beginEdit('m1'))).refusal,
        MessageMutationRefusal.unknown,
      );
      adapter.answers['DELETE /messages/m1'] = (
        500,
        {'error': 'Could not change the message'},
        const {},
      );
      final failed = await _refused(client.deleteForEveryone('m1'));
      expect(failed.refusal, MessageMutationRefusal.unknown);
      expect(failed.status, 500);
      adapter.offline = true;
      final offline = await _refused(client.hideForMe('m1'));
      expect(offline.refusal, MessageMutationRefusal.unknown);
      expect(offline.status, isNull);
    });

    test('a hide that is not found is not found', () async {
      final (client, adapter, _) = await _client();
      adapter.answers['PUT /messages/m1/hidden'] = (
        404,
        {'code': 'message_not_found', 'error': 'Message not found'},
        const {},
      );
      expect(
        (await _refused(client.hideForMe('m1'))).refusal,
        MessageMutationRefusal.notFound,
      );
    });
  });

  group('what a message row says about edits and deletes', () {
    RaftMessage message(Map<String, dynamic> extra) => RaftMessage({
      'id': 'm1',
      'channelId': 'c1',
      'createdAt': '2026-12-02T09:00:00.000Z',
      ...extra,
    });

    test('mutableUntil is the server window end, or null', () {
      expect(
        message({'mutableUntil': _until}).mutableUntil,
        DateTime.parse(_until),
      );
      expect(message({}).mutableUntil, isNull);
      expect(message({'mutableUntil': ''}).mutableUntil, isNull);
      expect(message({'mutableUntil': 'soon'}).mutableUntil, isNull);
    });

    test('bodyRevision reads a positive whole number, exactly', () {
      expect(message({'bodyRevision': 3}).bodyRevision, BigInt.from(3));
      expect(message({'bodyRevision': '3'}).bodyRevision, BigInt.from(3));
      expect(
        message({'bodyRevision': '9223372036854775808'}).bodyRevision,
        BigInt.parse('9223372036854775808'),
      );
      for (final bad in [
        null,
        0,
        -1,
        '0',
        '03',
        '1.5',
        1.5,
        '',
        '12345678901234567890',
        true,
      ]) {
        expect(
          message({'bodyRevision': bad}).bodyRevision,
          isNull,
          reason: '$bad',
        );
      }
    });

    test('deletedBy reads only the server words', () {
      expect(
        message({'deletedAt': _until, 'deletedBy': 'author'}).deletedBy,
        MessageDeletedBy.author,
      );
      expect(
        message({'deletedAt': _until, 'deletedBy': 'owner'}).deletedBy,
        MessageDeletedBy.owner,
      );
      expect(message({'deletedAt': _until}).deletedBy, isNull);
      expect(
        message({'deletedAt': _until, 'deletedBy': 'someone'}).deletedBy,
        isNull,
      );
      // Not deleted: nobody deleted it, whatever the row says.
      expect(message({'deletedBy': 'author'}).deletedBy, isNull);
    });
  });

  group("a desktop window's shared session", () {
    Future<(RaftClient, _Adapter, _SharedAuthority, List<String>)> window([
      _SharedAuthority? shared,
    ]) async {
      final adapter = _Adapter();
      adapter.answers['GET /auth/me'] = (200, {'id': 'me'}, const {});
      adapter.answers['DELETE /messages/m1'] = (
        200,
        {'messageId': 'm1', 'deletedAt': _until},
        const {},
      );
      final authority = shared ?? _SharedAuthority();
      final client = RaftClient(
        origin: 'https://example.invalid',
        sessionStore: MemorySessionStore(),
        sharedSessionAuthority: authority,
        transport: Dio()..httpClientAdapter = adapter,
      );
      addTearDown(client.dispose);
      expect(await client.restore(), isTrue);
      client.selectServer('srv-a');
      final ended = <String>[];
      client.whenSessionEnds(() {
        ended.add('ended');
        unawaited(client.deleteForEveryone('m1', leaving: true));
      });
      return (client, adapter, authority, ended);
    }

    test('ending because the primary window signed out still sends a '
        "write with this session's token", () async {
      final (_, adapter, authority, ended) = await window();
      authority.signOut();
      await pumpEventQueue();
      expect(ended, ['ended']);
      final call = adapter.calls.singleWhere(
        (call) => call.path == '/messages/m1',
      );
      expect(call.headers['Authorization'], 'Bearer shared-a');
      expect(call.headers['X-Server-Id'], 'srv-a');
    });

    test('its own sign-out ends it once', () async {
      final (client, _, _, ended) = await window();
      await client.logout();
      await pumpEventQueue();
      expect(ended, ['ended']);
    });

    test('a window that closes ends its own session, not the other '
        "windows'", () async {
      final (closing, closingAdapter, authority, closed) = await window();
      final (staying, _, _, stayed) = await window(authority);
      await closing.dispose();
      expect(closed, ['ended']);
      final call = closingAdapter.calls.singleWhere(
        (call) => call.path == '/messages/m1',
      );
      expect(call.headers['Authorization'], 'Bearer shared-a');
      expect(stayed, isEmpty);
      expect(staying.signedIn, isTrue);
    });
  });

  group('a client that is disposed', () {
    test('ends its session first: what waits goes with its token, and a '
        'sign-out before it ended it already', () async {
      final (client, adapter, _) = await _client();
      adapter.answers['DELETE /messages/m1'] = (
        200,
        {'messageId': 'm1', 'deletedAt': _until},
        const {},
      );
      var ended = 0;
      client.whenSessionEnds(() {
        ended++;
        unawaited(client.deleteForEveryone('m1', leaving: true));
      });
      await client.dispose();
      expect(ended, 1);
      final call = adapter.calls.singleWhere(
        (call) => call.path == '/messages/m1',
      );
      expect(call.headers['Authorization'], 'Bearer a');
    });

    test('after a sign-out runs nothing again', () async {
      final (client, _, _) = await _client();
      var ended = 0;
      client.whenSessionEnds(() => ended++);
      await client.logout();
      await client.dispose();
      expect(ended, 1);
    });
  });

  group('what waits on a workspace', () {
    test('ends once, as the server, the sign-in or the client changes; '
        'not when stopped, nor for the same server again', () async {
      final (client, _, _) = await _client();
      client.selectServer('srv-a');
      final ended = <String>[];
      client.whenWorkspaceEnds(() => ended.add('switched'));
      client.whenWorkspaceEnds(() => ended.add('stopped'))();
      client.selectServer('srv-a');
      expect(ended, isEmpty);
      client.selectServer('srv-b');
      client.selectServer('srv-c');
      expect(ended, ['switched']);

      client.whenWorkspaceEnds(() => ended.add('signed out'));
      await client.logout();
      expect(ended, ['switched', 'signed out']);
      client.whenWorkspaceEnds(() => ended.add('disposed'));
      await client.dispose();
      expect(ended, ['switched', 'signed out', 'disposed']);
    });
  });

  group('a write sent as the session ends, over a real connection', () {
    late HttpServer server;
    late RaftClient client;
    final hits = <String>[];
    // A server that answers the delete after a while, and never answers m2.
    setUp(() async {
      hits.clear();
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        final key = '${request.method} ${request.uri.path}';
        hits.add(key);
        final Object? body = switch (key) {
          'GET /api/auth/me' => {'id': 'me'},
          'POST /api/auth/logout' => const <String, Object>{},
          'DELETE /api/messages/m1' => {'messageId': 'm1', 'deletedAt': _until},
          'DELETE /api/messages/m2' => null,
          _ => {'error': 'Unexpected endpoint'},
        };
        if (key == 'DELETE /api/messages/m2') return;
        if (key == 'DELETE /api/messages/m1') {
          await Future<void>.delayed(const Duration(milliseconds: 120));
        }
        request.response
          ..headers.contentType = ContentType.json
          ..write(jsonEncode(body));
        await request.response.close();
      });
      final store = MemorySessionStore();
      final origin = 'http://127.0.0.1:${server.port}';
      await store.write(
        origin,
        Session(accessToken: 'a', refreshToken: 'r', cachedUser: {'id': 'me'}),
      );
      // The platform's own adapter: closing it ends its open connections.
      client = RaftClient(
        origin: origin,
        sessionStore: store,
        transport: Dio(),
      );
      await client.restore(cachedFirst: true);
      await client.sessionValidated;
      client.serverId = 'srv-a';
    });
    tearDown(() => server.close(force: true));

    test('a workspace disposed at once still sends it, and reads the '
        'answer', () async {
      final deleted = client.deleteForEveryone('m1', leaving: true);
      final disposing = client.dispose();
      expect((await deleted).deletedAt, DateTime.parse(_until));
      await disposing;
      expect(hits, contains('DELETE /api/messages/m1'));
    });

    test('a sign-out followed by dispose lets it finish', () async {
      late Future<({DateTime deletedAt})> deleted;
      client.whenSessionEnds(
        () => deleted = client.deleteForEveryone('m1', leaving: true),
      );
      await client.logout();
      final disposing = client.dispose();
      expect((await deleted).deletedAt, DateTime.parse(_until));
      await disposing;
    });

    test('one that is never answered holds dispose only for a while', () async {
      final unanswered = client.deleteForEveryone('m2', leaving: true);
      unawaited(unanswered.then<void>((_) {}, onError: (Object _) {}));
      final clock = Stopwatch()..start();
      await client.dispose();
      expect(hits, contains('DELETE /api/messages/m2'));
      expect(
        clock.elapsed,
        lessThan(RaftClient.leavingGrace + const Duration(seconds: 2)),
      );
    });
  });
}
