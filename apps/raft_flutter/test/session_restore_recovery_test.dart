// Startup restore: only "no stored credentials" and a definitive rejection show
// the login form. Everything else keeps the stored credentials and shows a
// recovery state with retry (docs/architecture.md, "登出策略").
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/auth_view.dart';
import 'package:raft_flutter/features/global_server_selector.dart';
import 'package:raft_flutter/features/session_recovery_view.dart';
import 'package:raft_flutter/features/workspace_view.dart';

import 'app_global_server_selector_test.dart' show RootFixture;

const _origin = 'https://fixture.invalid';

class _FlakyStore extends MemorySessionStore {
  Object? readError;
  int clears = 0;
  @override
  Future<Session?> read(String origin) async {
    final error = readError;
    if (error != null) throw error;
    return super.read(origin);
  }

  @override
  Future<void> write(String origin, Session? session) {
    if (session == null) clears++;
    return super.write(origin, session);
  }
}

Finder get _recovery => find.byType(SessionRecoveryView);

void main() {
  // /auth/me answer for a stored session that has no cached account record.
  final noCache = <(String, int)>[
    ('503 outage', 503),
    ('500', 500),
    ('429 rate limited', 429),
    ('403 from a proxy', 403),
    ('404', 404),
    ('408', 408),
  ];
  for (final (name, status) in noCache) {
    testWidgets(
      'stored session and /auth/me $name: recovery state, never the login form',
      (t) async {
        final f = RootFixture();
        f.overrides['GET /auth/me'] = (_) => {'error': 'x'};
        f.adapter.statuses['GET /auth/me'] = status;
        await f.mount(t, 'light', 390);
        expect(_recovery, findsOneWidget);
        expect(find.byType(AuthView), findsNothing);
        final stored = await f.sessions.read(_origin);
        expect(
          stored?.refreshToken,
          'fixture-only',
          reason: 'credentials kept',
        );
        await f.close(t);
      },
    );
  }

  testWidgets('a startup 403 explains the refusal and waits for Try again', (
    t,
  ) async {
    const reason =
        'Your organization requires you to sign in with its single sign-on.';
    final f = RootFixture();
    f.adapter.statuses['GET /auth/me'] = 403;
    f.overrides['GET /auth/me'] = (_) =>
        f.adapter.statuses['GET /auth/me'] == 403
        ? {
            'code': 'SSO_REQUIRED',
            'error': reason,
            'signInUrl': 'https://fixture.invalid/api/auth/sso/servers/00000000-0000-4000-8000-000000000000/start',
          }
        : {
            'id': 'alice',
            'name': 'alice',
            'email': 'alice@example.invalid',
            'emailVerified': true,
          };
    List<String> authRequests() => [
      for (final call in f.adapter.calls)
        if (call.path.startsWith('/auth/')) call.path,
    ];

    await f.mount(t, 'light', 390);
    try {
      expect(_recovery, findsOneWidget);
      expect(find.byType(AuthView), findsNothing);
      expect(find.text(reason), findsOneWidget);
      expect((await f.sessions.read(_origin))?.refreshToken, 'fixture-only');

      // Neither the first backoff nor foregrounding should retry a refusal.
      await t.pump(const Duration(seconds: 7));
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await f.flush(t);
      expect(authRequests(), ['/auth/me']);
      expect(find.text(reason), findsOneWidget);

      f.adapter.statuses.remove('GET /auth/me');
      await t.tap(find.byKey(const Key('session-recovery-retry')));
      await f.flush(t);
      expect(find.byType(GlobalServerSelector), findsOneWidget);
      expect(find.text(reason), findsNothing);
      expect(authRequests(), ['/auth/me', '/auth/me']);
      expect((await f.sessions.read(_origin))?.refreshToken, 'fixture-only');
    } finally {
      await f.close(t);
    }
  });

  testWidgets(
    'a definitive rejection (/auth/me 401 then refresh 401) shows the login form with the reason and clears credentials',
    (t) async {
      final f = RootFixture();
      f.adapter.statuses['GET /auth/me'] = 401;
      await f.mount(t, 'light', 390);
      expect(find.byType(AuthView), findsOneWidget);
      expect(_recovery, findsNothing);
      expect(
        find.text('Your session has expired. Sign in again.'),
        findsOneWidget,
      );
      expect(await f.sessions.read(_origin), isNull);
      expect(
        f.adapter.calls.where((c) => c.path == '/auth/logout'),
        isEmpty,
        reason: 'an involuntary end never revokes',
      );
      await f.close(t);
    },
  );

  for (final (name, error) in <(String, Object)>[
    ('a Keystore/Keychain exception', StateError('KeyStoreException')),
    ('an unreadable record', const FormatException('Data has been reset')),
  ]) {
    testWidgets(
      'secure storage failure ($name): recovery state, nothing deleted, retry restores the session',
      (t) async {
        final store = _FlakyStore();
        final f = RootFixture(sessionStore: store);
        // The fixture seeds the session in mount(); make reads fail from the
        // moment the app starts reading.
        f.overrides['GET /auth/me'] = (_) => {
          'id': 'alice',
          'name': 'alice',
          'email': 'alice@example.invalid',
          'emailVerified': true,
        };
        store.readError = error;
        await f.mount(t, 'light', 390);
        expect(_recovery, findsOneWidget);
        expect(find.byType(AuthView), findsNothing);
        expect(store.clears, 0);
        expect(
          find.text('Your saved sign-in is not available yet'),
          findsOneWidget,
        );

        // The device unlocks / the Keystore answers again.
        store.readError = null;
        await t.tap(find.byKey(const Key('session-recovery-retry')));
        await f.flush(t);
        expect(_recovery, findsNothing);
        expect(
          find.byType(GlobalServerSelector).evaluate().isNotEmpty ||
              find.byType(WorkspaceView).evaluate().isNotEmpty,
          isTrue,
        );
        expect(
          (await store.read(_origin))?.refreshToken,
          anyOf('fixture-only'),
        );
        await f.close(t);
      },
    );
  }

  testWidgets('retry after the server returns restores the session', (t) async {
    final f = RootFixture();
    f.adapter.statuses['GET /auth/me'] = 503;
    await f.mount(t, 'light', 390);
    expect(_recovery, findsOneWidget);
    f.adapter.statuses.remove('GET /auth/me');
    await t.tap(find.byKey(const Key('session-recovery-retry')));
    await f.flush(t);
    expect(_recovery, findsNothing);
    expect(find.byType(GlobalServerSelector), findsOneWidget);
    await f.close(t);
  });

  testWidgets(
    '"Sign in again" is an explicit choice that keeps stored credentials until a new sign-in',
    (t) async {
      final f = RootFixture();
      f.adapter.statuses['GET /auth/me'] = 503;
      await f.mount(t, 'light', 390);
      await t.tap(find.byKey(const Key('session-recovery-sign-in')));
      await f.flush(t);
      expect(find.byType(AuthView), findsOneWidget);
      expect((await f.sessions.read(_origin))?.refreshToken, 'fixture-only');
      await f.close(t);
    },
  );

  // Web AuthBootstrapStatus.tsx:23-31,46-57 (MAX_AUTH_RESTORE_MS,
  // authRestoreMachine.ts:16): restoring for 30 s offers Sign out and Try
  // again; nothing is signed out by the timer itself.
  group('a restore that does not answer', () {
    Future<RootFixture> stalled(WidgetTester t) async {
      final f = RootFixture();
      f.holds['GET /auth/me'] = Completer<dynamic>();
      await f.mount(t, 'light', 390, settle: false);
      await f.flush(t);
      return f;
    }

    List<String> mePaths(RootFixture f) => [
      for (final call in f.adapter.calls)
        if (call.path == '/auth/me') call.path,
    ];

    testWidgets('offers Sign out and Try again after 30 s, not before', (
      t,
    ) async {
      final f = await stalled(t);
      expect(find.text('Restoring session…'), findsOneWidget);
      await t.pump(const Duration(seconds: 29));
      expect(find.text('This is taking longer than usual.'), findsNothing);
      expect(find.byKey(const Key('auth-restore-sign-out')), findsNothing);
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Restoring session…'), findsOneWidget);
      expect(find.text('This is taking longer than usual.'), findsOneWidget);
      expect(find.byKey(const Key('auth-restore-sign-out')), findsOneWidget);
      expect(find.byKey(const Key('auth-restore-retry')), findsOneWidget);
      // The timer signs nobody out.
      expect((await f.sessions.read(_origin))?.refreshToken, 'fixture-only');
      f.holds['GET /auth/me']!.complete({
        'id': 'alice',
        'name': 'alice',
        'email': 'alice@example.invalid',
        'emailVerified': true,
      });
      await f.flush(t);
      expect(find.byType(GlobalServerSelector), findsOneWidget);
      await f.close(t);
    });

    // Dynamic Type on a phone: the two buttons wrap instead of overflowing.
    for (final scale in const [2.0, 3.1]) {
      testWidgets('Sign out and Try again fit at ${scale}x text on a phone', (
        t,
      ) async {
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final f = await stalled(t);
        await t.pump(const Duration(seconds: 30));
        expect(find.byKey(const Key('auth-restore-retry')), findsOneWidget);
        expect(t.takeException(), isNull);
        for (final key in const [
          'auth-restore-sign-out',
          'auth-restore-retry',
        ]) {
          final box = t.getRect(find.byKey(Key(key)));
          expect(box.left, greaterThanOrEqualTo(0));
          expect(box.right, lessThanOrEqualTo(390));
        }
        f.holds['GET /auth/me']!.complete(null);
        await f.flush(t);
        await f.close(t);
      });
    }

    testWidgets('Try again starts the restore over', (t) async {
      final f = await stalled(t);
      await t.pump(const Duration(seconds: 30));
      expect(mePaths(f), ['/auth/me']);
      await t.tap(find.byKey(const Key('auth-restore-retry')));
      await f.flush(t);
      expect(mePaths(f), ['/auth/me', '/auth/me']);
      // Both the abandoned and the new read get the ordinary answer.
      f.holds['GET /auth/me']!.complete(null);
      await f.flush(t);
      expect(find.byType(GlobalServerSelector), findsOneWidget);
      await f.close(t);
    });

    testWidgets(
      'Sign out ends the session and a late answer cannot revive it',
      (t) async {
        final f = await stalled(t);
        final held = f.holds['GET /auth/me']!;
        await t.pump(const Duration(seconds: 30));
        await t.tap(find.byKey(const Key('auth-restore-sign-out')));
        await f.flush(t);
        expect(find.byType(AuthView), findsOneWidget);
        expect(await f.sessions.read(_origin), isNull);
        held.complete({
          'id': 'alice',
          'name': 'alice',
          'email': 'alice@example.invalid',
          'emailVerified': true,
        });
        await f.flush(t);
        expect(find.byType(AuthView), findsOneWidget);
        expect(find.byType(GlobalServerSelector), findsNothing);
        expect(await f.sessions.read(_origin), isNull);
        await f.close(t);
      },
    );
  });

  for (final status in [400, 403, 404, 408, 429, 500, 503]) {
    testWidgets(
      'cached account and /auth/me $status: stays signed in on the cached workspace',
      (t) async {
        final f = RootFixture();
        f.adapter.statuses['GET /auth/me'] = status;
        await f.mount(t, 'light', 390, cachedSession: true);
        expect(find.byType(AuthView), findsNothing);
        expect(_recovery, findsNothing);
        expect(
          find.byType(GlobalServerSelector).evaluate().isNotEmpty ||
              find.byType(WorkspaceView).evaluate().isNotEmpty,
          isTrue,
        );
        expect(f.client.signedIn, isTrue);
        expect(f.client.restoredOffline, isTrue);
        expect((await f.sessions.read(_origin))?.refreshToken, 'fixture-only');
        await f.close(t);
      },
    );
  }
}
