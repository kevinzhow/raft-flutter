import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:raft_client/raft_client.dart';
import 'package:test/test.dart';

class _RefusalAdapter implements HttpClientAdapter {
  _RefusalAdapter(this.handler);

  final FutureOr<(int, Map<String, Object?>)> Function(RequestOptions options)
  handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    final (status, body) = await handler(options);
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

Future<RaftClient> _signedInClient(_RefusalAdapter adapter) async {
  const origin = 'https://raft.example.invalid';
  final store = MemorySessionStore();
  await store.write(origin, Session(accessToken: 'tok', refreshToken: 'ref'));
  final client = RaftClient(
    origin: origin,
    transport: Dio()..httpClientAdapter = adapter,
    sessionStore: store,
  );
  await client.restore();
  client.selectServer('s1');
  return client;
}

void main() {
  test('emits mcp:legacy-write-retired event on 409 managed_mcp_legacy_write_retired (code or legacy error shape)', () async {
    final adapter = _RefusalAdapter((options) {
      if (options.path == '/auth/me') {
        return (200, {'id': 'u1', 'name': 'Ada', 'email': 'ada@example.test'});
      }
      if (options.path == '/mcp/apps/app-1/legacy') {
        return (
          409,
          {'error': 'Moved to accounts', 'code': mcpLegacyWriteRetiredCode},
        );
      }
      if (options.path == '/mcp/servers/app-2/legacy') {
        return (409, {'error': mcpLegacyWriteRetiredCode});
      }
      return (
        409,
        {'error': 'Already exists', 'code': 'managed_mcp_account_exists'},
      );
    });

    final client = await _signedInClient(adapter);
    addTearDown(client.dispose);
    final events = <RaftEvent>[];
    final sub = client.events.listen(events.add);
    addTearDown(sub.cancel);

    await expectLater(
      client.request('PUT', '/mcp/apps/app-1/legacy', data: const {}),
      throwsA(
        isA<RaftApiException>()
            .having((e) => e.status, 'status', 409)
            .having((e) => e.code, 'code', mcpLegacyWriteRetiredCode),
      ),
    );

    await expectLater(
      client.request('PUT', '/mcp/servers/app-2/legacy', data: const {}),
      throwsA(
        isA<RaftApiException>()
            .having((e) => e.status, 'status', 409)
            .having((e) => e.message, 'message', mcpLegacyWriteRetiredCode),
      ),
    );

    await expectLater(
      client.request('POST', '/mcp/apps/app-1/accounts', data: const {}),
      throwsA(
        isA<RaftApiException>().having(
          (e) => e.code,
          'code',
          'managed_mcp_account_exists',
        ),
      ),
    );

    await Future<void>.delayed(Duration.zero);
    final retired = events
        .where((e) => e.name == mcpLegacyWriteRetiredEventName)
        .toList();
    expect(retired, hasLength(2));
    expect(retired[0].payload, {'path': '/mcp/apps/app-1/legacy'});
    expect(retired[1].payload, {'path': '/mcp/servers/app-2/legacy'});
  });

  test('does not emit mcp:legacy-write-retired when unauthorized or after server switches mid-flight', () async {
    final gate = Completer<void>();
    final adapter = _RefusalAdapter((options) async {
      if (options.path == '/auth/me') {
        return (200, {'id': 'u1', 'name': 'Ada', 'email': 'ada@example.test'});
      }
      if (options.path == '/mcp/apps/app-slow/write') {
        await gate.future;
      }
      return (409, {'error': 'Moved', 'code': mcpLegacyWriteRetiredCode});
    });

    final client = await _signedInClient(adapter);
    addTearDown(client.dispose);
    final events = <RaftEvent>[];
    final sub = client.events.listen(events.add);
    addTearDown(sub.cancel);

    // Unauthorized request never emits.
    await expectLater(
      client.request(
        'PUT',
        '/mcp/apps/app-1/legacy',
        data: const {},
        authorized: false,
      ),
      throwsA(isA<RaftApiException>()),
    );

    // In-flight request whose server switched before the 409 landed never emits.
    final pending = client.request(
      'PUT',
      '/mcp/apps/app-slow/write',
      data: const {},
    );
    await Future<void>.delayed(Duration.zero);
    client.selectServer('s2');
    gate.complete();
    await expectLater(pending, throwsA(isA<RaftApiException>()));

    await Future<void>.delayed(Duration.zero);
    expect(
      events.where((e) => e.name == mcpLegacyWriteRetiredEventName),
      isEmpty,
    );
  });
}
