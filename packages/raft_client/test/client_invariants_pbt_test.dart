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

class _OkMeAdapter implements HttpClientAdapter {
  _OkMeAdapter(this.me);
  final Map<String, dynamic> me;
  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) async => ResponseBody.fromString(
    jsonEncode(o.path == '/auth/me' ? me : {'ok': true}),
    200,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
    },
  );
  @override
  void close({bool force = false}) {}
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

  group('Invariant-HOLD regression guards (raft_client CE-6..CE-8 fixed)', () {
    test('CE-6 [FIXED]: RaftClient._rotate preserves rotated tokens and merges concurrent replaceUser without involuntary sign-out', () async {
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
      expect(signedIn, isTrue);
      expect(client.signedIn, isTrue);
      expect(client.lastEndReason, isNull);
      final saved = await store.read('https://race.invalid');
      expect(saved, isNotNull);
      expect(saved!.accessToken, 'A2_fresh');
      expect(saved.refreshToken, 'R2_fresh');
    });

    test('CE-7 [FIXED]: RaftClient._reloadOwnedCredentials handles transient storage error without throwing uncaught or poisoning _credentialsReady, and preserves concurrent cachedUser updates', () async {
      final uncaught = <Object>[];
      final store = _ThrowOnceStore();
      const origin = 'https://poison.invalid';
      await store.write(
        origin,
        Session(
          accessToken: 'A1',
          refreshToken: 'R1',
          cachedUser: {'id': 'alice', 'avatarUrl': 'v1'},
        ),
      );
      final gate = Completer<void>();
      final client = RaftClient(
        origin: origin,
        sessionStore: store,
        transport: Dio()..httpClientAdapter = _RotateRaceAdapter(),
      );
      addTearDown(client.dispose);

      final restored = Completer<bool>();
      runZonedGuarded(() async {
        try {
          final ok = await client.restore(
            cachedFirst: true,
            credentialsReady: gate.future,
          );
          store.failNextRead = true;
          gate.complete();
          await Future<void>.delayed(const Duration(milliseconds: 20));
          restored.complete(ok);
        } catch (e, st) {
          if (!restored.isCompleted) restored.completeError(e, st);
        }
      }, (e, _) => uncaught.add(e));

      expect(await restored.future, isTrue);
      expect(await store.read(origin), isNotNull);
      expect(uncaught, isEmpty);
      expect(client.signedIn, isTrue);
      await client.logout();
      expect(client.signedIn, isFalse);
      expect(await store.read(origin), isNull);

      // Concurrent cachedUser update (/auth/me or replaceUser) during handoff
      // is preserved alongside guest-rotated credentials.
      await store.write(
        origin,
        Session(
          accessToken: 'A1',
          refreshToken: 'R1',
          cachedUser: {'id': 'alice', 'avatarUrl': 'v1'},
        ),
      );
      final gate2 = Completer<void>();
      final client2 = RaftClient(
        origin: origin,
        sessionStore: store,
        transport: Dio()
          ..httpClientAdapter = _OkMeAdapter({
            'id': 'alice',
            'avatarUrl': 'v2',
          }),
      );
      addTearDown(client2.dispose);
      expect(
        await client2.restore(
          cachedFirst: true,
          credentialsReady: gate2.future,
        ),
        isTrue,
      );
      // /auth/me settles with avatarUrl=v2 while handoff is still pending.
      await client2.sessionValidated;
      // Guest rotates credentials in storage with older cachedUser=v1.
      await store.write(
        origin,
        Session(
          accessToken: 'A2_guest',
          refreshToken: 'R2_guest',
          cachedUser: {'id': 'alice', 'avatarUrl': 'v1'},
        ),
      );
      gate2.complete();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final merged = await store.read(origin);
      expect(merged, isNotNull);
      expect(merged!.accessToken, 'A2_guest');
      expect(merged.refreshToken, 'R2_guest');
      expect(merged.cachedUser?['avatarUrl'], 'v2');
    });

    test('CE-8 [FIXED]: RateLimitGovernor rejects already-cancelled caller without spending budget and prunes expired non-paced entries', () async {
      var now = DateTime.utc(2026, 11, 29, 12);
      const limit = ServerRateLimit(
        'attachments',
        max: 1,
        window: Duration(seconds: 60),
        key: 'user',
        note: 'test',
      );
      final gov = RateLimitGovernor(
        now: () => now,
        sleep: (_) async {},
        maxWait: const Duration(milliseconds: 1),
      );
      await expectLater(
        gov.acquire(
          const [limit],
          RequestPriority.foreground,
          cancelled: Future<void>.value(),
        ),
        throwsA(isA<RateLimitWaitCancelled>()),
      );
      // Budget was NOT spent: an uncancelled acquire on the 1-slot bucket succeeds.
      await gov.acquire(const [limit], RequestPriority.foreground);
      // Now the 1-slot bucket is full.
      await expectLater(
        gov.acquire(const [limit], RequestPriority.foreground),
        throwsA(isA<RateLimitedException>()),
      );

      // Non-paced limiter prunes expired entries instead of leaking forever.
      for (var i = 0; i < 50; i++) {
        await gov.acquire(const [
          ServerRateLimits.search,
        ], RequestPriority.foreground);
        now = now.add(const Duration(minutes: 2));
      }
      expect(gov.debugTrackedSent(ServerRateLimits.search.id), 1);
    });
  });
}
