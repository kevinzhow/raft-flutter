import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart' show CancelToken;
import 'package:raft_client/raft_client.dart';
import 'package:raft_client/system_proxy.dart';
import 'package:test/test.dart';
import 'package:web_socket/web_socket.dart' as ws;

import 'support/dictation_loopback_tls.dart';

const _scope = 'ca637c27-17b7-4363-8b55-5129588e474c';
const _permit = 'disposable fixture & receipt';
const _accountHeader = 'Bearer disposable-session';
const _quotaReset = '2026-12-11T00:00:00Z';

class _CaptureBackend implements RaftCaptureBackend {
  _CaptureBackend(this.pcm);
  final StreamController<Uint8List> pcm;
  @override
  Future<bool> hasPermission({required bool request}) async => true;
  @override
  Future<List<RaftCaptureDevice>> devices() async => [];
  @override
  Future<Stream<Uint8List>> start(String? deviceId) async => pcm.stream;
  @override
  Future<void> stop() async {
    pcm.add(Uint8List.fromList([3, 0]));
    unawaited(pcm.close());
  }

  @override
  Future<void> cancel() async => unawaited(pcm.close());
  @override
  Future<void> dispose() async {}
}

class _Fixtures {
  _Fixtures(this.api, this.peer);

  final HttpServer api, peer;
  final permitRequests = <Map<String, dynamic>>[];
  final reports = <Map<String, dynamic>>[];
  final controls = <Map<String, dynamic>>[];
  final pcm = <Uint8List>[];
  final opened = Completer<void>();
  final requested = Completer<void>();
  final beforeReady = Completer<void>();
  final audioArrived = Completer<void>();
  final stopArrived = Completer<void>();
  final closedByClient = Completer<void>();
  final pendingUpgrade = Completer<void>();
  final errors = <Object>[];
  final sockets = <WebSocket>[];
  Socket? _parkedUpgrade;
  Future<void>? holdPermit;
  Future<void>? holdReady;
  DateTime? permitExpiry;
  var response = 201;
  var plainPermitError = false;
  var dropPermitConnection = false;
  var allowInsecurePermit = false;
  var parkHandshake = false;
  var refuseHandshake = false;
  var completeAfterStop = true;
  String? preReadyError;
  String quotaReset = _quotaReset;

  static Future<_Fixtures> start(SecurityContext tls) async {
    final fixtures = _Fixtures(
      await HttpServer.bindSecure(InternetAddress.loopbackIPv4, 0, tls),
      await HttpServer.bindSecure(InternetAddress.loopbackIPv4, 0, tls),
    );
    fixtures.api.listen(fixtures._respond);
    fixtures.peer.listen(fixtures._open);
    return fixtures;
  }

  String get origin => 'https://127.0.0.1:${api.port}';

  Uri get peerUri => Uri.parse('wss://127.0.0.1:${peer.port}/proxy/stream')
      .replace(
        queryParameters: {
          'arg': ['a', 'b'],
          'permit': _permit,
        },
      );

  Future<void> _respond(HttpRequest request) async {
    try {
      expect(request.method, 'POST');
      final body = jsonDecode(await utf8.decoder.bind(request).join());
      final reply = request.response;
      reply.headers.contentType = ContentType.json;
      if (request.uri.path == '/api/auth/login') {
        reply.write(
          jsonEncode({
            'accessToken': 'disposable-session',
            'refreshToken': 'disposable-refresh',
            'user': {'id': 'alice'},
          }),
        );
      } else if (request.uri.path == '/api/auth/logout') {
        expect(body, {'refreshToken': 'disposable-refresh'});
        reply.statusCode = 204;
      } else {
        expect(request.headers.value('X-Server-Id'), 's1');
        expect(request.headers.value('Authorization'), _accountHeader);
        if (request.uri.path == '/api/voice/dictation/permits') {
          permitRequests.add(Map<String, dynamic>.from(body as Map));
          if (!requested.isCompleted) requested.complete();
          await holdPermit;
          if (dropPermitConnection) {
            final socket = await reply.detachSocket(writeHeaders: false);
            socket.destroy();
            return;
          }
          reply.statusCode = response;
          if (plainPermitError) {
            reply.headers.contentType = ContentType.text;
            if (response == 429) reply.headers.set('Retry-After', '60');
            reply.write('Fixture permit refused');
          } else if (response == 429) {
            reply.headers.set('Retry-After', '60');
            reply.write(
              jsonEncode({
                'code': 'dictation_rate_limited',
                'error': 'Retry later.',
              }),
            );
          } else {
            final scheme = allowInsecurePermit ? 'ws' : 'wss';
            reply.write(
              jsonEncode({
                'permit': _permit,
                'url':
                    '$scheme://127.0.0.1:${peer.port}/proxy/stream?arg=a&arg=b',
                'expiresAt':
                    (permitExpiry ??
                            DateTime.now().add(const Duration(minutes: 1)))
                        .toIso8601String(),
                'sessionId': 'issued-session',
                'maxDurationSeconds': 30,
                'quota': {
                  'usedSeconds': 1,
                  'limitSeconds': 60,
                  'remainingSeconds': 59,
                  'resetsAt': quotaReset,
                },
              }),
            );
          }
        } else {
          expect(request.uri.path, '/api/voice/dictation/feedback');
          reports.add(Map<String, dynamic>.from(body as Map));
          reply.statusCode = 204;
        }
      }
      await reply.close();
    } catch (error) {
      errors.add(error);
      await request.response.close();
    }
  }

  void sendText(String text, int stable, {bool refined = false}) {
    sockets.single.add(
      jsonEncode({
        'deck': 'text',
        'text': text,
        'stable_len': stable,
        'refined': refined,
      }),
    );
  }

  Future<void> _open(HttpRequest request) async {
    try {
      expect(request.uri.path, '/proxy/stream');
      expect(request.uri.queryParameters['permit'], _permit);
      expect(request.uri.queryParametersAll['arg'], ['a', 'b']);
      expect(request.headers.value('Authorization'), isNull);
      expect(request.headers.value('X-Server-Id'), isNull);
      if (refuseHandshake) {
        request.response.statusCode = HttpStatus.forbidden;
        await request.response.close();
        return;
      }
      if (parkHandshake) {
        final pending = await request.response.detachSocket(
          writeHeaders: false,
        );
        _parkedUpgrade = pending;
        pendingUpgrade.complete();
        await pending.drain<void>();
        return;
      }
      final socket = await WebSocketTransformer.upgrade(request);
      sockets.add(socket);
      opened.complete();
      await for (final value in socket) {
        if (value is List<int>) {
          pcm.add(Uint8List.fromList(value));
          if (!audioArrived.isCompleted) audioArrived.complete();
          sendText('字🙂', 50);
          continue;
        }
        final frame = Map<String, dynamic>.from(
          jsonDecode(value as String) as Map,
        );
        controls.add(frame);
        switch (frame['deck']) {
          case 'start':
            beforeReady.complete();
            await holdReady;
            if (preReadyError case final code?) {
              socket.add(jsonEncode({'deck': 'error', 'code': code}));
            } else {
              socket.add('{"deck":"ready"}');
            }
          case 'stop':
            stopArrived.complete();
            if (completeAfterStop) {
              sendText('字🙂尾', 3, refined: true);
              socket.add('{"deck":"done"}');
            }
          default:
            fail('unexpected control frame');
        }
      }
    } catch (error) {
      errors.add(error);
    } finally {
      if (!closedByClient.isCompleted) closedByClient.complete();
    }
  }

  void closePendingUpgrade() => _parkedUpgrade?.destroy();

  Future<void> close() async {
    closePendingUpgrade();
    await Future.wait([
      for (final socket in sockets) socket.close(),
      api.close(force: true),
      peer.close(force: true),
    ]);
    expect(errors, isEmpty);
  }
}

class _TrustOnlyFixture extends HttpOverrides {
  _TrustOnlyFixture(this.fixture);
  final SecurityContext fixture;

  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(fixture);
}

void main() {
  late SecurityContext tls, trust;

  setUpAll(() {
    final certificate = utf8.encode(dictationTestCertificate);
    tls = SecurityContext()
      ..useCertificateChainBytes(certificate)
      ..usePrivateKeyBytes(utf8.encode(dictationTestKey));
    trust = SecurityContext(withTrustedRoots: false)
      ..setTrustedCertificatesBytes(certificate);
  });

  Future<void> run(Future<void> Function(_Fixtures, RaftClient) body) =>
      HttpOverrides.runWithHttpOverrides(() async {
        final fixtures = await _Fixtures.start(tls);
        addTearDown(fixtures.close);
        final previous = SystemProxy.instance;
        final direct = SystemProxy(resolver: const NoSystemProxyResolver())
          ..configure(const ProxySettings(mode: ProxyMode.direct));
        SystemProxy.instance = direct;
        addTearDown(() async {
          SystemProxy.instance = previous;
          await direct.dispose();
        });

        final client = RaftClient(
          origin: fixtures.origin,
          sessionStore: MemorySessionStore(),
        );
        addTearDown(client.dispose);
        await client.login('fixture@localhost.invalid', 'test-only');
        client.selectServer('s1');
        await body(fixtures, client);
      }, _TrustOnlyFixture(trust));

  for (final (code, reset, reason, details) in [
    ('E_QUOTA', _quotaReset, 'quota_exceeded', {'resetsAt': _quotaReset}),
    ('quota_exceeded', 'invalid time', 'quota_exceeded', null),
    ('unexpected_frame_code', _quotaReset, 'connection_lost', null),
  ]) {
    test(
      'pre-ready $code with reset "$reset" only retains usable quota details',
      () => run((wire, client) async {
        wire
          ..preReadyError = code
          ..quotaReset = reset;
        final capture = StreamController<Uint8List>();
        final session = client.startVoiceDictation(
          currentConversation: () => true,
          capture: () => capture.stream,
        );
        await expectLater(
          session.events,
          emitsInOrder([
            emitsError(
              isA<RaftApiException>()
                  .having((error) => error.code, 'code', reason)
                  .having(
                    (error) => error.details['details'],
                    'details',
                    details,
                  ),
            ),
            emitsDone,
          ]),
        );
        expect(await session.completionConfirmed, isFalse);
        expect(capture.hasListener, isFalse);
        await capture.close();
        expect(wire.controls.map((frame) => frame['deck']), ['start']);
        expect(wire.pcm, isEmpty);
      }),
    );
  }

  test(
    'a scoped permit drives typed snapshots and a single drained stop',
    () => run((wire, client) async {
      final allowReady = Completer<void>();
      wire.holdReady = allowReady.future;
      final pcm = StreamController<Uint8List>();
      final heard = Completer<void>();
      var captures = 0;
      final session = client.startVoiceDictation(
        currentConversation: () => true,
        capture: () {
          captures++;
          return pcm.stream;
        },
        mode: RaftDictationMode.hold,
        channelId: _scope,
        language: 'JA-jp',
        contactHints: [
          '  山田\n太郎  ',
          'ALICE\u200b',
          'alice',
          '🙂' * 65,
          '🙂' * 64,
          for (var index = 0; index < 20; index++) 'contact $index',
        ],
      );
      final history = <RaftDictationEvent>[];
      final complete = session.events.forEach((event) {
        history.add(event);
        if (event is RaftDictationSnapshot && !heard.isCompleted)
          heard.complete();
      });
      await wire.beforeReady.future;
      expect(captures, 1);
      expect(wire.pcm, isEmpty);
      expect(wire.permitRequests.single, {
        'v': 2,
        'channelId': _scope,
        'language': 'ja',
        'contactHints': [
          '山田 太郎',
          'ALICE',
          '🙂' * 64,
          for (var index = 0; index < 17; index++) 'contact $index',
        ],
      });
      allowReady.complete();
      pcm.add(Uint8List.fromList([1, 0, 255, 255]));
      await heard.future;
      final ready = history.first as RaftDictationReady;
      expect(ready.sessionId, 'issued-session');
      expect(ready.quota.remainingSeconds, 59);
      final draft = history[1] as RaftDictationSnapshot;
      expect(
        (draft.text, draft.stableLength, draft.refined),
        ('字🙂', 3, false),
      );
      await Future.wait([session.finish(), session.finish(), complete]);
      expect(await session.completionConfirmed, isTrue);
      await wire.closedByClient.future;
      await pcm.close();
      expect(captures, 1);
      expect(wire.pcm, [
        [1, 0, 255, 255],
      ]);
      expect(wire.controls, [
        {'deck': 'start', 'v': 2, 'sample_rate': 16000, 'mode': 'hold'},
        {'deck': 'stop'},
      ]);
      final finalSnapshot = history.last as RaftDictationSnapshot;
      expect(
        (finalSnapshot.text, finalSnapshot.stableLength, finalSnapshot.refined),
        ('字🙂尾', 3, true),
      );
    }),
  );

  test(
    'capture before ready drains on release before stopping',
    () => run((wire, client) async {
      final allowReady = Completer<void>();
      wire.holdReady = allowReady.future;
      final pcm = StreamController<Uint8List>.broadcast();
      final capture = RaftBufferedCapture(_CaptureBackend(pcm));
      final session = client.startVoiceDictation(
        currentConversation: () => true,
        capture: capture.capture,
        flushCapture: capture.flush,
        mode: RaftDictationMode.hold,
      );
      final events = session.events.toList();
      await wire.beforeReady.future;
      final capturedBeforeReady = pcm.hasListener;
      pcm
        ..add(Uint8List.fromList([1, 0]))
        ..add(Uint8List.fromList([2, 0]));
      await Future<void>.delayed(Duration.zero);
      expect(wire.pcm, isEmpty);

      final finished = session.finish();
      allowReady.complete();
      final history = await events;
      await finished;
      await wire.closedByClient.future;
      await capture.dispose();

      expect(wire.controls.map((frame) => frame['deck']), ['start', 'stop']);
      expect(capturedBeforeReady, isTrue);
      expect(wire.pcm.expand((chunk) => chunk), [1, 0, 2, 0, 3, 0]);
      expect((history.last as RaftDictationSnapshot).text, '字🙂尾');
    }),
  );

  test(
    'a deferred gesture starts capture before the permit and settles once',
    () => run((wire, client) async {
      final allowReady = Completer<void>();
      wire.holdReady = allowReady.future;
      final captureReleased = Completer<void>();
      final pcm = StreamController<Uint8List>(
        onCancel: captureReleased.complete,
      );
      final session = client.startVoiceDictation(
        currentConversation: () => true,
        mode: null,
        capture: () {
          expect(wire.permitRequests, isEmpty);
          return Future.value(pcm.stream);
        },
        flushCapture: () async => pcm.add(Uint8List.fromList([3, 0])),
      );
      final events = session.events.toList();
      await wire.opened.future;
      expect(pcm.hasListener, isTrue);
      pcm.add(Uint8List.fromList([1, 0, 2, 0]));
      await Future<void>.delayed(Duration.zero);
      expect(wire.controls, isEmpty);
      expect(wire.pcm, isEmpty);
      session.settleMode(RaftDictationMode.hold);
      session.settleMode(RaftDictationMode.tap);
      await wire.beforeReady.future;
      final finished = session.finish();
      await captureReleased.future;
      expect(wire.pcm, isEmpty);
      allowReady.complete();
      final history = await events;
      await finished;
      await wire.closedByClient.future;
      await pcm.close();
      expect(wire.controls, [
        {'deck': 'start', 'v': 2, 'sample_rate': 16000, 'mode': 'hold'},
        {'deck': 'stop'},
      ]);
      expect(wire.pcm.expand((chunk) => chunk), [1, 0, 2, 0, 3, 0]);
      expect((history.last as RaftDictationSnapshot).text, '字🙂尾');
    }),
  );

  test(
    'release before the deferred mode resolves uses tap',
    () => run((wire, client) async {
      final pcm = StreamController<Uint8List>();
      final session = client.startVoiceDictation(
        currentConversation: () => true,
        mode: null,
        capture: () => pcm.stream,
      );
      final events = session.events.drain<void>();
      pcm.add(Uint8List.fromList([1, 0]));
      await wire.opened.future;
      expect(wire.controls, isEmpty);
      await Future.wait([session.finish(), events]);
      await wire.closedByClient.future;
      await pcm.close();
      expect(wire.controls.first['mode'], 'tap');
      expect(wire.controls.map((frame) => frame['deck']), ['start', 'stop']);
      expect(wire.pcm.expand((chunk) => chunk), [1, 0]);
    }),
  );

  for (final cancel in [false, true]) {
    test(
      'late capture is released after ${cancel ? 'cancel' : 'release'}',
      () => run((wire, client) async {
        final capture = Completer<Stream<Uint8List>>();
        final stopped = Completer<void>();
        final pcm = StreamController<Uint8List>(onCancel: stopped.complete);
        final session = client.startVoiceDictation(
          currentConversation: () => true,
          capture: () => capture.future,
        );
        final output = session.events.toList();
        await (cancel ? session.cancel() : session.finish());
        capture.complete(pcm.stream);
        await stopped.future;
        await pcm.close();
        expect(await output, isEmpty);
        expect(wire.permitRequests, isEmpty);
        expect(wire.sockets, isEmpty);
      }),
    );
  }

  test(
    'cancelling while capture attaches releases its subscription',
    () => run((wire, client) async {
      final capture = Completer<Stream<Uint8List>>();
      late RaftDictationSession session;
      final pcm = StreamController<Uint8List>(
        onListen: () => unawaited(session.cancel()),
      );
      session = client.startVoiceDictation(
        currentConversation: () => true,
        capture: () => capture.future,
      );
      final output = session.events.toList();
      capture.complete(pcm.stream);
      await session.closed;
      expect(await output, isEmpty);
      expect(pcm.hasListener, isFalse);
      await pcm.close();
      expect(wire.permitRequests, isEmpty);
    }),
  );

  test(
    'early PCM exceeding ten seconds fails closed without a partial send',
    () => run((wire, client) async {
      final allowReady = Completer<void>();
      wire.holdReady = allowReady.future;
      final captureReleased = Completer<void>();
      final pcm = StreamController<Uint8List>(
        onCancel: captureReleased.complete,
      );
      final session = client.startVoiceDictation(
        currentConversation: () => true,
        capture: () => pcm.stream,
      );
      final output = expectLater(
        session.events,
        emitsInOrder([emitsError(isA<RaftApiException>()), emitsDone]),
      );
      await wire.beforeReady.future;
      pcm
        ..add(Uint8List(320000))
        ..add(Uint8List(2));
      await captureReleased.future;
      allowReady.complete();
      await Future.wait([output, session.closed, wire.closedByClient.future]);
      await pcm.close();
      expect(wire.controls.map((frame) => frame['deck']), ['start']);
      expect(wire.pcm, isEmpty);
    }),
  );

  for (final cancel in [false, true]) {
    test(
      'pre-ready PCM is discarded on ${cancel ? 'cancel' : 'scope loss'}',
      () => run((wire, client) async {
        final allowReady = Completer<void>();
        wire.holdReady = allowReady.future;
        final pcm = StreamController<Uint8List>();
        var current = true;
        final session = client.startVoiceDictation(
          currentConversation: () => current,
          capture: () => pcm.stream,
        );
        final events = session.events.toList();
        await wire.beforeReady.future;
        pcm.add(Uint8List.fromList([1, 0]));
        await Future<void>.delayed(Duration.zero);
        if (cancel) {
          unawaited(session.cancel());
        } else {
          current = false;
        }
        allowReady.complete();
        expect(await events, isEmpty);
        await Future.wait([session.closed, wire.closedByClient.future]);
        await pcm.close();
        expect(wire.controls.map((frame) => frame['deck']), ['start']);
        expect(wire.pcm, isEmpty);
      }),
    );
  }

  for (final (status, plain, code) in [
    (429, false, 'dictation_rate_limited'),
    (429, true, 'dictation_rate_limited'),
    (404, true, 'voice_dictation_disabled'),
  ]) {
    test(
      'permit refusal $status (plain=$plain) releases capture without WSS',
      () => run((wire, client) async {
        wire.response = status;
        wire.plainPermitError = plain;
        final pcm = StreamController<Uint8List>();
        final session = client.startVoiceDictation(
          currentConversation: () => true,
          capture: () => pcm.stream,
        );
        await expectLater(
          session.events,
          emitsInOrder([
            emitsError(
              isA<RaftApiException>()
                  .having((e) => e.code, 'code', code)
                  .having((e) => e.status, 'status', status)
                  .having((e) => e.structured, 'structured', !plain),
            ),
            emitsDone,
          ]),
        );
        await session.closed;
        expect(pcm.hasListener, isFalse);
        await pcm.close();
        expect(wire.permitRequests, hasLength(1));
        expect(wire.sockets, isEmpty);
      }),
    );
  }

  test(
    'permit connection drops before response use the connection reason',
    () => run((wire, client) async {
      wire.dropPermitConnection = true;
      final pcm = StreamController<Uint8List>();
      final session = client.startVoiceDictation(
        currentConversation: () => true,
        capture: () => pcm.stream,
      );
      await expectLater(
        session.events,
        emitsInOrder([
          emitsError(
            isA<RaftApiException>()
                .having((e) => e.code, 'code', 'connection_lost')
                .having((e) => e.status, 'status', isNull),
          ),
          emitsDone,
        ]),
      );
      await session.closed;
      expect(pcm.hasListener, isFalse);
      await pcm.close();
      expect(wire.permitRequests, hasLength(1));
      expect(wire.sockets, isEmpty);
    }),
  );

  test(
    'a stale workspace permit releases capture without dialing',
    () => run((wire, client) async {
      final reply = Completer<void>();
      wire.holdPermit = reply.future;
      final pcm = StreamController<Uint8List>();
      final session = client.startVoiceDictation(
        currentConversation: () => true,
        capture: () => pcm.stream,
      );
      final output = session.events.toList();
      await wire.requested.future;
      client.selectServer('another');
      reply.complete();
      expect(await output, isEmpty);
      await session.closed;
      expect(pcm.hasListener, isFalse);
      await pcm.close();
      expect(wire.sockets, isEmpty);
    }),
  );

  test(
    'after losing the composer, no further PCM or snapshots cross the scope',
    () => run((wire, client) async {
      var active = true;
      final pcm = StreamController<Uint8List>();
      final ready = Completer<void>();
      final session = client.startVoiceDictation(
        currentConversation: () => active,
        capture: () => pcm.stream,
      );
      final complete = session.events.forEach((event) {
        if (event is RaftDictationReady) {
          ready.complete();
        } else {
          fail('the inactive composer received a snapshot');
        }
      });
      await ready.future;
      active = false;
      pcm.add(Uint8List.fromList([1, 2]));
      wire.sendText('late', 4);
      await Future.wait([complete, session.closed, wire.closedByClient.future]);
      await pcm.close();
      expect(wire.pcm, isEmpty);
      expect(wire.controls.map((frame) => frame['deck']), ['start']);
    }),
  );

  for (final (reason, invalidate)
      in <(String, FutureOr<void> Function(RaftClient))>[
        ('server change', (client) => client.selectServer('s2')),
        ('logout', (client) => client.logout()),
        ('client disposal', (client) => client.dispose()),
      ]) {
    test(
      'idle dictation releases capture and its socket after $reason',
      () => run((wire, client) async {
        final captureReleased = Completer<void>();
        final pcm = StreamController<Uint8List>(
          onCancel: captureReleased.complete,
        );
        final ready = Completer<void>();
        final session = client.startVoiceDictation(
          currentConversation: () => true,
          capture: () => pcm.stream,
        );
        addTearDown(() async {
          await session.cancel();
          await pcm.close();
        });
        final events = session.events.forEach((event) {
          expect(event, isA<RaftDictationReady>());
          ready.complete();
        });
        await ready.future;
        expect(pcm.hasListener, isTrue);

        await invalidate(client);
        await Future.wait([
          captureReleased.future,
          session.closed,
          events,
          wire.closedByClient.future,
        ]).timeout(const Duration(seconds: 2));
        expect(await session.completionConfirmed, isFalse);
        expect(wire.controls.map((frame) => frame['deck']), ['start']);
      }),
    );
  }

  test(
    'permit URLs without TLS fail closed and release capture',
    () => run((wire, client) async {
      wire.allowInsecurePermit = true;
      final pcm = StreamController<Uint8List>();
      final session = client.startVoiceDictation(
        currentConversation: () => true,
        capture: () => pcm.stream,
      );
      await expectLater(
        session.events,
        emitsInOrder([emitsError(isA<RaftApiException>()), emitsDone]),
      );
      await session.closed;
      expect(pcm.hasListener, isFalse);
      await pcm.close();
      expect(wire.sockets, isEmpty);
    }),
  );

  test(
    'the issued session accepts transcripts only with explicit sample consent',
    () => run((wire, client) async {
      var editing = true;
      final session = client.startVoiceDictation(
        currentConversation: () => editing,
        capture: () => const Stream<Uint8List>.empty(),
      );
      await session.events.drain<void>();
      expect(await session.completionConfirmed, isTrue);
      // The composer releases the edit when it applies the final transcript.
      editing = false;
      await session.cancel();
      const sample = (raw: 'raw', refined: 'refined', sent: 'sent');
      var targetCurrent = true;
      Future<bool> submit({
        bool feedbackEnabled = true,
        RaftClientConfig? deploymentConfig = const RaftClientConfig(),
        bool consent = false,
        String? note,
        List<RaftDictationFeedbackTag> tags = const [],
      }) => session.submitBadCaseFeedback(
        feedbackEnabled: feedbackEnabled,
        deploymentConfig: deploymentConfig,
        feedbackTargetIsCurrent: () => targetCurrent,
        consent: consent,
        sample: sample,
        note: note,
        tags: tags,
      );
      expect(await submit(feedbackEnabled: false, consent: true), isFalse);
      expect(await submit(deploymentConfig: null, consent: true), isFalse);
      expect(
        await submit(
          deploymentConfig: RaftClientConfig.fallback,
          consent: true,
        ),
        isFalse,
      );
      expect(
        await submit(
          deploymentConfig: RaftClientConfig.fromJson({'privacyMode': 'true'}),
          consent: true,
        ),
        isFalse,
      );
      expect(
        await submit(
          deploymentConfig: const RaftClientConfig(privacyMode: true),
          consent: true,
        ),
        isFalse,
      );
      expect(wire.reports, isEmpty);

      expect(
        await submit(
          note: '  user-entered note  ',
          tags: [RaftDictationFeedbackTag.badRefine],
        ),
        isTrue,
      );
      expect(await submit(consent: true), isTrue);
      expect(wire.reports, [
        {
          'sessionId': 'issued-session',
          'rating': 'bad',
          'note': 'user-entered note',
          'tags': ['bad_refine'],
        },
        {
          'sessionId': 'issued-session',
          'rating': 'bad',
          'sample': {
            'consent': true,
            'raw': 'raw',
            'refined': 'refined',
            'sent': 'sent',
          },
        },
      ]);
      final stale = throwsA(
        isA<RaftApiException>().having((e) => e.staleScope, 'stale', true),
      );
      targetCurrent = false;
      await expectLater(submit(consent: true), stale);
      targetCurrent = true;
      client.selectServer('another');
      await expectLater(submit(consent: true), stale);
      expect(wire.reports, hasLength(2));
    }),
  );

  test(
    'an active or cancelled dictation cannot submit feedback',
    () => run((wire, client) async {
      wire.completeAfterStop = false;
      final session = client.startVoiceDictation(
        currentConversation: () => true,
        capture: () => const Stream<Uint8List>.empty(),
      );
      final events = session.events.drain<void>();
      await wire.stopArrived.future;
      Future<bool> submit() => session.submitBadCaseFeedback(
        feedbackEnabled: true,
        deploymentConfig: const RaftClientConfig(),
        feedbackTargetIsCurrent: () => true,
        note: 'disposable fixture note',
      );
      await expectLater(
        submit().timeout(const Duration(seconds: 1)),
        completion(isFalse),
      );
      await session.cancel();
      await events;
      expect(await submit(), isFalse);
      expect(wire.reports, isEmpty);
    }),
  );

  test(
    'a cancel closes the peer connection during an unfinished upgrade',
    () => run((wire, client) async {
      wire.parkHandshake = true;
      final pcm = StreamController<Uint8List>();
      final session = client.startVoiceDictation(
        currentConversation: () => true,
        capture: () => pcm.stream,
      );
      final eventsClosed = session.events.drain<void>();
      await wire.pendingUpgrade.future.timeout(const Duration(seconds: 3));
      await session.cancel();
      await eventsClosed;
      await pcm.close();
      await wire.closedByClient.future.timeout(const Duration(seconds: 2));
      expect(await session.completionConfirmed, isFalse);
      expect(wire.controls, isEmpty);
    }),
  );

  test(
    'an upgrade refusal reports a safe connector error',
    () => run((wire, _) async {
      wire.refuseHandshake = true;
      await expectLater(
        proxiedWebSocketConnector(wire.peerUri),
        throwsA(
          isA<ws.WebSocketException>().having(
            (error) => error.message,
            'message',
            'WebSocket handshake failed.',
          ),
        ),
      );
    }),
  );

  test(
    'a disconnect before upgrade headers reports a safe connector error',
    () => run((wire, _) async {
      wire.parkHandshake = true;
      final outcome = expectLater(
        proxiedWebSocketConnector(wire.peerUri),
        throwsA(
          isA<ws.WebSocketException>().having(
            (error) => error.message,
            'message',
            'WebSocket handshake failed.',
          ),
        ),
      );
      await wire.pendingUpgrade.future.timeout(const Duration(seconds: 3));
      wire.closePendingUpgrade();
      await outcome;
    }),
  );

  test(
    'cancellation during upgrade reports a safe connector error',
    () => run((wire, _) async {
      wire.parkHandshake = true;
      final cancellation = CancelToken();
      final outcome = expectLater(
        proxiedWebSocketConnector(wire.peerUri, cancellation: cancellation),
        throwsA(
          isA<ws.WebSocketException>().having(
            (error) => error.message,
            'message',
            'WebSocket handshake cancelled.',
          ),
        ),
      );
      await wire.pendingUpgrade.future.timeout(const Duration(seconds: 3));
      cancellation.cancel();
      await outcome;
      await wire.closedByClient.future.timeout(const Duration(seconds: 2));
    }),
  );

  test(
    'the service can accept a permit despite a faster device clock',
    () => run((wire, client) async {
      wire.permitExpiry = DateTime.now().subtract(const Duration(seconds: 2));
      final session = client.startVoiceDictation(
        currentConversation: () => true,
        capture: () => const Stream<Uint8List>.empty(),
      );
      await session.events.drain<void>();
      expect(await session.completionConfirmed, isTrue);
      expect(wire.controls.map((frame) => frame['deck']), ['start', 'stop']);
    }),
  );

  test(
    'a peer that never acknowledges stop cannot retain the session',
    () => run((wire, client) async {
      wire.completeAfterStop = false;
      final session = client.startVoiceDictation(
        currentConversation: () => true,
        capture: () => const Stream<Uint8List>.empty(),
      );
      final complete = session.events.drain<void>();
      await wire.stopArrived.future;
      await Future.wait([complete, session.closed, wire.closedByClient.future])
          .timeout(const Duration(seconds: 17));
      expect(await session.completionConfirmed, isFalse);
      expect(wire.controls.map((frame) => frame['deck']), ['start', 'stop']);
    }),
  );
}
