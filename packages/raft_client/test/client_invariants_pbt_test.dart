import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:raft_client/raft_client.dart';
import 'package:test/test.dart';

class _ThrowOnceStore extends MemorySessionStore {
  bool failNextRead = false;
  @override
  Future<Session?> read(String origin) async {
    if (failNextRead) {
      failNextRead = false;
      throw StateError('transient keychain error');
    }
    return super.read(origin);
  }
}

class _RotateRaceAdapter implements HttpClientAdapter {
  final refreshStarted = Completer<void>();
  final releaseRefresh = Completer<void>();
  int meCalls = 0;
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
      meCalls++;
      if (o.headers['Authorization'] == 'Bearer A2_fresh') {
        return _json(200, {'id': 'alice', 'name': 'alice'});
      }
      return _json(401, {
        'error': 'Invalid or expired token',
        'code': 'auth_required',
      });
    }
    if (o.path == '/auth/refresh') {
      refreshCalls++;
      if (!refreshStarted.isCompleted) refreshStarted.complete();
      await releaseRefresh.future;
      return _json(200, {
        'accessToken': 'A2_fresh',
        'refreshToken': 'R2_fresh',
      });
    }
    return _json(200, {});
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('P3 Property-Based Tests (raft_client)', () {
    test('credentialVerdict ends session ONLY for structured 401 across exhaustive HTTP 100..599 matrix and arbitrary errors', () {
      for (var status = 100; status <= 599; status++) {
        for (final structured in [true, false]) {
          final err = RaftApiException.response(
            'msg',
            status: status,
            body: structured ? {'error': 'err'} : null,
          );
          final expected = status == 401 && structured
              ? SessionVerdict.endSession
              : SessionVerdict.keepSession;
          expect(
            credentialVerdict(err),
            expected,
            reason: 'status=$status structured=$structured',
          );
        }
      }
      for (final other in [
        StateError('boom'),
        FormatException('bad json'),
        TimeoutException('timeout'),
        RaftApiException.response('no status', body: {'error': 'err'}),
        const RaftApiException.staleScope(),
      ]) {
        expect(credentialVerdict(other), SessionVerdict.keepSession);
      }
    });

    test('sanitizeAuditDetail redacts arbitrary 24+ char tokens and emails, removes control whitespace, and caps <= 120 chars across 500 seeds', () {
      const alphabet =
          'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-=.+/';
      final tokenRe = RegExp(r'[A-Za-z0-9_\-\.=+/]{24,}');
      final emailRe = RegExp(r'[\w.+-]+@[\w-]+\.[\w.-]+');

      for (var seed = 1; seed <= 500; seed++) {
        final rng = math.Random(seed);
        final tokLen = 24 + rng.nextInt(48);
        final token = List.generate(
          tokLen,
          (_) => alphabet[rng.nextInt(alphabet.length)],
        ).join();
        final email = 'user$seed@sub$seed.example.com';
        final raw =
            'prefix\n\tBearer $token\r\nfor $email   ${'x' * rng.nextInt(150)}';
        final out = sanitizeAuditDetail(raw);
        expect(
          out.length <= 120,
          isTrue,
          reason: 'seed=$seed len=${out.length}',
        );
        expect(
          tokenRe.hasMatch(out),
          isFalse,
          reason: 'seed=$seed leaked token: $out',
        );
        expect(
          emailRe.hasMatch(out),
          isFalse,
          reason: 'seed=$seed leaked email: $out',
        );
        expect(
          out.contains('\n') || out.contains('\r') || out.contains('\t'),
          isFalse,
        );
      }
      expect(sanitizeAuditDetail(null), '');
    });

    test('SessionAuditEvent JSON serialization round-trips across 200 randomized events', () {
      const kinds = [
        'session_end',
        'session_kept',
        'restore_failed',
        'socket_auth',
        'recovered',
        'store_error',
      ];
      for (var seed = 1; seed <= 200; seed++) {
        final rng = math.Random(seed);
        final at = DateTime.utc(
          2026,
          1 + rng.nextInt(12),
          1 + rng.nextInt(28),
          rng.nextInt(24),
          rng.nextInt(60),
        );
        final ev = SessionAuditEvent(
          kinds[rng.nextInt(kinds.length)],
          'reason_$seed',
          status: rng.nextBool() ? 200 + rng.nextInt(399) : null,
          endpoint: rng.nextBool() ? '/api/ep/$seed' : null,
          detail: rng.nextBool() ? 'detail $seed' : null,
          at: at,
        );
        final decoded = SessionAuditEvent.fromJson(ev.toJson());
        expect(decoded.kind, ev.kind);
        expect(decoded.reason, ev.reason);
        expect(decoded.status, ev.status);
        expect(decoded.endpoint, ev.endpoint);
        expect(decoded.detail, ev.detail);
        expect(decoded.at, ev.at);
      }
    });

    test('retryAfterOf is never negative and backoffDelay always honors hint floor and stays bounded across 500 seeds', () {
      final now = DateTime.utc(2026, 11, 29, 12, 0, 0);
      for (var seed = 1; seed <= 500; seed++) {
        final rng = math.Random(seed);
        final delta = rng.nextInt(400) - 100; // -100..299
        final headers = Headers.fromMap({
          'retry-after': ['$delta'],
        });
        final parsed = retryAfterOf(headers, now);
        expect(parsed, isNotNull);
        expect(parsed!.isNegative, isFalse, reason: 'seed=$seed delta=$delta');
        expect(parsed.inSeconds, delta < 0 ? 0 : delta);

        final attempt = rng.nextInt(15);
        final hint = rng.nextBool() ? Duration(seconds: rng.nextInt(30)) : null;
        final delay = backoffDelay(
          attempt,
          hint: hint,
          random: math.Random(seed),
        );
        expect(delay.isNegative, isFalse);
        if (hint != null) {
          expect(
            delay >= hint,
            isTrue,
            reason: 'seed=$seed attempt=$attempt hint=$hint delay=$delay',
          );
        }
      }
      expect(
        retryAfterOf(
          Headers.fromMap({
            'retry-after': ['not-a-date'],
          }),
          now,
        ),
        isNull,
      );
    });
  });

  group(
    'Verified raft_client counterexamples (documented current bugs before fix)',
    () {
      test('CE-6: RaftClient._rotate discards rotated tokens on concurrent replaceUser and signs out valid session', () async {
        final adapter = _RotateRaceAdapter();
        final store = MemorySessionStore();
        await store.write(
          'https://race.invalid',
          Session(
            accessToken: 'A1_expired',
            refreshToken: 'R1_valid',
            cachedUser: {'id': 'alice', 'name': 'alice', 'avatarUrl': 'v1'},
          ),
        );
        final client = RaftClient(
          origin: 'https://race.invalid',
          sessionStore: store,
          transport: Dio()..httpClientAdapter = adapter,
        );
        addTearDown(client.dispose);

        final restoreFuture = client.restore();
        await adapter.refreshStarted.future;
        await client.replaceUser({
          'id': 'alice',
          'name': 'alice',
          'avatarUrl': 'v2',
        });
        adapter.releaseRefresh.complete();
        final signedIn = await restoreFuture;

        expect(adapter.refreshCalls, 1);
        expect(adapter.meCalls, 2);
        expect(signedIn, isFalse);
        expect(client.lastEndReason, SessionEndReason.accountRejected);
        expect(await store.read('https://race.invalid'), isNull);
      });

      test('CE-7: RaftClient._reloadOwnedCredentials transient storage error throws uncaught AND permanently poisons _credentialsReady', () async {
        final uncaught = <Object>[];
        await runZonedGuarded(() async {
          final store = _ThrowOnceStore();
          const origin = 'https://poison.invalid';
          await store.write(
            origin,
            Session(
              accessToken: 'A1',
              refreshToken: 'R1',
              cachedUser: {'id': 'alice'},
            ),
          );
          final gate = Completer<void>();
          final client = RaftClient(
            origin: origin,
            sessionStore: store,
            transport: Dio()..httpClientAdapter = _RotateRaceAdapter(),
          );
          addTearDown(client.dispose);

          expect(
            await client.restore(
              cachedFirst: true,
              credentialsReady: gate.future,
            ),
            isTrue,
          );
          store.failNextRead = true;
          gate.complete();
          await Future<void>.delayed(const Duration(milliseconds: 20));

          expect(await store.read(origin), isNotNull);
          expect(uncaught, hasLength(1));
          await expectLater(client.logout(), throwsA(isA<StateError>()));
        }, (e, _) => uncaught.add(e));
      });

      test('CE-8: RateLimitGovernor already-cancelled future succeeds on open bucket and spends budget', () async {
        final t0 = DateTime.utc(2026, 11, 29, 12);
        final limit = const ServerRateLimit(
          'attachments',
          max: 1,
          window: Duration(seconds: 60),
          key: 'user',
          note: 'test',
        );
        final gov = RateLimitGovernor(
          now: () => t0,
          sleep: (_) async {},
          maxWait: const Duration(milliseconds: 1),
        );
        await gov.acquire(
          [limit],
          RequestPriority.foreground,
          cancelled: Future<void>.value(),
        );
        await expectLater(
          gov.acquire([limit], RequestPriority.foreground),
          throwsA(isA<RateLimitedException>()),
        );
      });
    },
  );
}
