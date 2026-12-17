import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/administration_state_reads_section.dart';
import 'package:raft_flutter/features/administration_view.dart';
import 'package:raft_ui/raft_ui.dart';

typedef _Route = FutureOr<Object?> Function(Map<String, dynamic>? query);

class _Client extends RaftClient {
  _Client(this.routes, {super.origin = 'https://raft.invalid'})
    : super(sessionStore: MemorySessionStore()) {
    user = RaftRecord({'id': 'u-owner', 'name': 'owner'});
    selectServer('s1');
  }

  final Map<String, _Route> routes;
  final calls = <(String, Map<String, dynamic>?)>[];
  int authGen = 0;

  @override
  int get authenticationGeneration => authGen;

  @override
  void connect() {}

  @override
  Future<dynamic> request(
    String method,
    String path, {
    dynamic data,
    Map<String, dynamic>? query,
    bool authorized = true,
    bool retried = false,
    UploadCancellation? cancellation,
    void Function(int, int)? onSendProgress,
    Map<String, dynamic>? headers,
    bool acceptServerExit = false,
    Duration? receiveTimeout,
  }) async {
    final key = '$method $path';
    calls.add((key, query == null ? null : Map<String, dynamic>.from(query)));
    final route = routes[key];
    if (route == null) throw RaftApiException('Not found: $key', status: 404);
    final value = await route(query);
    if (value is RaftApiException) throw value;
    return value;
  }
}

Map<String, Object?> _readRow(
  String id, {
  String readerId = 'a-warden',
  String readerName = 'warden',
  String targetId = 'a-kirby',
  String targetName = 'kirby',
  int eventCount = 4,
  String readAt = '2026-12-03T09:00:00.000Z',
}) => {
  'id': id,
  'reader': {'id': readerId, 'name': readerName},
  'target': {'id': targetId, 'name': targetName},
  'from': '2026-12-02T09:00:00.000Z',
  'to': '2026-12-03T09:00:00.000Z',
  'eventCount': eventCount,
  'readAt': readAt,
};

WorkspaceController _controller(
  _Client client, {
  String serverId = 's1',
  String role = 'owner',
}) {
  client.selectServer(serverId);
  final w = WorkspaceController(client);
  w.server = RaftRecord({
    'id': serverId,
    'name': 'Acme',
    'slug': 'acme',
    'role': role,
  });
  return w;
}

Widget _host(
  Widget child, {
  Brightness brightness = Brightness.light,
  double textScale = 1,
}) => MaterialApp(
  theme: raftTheme(dark: brightness == Brightness.dark),
  home: MediaQuery(
    data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
    child: Scaffold(body: SingleChildScrollView(child: child)),
  ),
);

void main() {
  for (final role in ['owner', 'admin']) {
    testWidgets(
      '$role sees read-only log with resolved labels and singular/plural',
      (t) async {
        final client = _Client({
          'GET /agents': (_) => [
            {
              'id': 'a-warden',
              'name': 'warden',
              'displayName': 'Warden',
              'status': 'active',
            },
            {
              'id': 'a-kirby',
              'name': 'kirby',
              'displayName': 'Kirby',
              'status': 'active',
            },
          ],
          'GET /servers/s1/agent-state-history/reads': (_) => {
            'reads': [
              _readRow('r1', eventCount: 4),
              _readRow(
                'r2',
                readerId: 'a-gone',
                readerName: 'former-bot',
                targetId: 'a-kirby',
                targetName: 'kirby',
                eventCount: 1,
              ),
            ],
            'nextBefore': null,
          },
        });
        final w = _controller(client, role: role);
        addTearDown(w.dispose);

        await t.pumpWidget(_host(AdminAgentStateReadsSection(w: w)));
        await t.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('admin-section-agent-state-reads')),
          findsOneWidget,
        );
        expect(find.text('Agent state history'), findsOneWidget);
        expect(find.text('Read log'), findsOneWidget);
        expect(find.text('Warden → Kirby'), findsOneWidget);
        expect(find.text('former-bot → Kirby'), findsOneWidget);
        expect(find.textContaining('4 state changes'), findsOneWidget);
        expect(find.textContaining('1 state change'), findsOneWidget);
        expect(find.byType(RaftSettingsRecipeButton), findsNothing);
        final readCalls = client.calls.where(
          (c) => c.$1 == 'GET /servers/s1/agent-state-history/reads',
        );
        expect(readCalls.length, 1);
        expect(readCalls.single.$2, {'limit': 20});
      },
    );
  }

  for (final role in ['member', 'guest']) {
    testWidgets('$role renders no section and fires no request', (t) async {
      final client = _Client({
        'GET /servers/s1/agent-state-history/reads': (_) => {
          'reads': [_readRow('r1')],
          'nextBefore': null,
        },
      });
      final w = _controller(client, role: role);
      addTearDown(w.dispose);

      await t.pumpWidget(_host(AdminAgentStateReadsSection(w: w)));
      await t.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('admin-section-agent-state-reads')),
        findsNothing,
      );
      expect(client.calls, isEmpty);
    });
  }

  testWidgets('403 hides section completely', (t) async {
    final client = _Client({
      'GET /agents': (_) => const [],
      'GET /servers/s1/agent-state-history/reads': (_) =>
          const RaftApiException('forbidden', status: 403),
    });
    final w = _controller(client, role: 'admin');
    addTearDown(w.dispose);

    await t.pumpWidget(_host(AdminAgentStateReadsSection(w: w)));
    await t.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('admin-section-agent-state-reads')),
      findsNothing,
    );
  });

  testWidgets('loading spinner, empty state, and error retry recovery', (
    t,
  ) async {
    final gate = Completer<Object?>();
    var attempt = 0;
    final client = _Client({
      'GET /agents': (_) => const [],
      'GET /servers/s1/agent-state-history/reads': (_) {
        attempt++;
        if (attempt == 1) return gate.future;
        return {'reads': const [], 'nextBefore': null};
      },
    });
    final w = _controller(client);
    addTearDown(w.dispose);

    await t.pumpWidget(_host(AdminAgentStateReadsSection(w: w)));
    await t.pump();
    expect(
      find.byKey(const ValueKey('state-history-reads-loading')),
      findsOneWidget,
    );

    gate.complete(const RaftApiException('boom', status: 500));
    await t.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('state-history-reads-failed')),
      findsOneWidget,
    );
    expect(find.text("Couldn't load the read log."), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('state-history-reads-retry')));
    await t.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('state-history-reads-empty')),
      findsOneWidget,
    );
    expect(find.text('No reads yet.'), findsOneWidget);
  });

  testWidgets(
    'pagination shows failure banner, retries, and hides button at end',
    (t) async {
      var moreAttempt = 0;
      final client = _Client({
        'GET /agents': (_) => const [],
        'GET /servers/s1/agent-state-history/reads': (query) {
          if (query?['before'] == null) {
            return {
              'reads': [
                _readRow('r1', readerName: 'alpha', targetName: 'beta'),
              ],
              'nextBefore': {'readAt': '2026-12-03T08:00:00.000Z', 'id': 'r1'},
            };
          }
          moreAttempt++;
          if (moreAttempt == 1) {
            return const RaftApiException('temporary', status: 502);
          }
          return {
            'reads': [
              _readRow('r1', readerName: 'alpha', targetName: 'beta'),
              _readRow('r2', readerName: 'gamma', targetName: 'delta'),
            ],
            'nextBefore': null,
          };
        },
      });
      final w = _controller(client);
      addTearDown(w.dispose);

      await t.pumpWidget(_host(AdminAgentStateReadsSection(w: w)));
      await t.pumpAndSettle();
      expect(find.text('alpha → beta'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('state-history-reads-more')),
        findsOneWidget,
      );

      await t.tap(find.byKey(const ValueKey('state-history-reads-more')));
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('state-history-reads-more-failed')),
        findsOneWidget,
      );
      expect(find.text("Couldn't load more reads."), findsOneWidget);

      await t.tap(find.byKey(const ValueKey('state-history-reads-more')));
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('state-history-reads-more-failed')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('state-history-reads-more')),
        findsNothing,
      );
      expect(find.text('alpha → beta'), findsOneWidget);
      expect(find.text('gamma → delta'), findsOneWidget);
    },
  );

  testWidgets('server switch drops stale reads and loads new server', (
    t,
  ) async {
    final s1Gate = Completer<Object?>();
    final client = _Client({
      'GET /agents': (_) => const [],
      'GET /servers/s1/agent-state-history/reads': (_) => s1Gate.future,
      'GET /servers/s2/agent-state-history/reads': (_) => {
        'reads': [_readRow('r2', readerName: 'server2-bot', targetName: 't2')],
        'nextBefore': null,
      },
    });
    final w = _controller(client, serverId: 's1');
    addTearDown(w.dispose);

    await t.pumpWidget(_host(AdminAgentStateReadsSection(w: w)));
    await t.pump();

    client.selectServer('s2');
    w.server = RaftRecord({
      'id': 's2',
      'name': 'Beta',
      'slug': 'beta',
      'role': 'owner',
    });
    await t.pumpWidget(_host(AdminAgentStateReadsSection(w: w)));
    await t.pumpAndSettle();

    s1Gate.complete({
      'reads': [_readRow('r1', readerName: 'stale-s1', targetName: 't1')],
      'nextBefore': null,
    });
    await t.pumpAndSettle();

    expect(find.text('server2-bot → t2'), findsOneWidget);
    expect(find.text('stale-s1 → t1'), findsNothing);
  });

  testWidgets('revisit paints snapshot immediately while revalidating', (
    t,
  ) async {
    var hang = false;
    final revisitGate = Completer<Object?>();
    final client = _Client({
      'GET /agents': (_) => const [],
      'GET /servers/s1/agent-state-history/reads': (_) {
        if (hang) return revisitGate.future;
        return {
          'reads': [_readRow('r1', readerName: 'cached-bot', targetName: 't1')],
          'nextBefore': null,
        };
      },
    });
    final w = _controller(client);
    addTearDown(w.dispose);

    await t.pumpWidget(_host(AdminAgentStateReadsSection(w: w)));
    await t.pumpAndSettle();
    expect(find.text('cached-bot → t1'), findsOneWidget);

    await t.pumpWidget(_host(const SizedBox()));
    await t.pump();

    hang = true;
    await t.pumpWidget(_host(AdminAgentStateReadsSection(w: w)));
    await t.pump();
    expect(find.text('cached-bot → t1'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('state-history-reads-loading')),
      findsNothing,
    );

    revisitGate.complete(const RaftApiException('demoted', status: 403));
    await t.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('admin-section-agent-state-reads')),
      findsNothing,
    );
  });

  testWidgets(
    'revisit refuses cached snapshot after authenticationGeneration bumps',
    (t) async {
      var hang = false;
      final revisitGate = Completer<Object?>();
      final client = _Client({
        'GET /agents': (_) => const [],
        'GET /servers/s1/agent-state-history/reads': (_) {
          if (hang) return revisitGate.future;
          return {
            'reads': [
              _readRow('r1', readerName: 'old-session-bot', targetName: 't1'),
            ],
            'nextBefore': null,
          };
        },
      });
      final w = _controller(client);
      addTearDown(w.dispose);

      await t.pumpWidget(_host(AdminAgentStateReadsSection(w: w)));
      await t.pumpAndSettle();
      expect(find.text('old-session-bot → t1'), findsOneWidget);

      await t.pumpWidget(_host(const SizedBox()));
      await t.pump();

      client.authGen++;
      hang = true;
      await t.pumpWidget(_host(AdminAgentStateReadsSection(w: w)));
      await t.pump();
      expect(find.text('old-session-bot → t1'), findsNothing);
      expect(
        find.byKey(const ValueKey('state-history-reads-loading')),
        findsOneWidget,
      );

      revisitGate.complete({
        'reads': [
          _readRow('r2', readerName: 'new-session-bot', targetName: 't2'),
        ],
        'nextBefore': null,
      });
      await t.pumpAndSettle();
      expect(find.text('new-session-bot → t2'), findsOneWidget);
    },
  );

  testWidgets('workspace end clears live audit rows and drops late response', (
    t,
  ) async {
    final lateMore = Completer<Object?>();
    final client = _Client({
      'GET /agents': (_) => const [],
      'GET /servers/s1/agent-state-history/reads': (query) {
        if (query?['before'] == null) {
          return {
            'reads': [_readRow('r1', readerName: 'live-bot', targetName: 't1')],
            'nextBefore': {'readAt': '2026-12-03T08:00:00.000Z', 'id': 'r1'},
          };
        }
        return lateMore.future;
      },
    });
    final w = _controller(client);
    addTearDown(w.dispose);

    await t.pumpWidget(_host(AdminAgentStateReadsSection(w: w)));
    await t.pumpAndSettle();
    expect(find.text('live-bot → t1'), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('state-history-reads-more')));
    await t.pump();

    client.selectServer('s2');
    await t.pump();
    expect(find.text('live-bot → t1'), findsNothing);
    expect(
      find.byKey(const ValueKey('state-history-reads-loading')),
      findsOneWidget,
    );

    lateMore.complete({
      'reads': [_readRow('r2', readerName: 'late-bot', targetName: 't2')],
      'nextBefore': null,
    });
    await t.pump();
    expect(find.text('late-bot → t2'), findsNothing);
  });

  testWidgets('mounted inside AdministrationView for owner', (t) async {
    final client = _Client({
      'GET /servers/s1/members': (_) => const [],
      'GET /agents': (_) => const [],
      'GET /servers/s1/invites': (_) => const [],
      'GET /servers/s1/join-links': (_) => const [],
      'GET /servers/s1/agreement': (_) => {'enabled': false},
      'GET /servers/s1/settings': (_) => {'settings': const {}},
      'GET /servers/s1/setup-projection': (_) => {
        'surface': 'none',
        'phase': 'complete',
      },
      'GET /servers/s1/translation-settings': (_) => {
        'translationEnabled': false,
      },
      'GET /servers/s1/product-analytics-settings': (_) => {'enabled': false},
      'POST /feature-flags/evaluate': (_) => {'evaluations': const []},
      'GET /servers/s1/agent-state-history/reads': (_) => {
        'reads': [_readRow('r1', readerName: 'admin-bot', targetName: 'peer')],
        'nextBefore': null,
      },
    });
    final w = _controller(client);
    addTearDown(w.dispose);

    await t.pumpWidget(_host(AdministrationView(controller: w)));
    await t.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('admin-section-agent-state-reads')),
      findsOneWidget,
    );
    expect(find.text('admin-bot → peer'), findsOneWidget);
  });

  for (final size in [const Size(390, 844), const Size(1280, 800)]) {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      testWidgets('no overflow at $size $brightness scale=2', (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final client = _Client({
          'GET /agents': (_) => const [],
          'GET /servers/s1/agent-state-history/reads': (_) => {
            'reads': [
              _readRow(
                'r1',
                readerName: 'long-admin-agent-name',
                targetName: 'long-target-agent-name',
                eventCount: 123,
              ),
            ],
            'nextBefore': {'readAt': '2026-12-03T09:00:00.000Z', 'id': 'r1'},
          },
        });
        final w = _controller(client);
        addTearDown(w.dispose);

        await t.pumpWidget(
          _host(
            AdminAgentStateReadsSection(w: w),
            brightness: brightness,
            textScale: 2,
          ),
        );
        await t.pumpAndSettle();

        expect(t.takeException(), isNull);
        expect(find.text('Show older reads'), findsOneWidget);
      });
    }
  }
}
