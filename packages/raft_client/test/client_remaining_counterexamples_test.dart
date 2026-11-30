import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:raft_client/raft_client.dart';
import 'package:test/test.dart';

String _jwtWithExp(int expSeconds, String tag) {
  final header = base64Url.encode(utf8.encode('{"alg":"HS256","typ":"JWT"}'));
  final payload = base64Url.encode(
    utf8.encode(jsonEncode({'sub': 'alice', 'exp': expSeconds, 'jti': tag})),
  );
  return '$header.$payload.sig';
}

class _FastClockRefreshAdapter implements HttpClientAdapter {
  int refreshCalls = 0;

  ResponseBody _json(int status, Object body) => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
    },
  );

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) async {
    if (o.path == '/auth/me') {
      return _json(200, {'id': 'alice', 'name': 'alice'});
    }
    if (o.path == '/auth/refresh') {
      refreshCalls++;
      // Simulates a device whose local clock is ahead of the server: even a
      // freshly minted token has exp < DateTime.now() on the client.
      return _json(200, {
        'accessToken': _jwtWithExp(1, 'rotated-$refreshCalls'),
        'refreshToken': 'R_$refreshCalls',
      });
    }
    return _json(200, {'ok': true});
  }

  @override
  void close({bool force = false}) {}
}

class _TestSharedAuthority implements SharedSessionAuthority {
  _TestSharedAuthority(this.origin);

  final String origin;
  final _changes = StreamController<SharedSessionSnapshot?>.broadcast();
  int refreshCalls = 0;
  int _revision = 1;
  int _credentialRevision = 1;

  SharedSessionSnapshot _snapshot(String tag) => SharedSessionSnapshot(
    origin: origin,
    epoch: 'epoch-1',
    revision: _revision,
    credentialRevision: _credentialRevision,
    session: Session(
      accessToken: _jwtWithExp(1, tag),
      refreshToken: 'R_$_credentialRevision',
      cachedUser: const {'id': 'alice', 'name': 'alice'},
    ),
  );

  @override
  Stream<SharedSessionSnapshot?> get changes => _changes.stream;

  @override
  Future<SharedSessionSnapshot?> read() async => _snapshot('read-$_revision');

  @override
  Future<SharedSessionSnapshot> refresh(int revision) async {
    refreshCalls++;
    _revision++;
    _credentialRevision++;
    return _snapshot('shared-rot-$refreshCalls');
  }

  @override
  Future<void> end(SessionEndReason reason) async {}

  @override
  Future<SharedSessionSnapshot> synchronizeUser() async =>
      _snapshot('sync-$_revision');

  Future<void> dispose() => _changes.close();
}

Future<({HttpServer server, List<Completer<String>> authTokens})>
_startSocketIoHandshakeServer(int expectedHandshakes) async {
  final tokens = [
    for (var i = 0; i < expectedHandshakes; i++) Completer<String>(),
  ];
  var seen = 0;
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  unawaited(() async {
    await for (final req in server) {
      if (WebSocketTransformer.isUpgradeRequest(req)) {
        final ws = await WebSocketTransformer.upgrade(req);
        // Engine.IO v4 OPEN packet triggers Socket.IO client authFn + CONNECT.
        ws.add(
          '0{"sid":"s1","upgrades":[],"pingInterval":25000,"pingTimeout":20000}',
        );
        ws.listen((dynamic data) {
          if (data is String && data.startsWith('40')) {
            final idx = seen++;
            if (idx < tokens.length && !tokens[idx].isCompleted) {
              tokens[idx].complete(data);
            }
            ws.add('40{"sid":"ns1"}');
          }
        });
      } else {
        req.response
          ..statusCode = 200
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({'id': 'alice', 'name': 'alice'}));
        await req.response.close();
      }
    }
  }());
  return (server: server, authTokens: tokens);
}

class _RecordingAdapter implements HttpClientAdapter {
  int requests = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) async {
    requests++;
    return ResponseBody.fromString(
      jsonEncode({'ok': true}),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('Invariant-HOLD regression guards (raft_client CE-SS-10, CE-SS-11b fixed)', () {
    test('CE-SS-10 [FIXED]: Shared-session child window honors _proactiveRefreshSpacing across repeated socket handshakes', () async {
      final primaryWs = await _startSocketIoHandshakeServer(2);
      addTearDown(() => primaryWs.server.close(force: true));
      final primaryOrigin = 'http://127.0.0.1:${primaryWs.server.port}';

      // Control: primary client spaces proactive refreshes via _lastRotatedAt.
      final primaryAdapter = _FastClockRefreshAdapter();
      final primaryStore = MemorySessionStore();
      await primaryStore.write(
        primaryOrigin,
        Session(
          accessToken: _jwtWithExp(1, 'init'),
          refreshToken: 'R0',
          cachedUser: const {'id': 'alice', 'name': 'alice'},
        ),
      );
      final primary = RaftClient(
        origin: primaryOrigin,
        sessionStore: primaryStore,
        transport: Dio()..httpClientAdapter = primaryAdapter,
      );
      addTearDown(primary.dispose);
      expect(await primary.restore(), isTrue);
      primary.selectServer('s1');
      primary.connect();
      await primaryWs.authTokens[0].future;
      primary.connect();
      await primaryWs.authTokens[1].future;
      expect(primaryAdapter.refreshCalls, 1);

      // Shared-session child also spaces proactive refreshes via _lastRotatedAt.
      final childWs = await _startSocketIoHandshakeServer(3);
      addTearDown(() => childWs.server.close(force: true));
      final childOrigin = 'http://127.0.0.1:${childWs.server.port}';
      final authority = _TestSharedAuthority(childOrigin);
      addTearDown(authority.dispose);

      final child = RaftClient(
        origin: childOrigin,
        sessionStore: MemorySessionStore(),
        sharedSessionAuthority: authority,
        transport: Dio()..httpClientAdapter = _FastClockRefreshAdapter(),
      );
      addTearDown(child.dispose);
      expect(await child.restore(), isTrue);
      child.selectServer('s1');

      child.connect();
      await childWs.authTokens[0].future;
      child.connect();
      await childWs.authTokens[1].future;
      child.connect();
      await childWs.authTokens[2].future;

      expect(authority.refreshCalls, 1);
    });

    test('CE-SS-11b [FIXED]: RaftClient._sendPaced forwards UploadCancellation to RateLimitGovernor.acquire and spends no bucket budget', () async {
      var now = DateTime.utc(2026, 11, 29, 12);
      final sleepStarted = Completer<void>();
      final releaseSleep = Completer<void>();

      final gov = RateLimitGovernor(
        now: () => now,
        random: math.Random(1),
        maxWait: const Duration(seconds: 30),
        sleep: (d) async {
          if (!sleepStarted.isCompleted) sleepStarted.complete();
          await releaseSleep.future;
          now = now.add(d);
        },
      );
      final adapter = _RecordingAdapter();
      final store = MemorySessionStore();
      const origin = 'https://cancel-pace.invalid';
      await store.write(
        origin,
        Session(
          accessToken: 'A1',
          refreshToken: 'R1',
          cachedUser: const {'id': 'alice', 'name': 'alice'},
        ),
      );
      final client = RaftClient(
        origin: origin,
        sessionStore: store,
        transport: Dio()..httpClientAdapter = adapter,
        governor: gov,
      );
      addTearDown(client.dispose);
      expect(await client.restore(cachedFirst: true), isTrue);
      client.selectServer('s1');

      // Close the paced `attachments` bucket for 5 seconds via limitedBy.
      gov.limitedBy(const [
        ServerRateLimits.attachments,
      ], const Duration(seconds: 5));

      final cancellation = UploadCancellation();
      var settled = false;
      Object? error;
      final req = client
          .request('GET', '/attachments/att1/url', cancellation: cancellation)
          .then<void>(
            (_) => settled = true,
            onError: (Object e) {
              error = e;
              settled = true;
            },
          );

      await sleepStarted.future;
      cancellation.cancel();
      await Future<void>.delayed(Duration.zero);

      // Aborts immediately on cancel without waiting for sleep to finish.
      expect(settled, isTrue);
      expect(error, isA<RaftApiException>());
      await req;
      expect(adapter.requests, 0);

      // Complete the abandoned sleep so the test clock advances past the 5 s block.
      releaseSleep.complete();
      await Future<void>.delayed(Duration.zero);

      // All 90 foreground slots (0.75 * 120 = 90) remain unspent.
      for (var i = 0; i < 90; i++) {
        await gov.acquire(const [
          ServerRateLimits.attachments,
        ], RequestPriority.foreground);
      }
      // The 91st slot in the same window exceeds the 90-request foreground share
      // (60 s window > 30 s maxWait -> immediate RateLimitedException).
      await expectLater(
        gov.acquire(const [
          ServerRateLimits.attachments,
        ], RequestPriority.foreground),
        throwsA(isA<RateLimitedException>()),
      );
    });
  });
}
