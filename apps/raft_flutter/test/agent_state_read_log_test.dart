import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/agent_state_read_log.dart';

Map<String, Object?> _rawRead(
  String id, {
  String readerId = 'warden',
  String readerName = 'warden',
  String targetId = 'kirby',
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

AgentStateReadLogEntry _entry(String id) =>
    AgentStateReadLogEntry.parse(_rawRead(id))!;

void main() {
  test('canSeeServerStateReads allows owners and admins only', () {
    expect(canSeeServerStateReads('owner'), true);
    expect(canSeeServerStateReads('admin'), true);
    expect(canSeeServerStateReads('member'), false);
    expect(canSeeServerStateReads('guest'), false);
    expect(canSeeServerStateReads(null), false);
    expect(canSeeServerStateReads('unknown'), false);
  });

  test('appendStateReads preserves order and deduplicates by id', () {
    final merged = appendStateReads(
      [_entry('r1'), _entry('r2')],
      [_entry('r2'), _entry('r3'), _entry('r3')],
    );
    expect(merged.map((e) => e.id).toList(), ['r1', 'r2', 'r3']);
  });

  test(
    'agentStateReadFailure classifies 403 as forbidden and others failed',
    () {
      expect(
        agentStateReadFailure(const RaftApiException('no', status: 403)),
        AgentStateReadFailure.forbidden,
      );
      expect(
        agentStateReadFailure(const RaftApiException('boom', status: 500)),
        AgentStateReadFailure.failed,
      );
      expect(
        agentStateReadFailure(const RaftApiException('missing', status: 404)),
        AgentStateReadFailure.failed,
      );
      expect(
        agentStateReadFailure(StateError('offline')),
        AgentStateReadFailure.failed,
      );
    },
  );

  test('path encodes serverId and query includes limit, agentId, cursor', () {
    expect(
      agentStateReadsPath('srv/1'),
      '/servers/srv%2F1/agent-state-history/reads',
    );
    expect(agentStateReadsQuery(), {'limit': 20});
    expect(
      agentStateReadsQuery(
        agentId: 'a1',
        before: const AgentStateReadLogCursor(
          readAt: '2026-12-03T09:00:00.000Z',
          id: 'r20',
        ),
        limit: 10,
      ),
      {
        'limit': 10,
        'agentId': 'a1',
        'before': '2026-12-03T09:00:00.000Z',
        'beforeId': 'r20',
      },
    );
  });

  test(
    'AgentStateReadLogPage.parse decodes valid page and rejects bad payloads',
    () {
      final page = AgentStateReadLogPage.parse({
        'reads': [_rawRead('r1', eventCount: 0)],
        'nextBefore': {'readAt': '2026-12-03T09:00:00.000Z', 'id': 'r1'},
      });
      expect(page.reads.length, 1);
      expect(page.reads.first.eventCount, 0);
      expect(
        page.nextBefore,
        const AgentStateReadLogCursor(
          readAt: '2026-12-03T09:00:00.000Z',
          id: 'r1',
        ),
      );

      final empty = AgentStateReadLogPage.parse({
        'reads': const [],
        'nextBefore': null,
      });
      expect(empty.reads, isEmpty);
      expect(empty.nextBefore, isNull);

      for (final bad in <Object?>[
        null,
        '<html>proxy</html>',
        const {},
        {'reads': 'not-a-list'},
        {
          'reads': [
            {'id': 'r1'},
          ],
        },
        {
          'reads': [_rawRead('r1', eventCount: -1)],
        },
        {
          'reads': [_rawRead('r1')],
          'nextBefore': {'readAt': ''},
        },
      ]) {
        expect(
          () => AgentStateReadLogPage.parse(bad),
          throwsFormatException,
          reason: 'expected FormatException for $bad',
        );
      }
    },
  );

  test(
    'controller loads, paginates, deduplicates, and guards double-tap',
    () async {
      final requests = <(String, Map<String, dynamic>?)>[];
      final page2 = Completer<dynamic>();
      late AgentStateReadLogController controller;
      controller = AgentStateReadLogController(
        query: (path, {query}) {
          requests.add((path, query));
          if (query?['before'] == null) {
            return Future.value({
              'reads': [_rawRead('r1'), _rawRead('r2')],
              'nextBefore': {'readAt': '2026-12-03T08:00:00.000Z', 'id': 'r2'},
            });
          }
          return page2.future;
        },
        serverId: 's1',
        readScopeIdentity: () => ('s1', 'u1', 'owner', 0),
      );
      addTearDown(controller.dispose);

      await controller.load();
      final first = controller.state as AgentStateReadLogReady;
      expect(first.reads.map((r) => r.id).toList(), ['r1', 'r2']);
      expect(first.next?.id, 'r2');
      expect(requests.length, 1);

      final more1 = controller.loadMore();
      final more2 = controller.loadMore();
      expect((controller.state as AgentStateReadLogReady).loadingMore, true);
      expect(requests.length, 2);
      expect(requests[1].$2, {
        'limit': 20,
        'before': '2026-12-03T08:00:00.000Z',
        'beforeId': 'r2',
      });

      page2.complete({
        'reads': [_rawRead('r2'), _rawRead('r3')],
        'nextBefore': null,
      });
      await Future.wait([more1, more2]);
      final after = controller.state as AgentStateReadLogReady;
      expect(after.reads.map((r) => r.id).toList(), ['r1', 'r2', 'r3']);
      expect(after.next, isNull);
      expect(after.loadingMore, false);
      expect(after.moreFailed, false);
    },
  );

  test(
    'controller maps 403 to forbidden and retries non-403 failures',
    () async {
      var attempt = 0;
      var forbiddenCount = 0;
      final controller = AgentStateReadLogController(
        query: (path, {query}) async {
          attempt++;
          if (attempt == 1) throw const RaftApiException('down', status: 500);
          if (attempt == 2) {
            return {
              'reads': [_rawRead('r1')],
              'nextBefore': {'readAt': '2026-12-03T09:00:00.000Z', 'id': 'r1'},
            };
          }
          if (attempt == 3) throw StateError('offline');
          throw const RaftApiException('forbidden', status: 403);
        },
        serverId: 's1',
        readScopeIdentity: () => 'scope-1',
        onForbidden: (_) => forbiddenCount++,
      );
      addTearDown(controller.dispose);

      await controller.load();
      expect(controller.state, isA<AgentStateReadLogFailed>());

      await controller.reload();
      expect((controller.state as AgentStateReadLogReady).reads.length, 1);

      await controller.loadMore();
      final afterMoreFail = controller.state as AgentStateReadLogReady;
      expect(afterMoreFail.moreFailed, true);
      expect(afterMoreFail.loadingMore, false);

      await controller.loadMore();
      expect(controller.state, isA<AgentStateReadLogForbidden>());
      expect(forbiddenCount, 1);
    },
  );

  test(
    'scope change and dispose drop late responses; snapshot survives non-403',
    () async {
      final pending1 = Completer<dynamic>();
      final pending2 = Completer<dynamic>();
      var call = 0;
      final cached = AgentStateReadLogPage(
        reads: [_entry('cached')],
        nextBefore: null,
      );
      final controller = AgentStateReadLogController(
        query: (path, {query}) {
          call++;
          if (call == 1) return pending1.future;
          if (call == 2) return pending2.future;
          return Future.error(const RaftApiException('down', status: 503));
        },
        serverId: 's1',
        readScopeIdentity: () => 'scope-1',
        initialPage: cached,
      );

      final firstLoad = controller.load();
      expect(
        (controller.state as AgentStateReadLogReady).reads.first.id,
        'cached',
      );

      final changed = controller.updateScope(
        query: (path, {query}) => pending2.future,
        serverId: 's2',
        readScopeIdentity: () => 'scope-2',
      );
      expect(changed, true);
      expect(controller.state, isA<AgentStateReadLogLoading>());

      final secondLoad = controller.load();
      pending1.complete({
        'reads': [_rawRead('stale-from-s1')],
        'nextBefore': null,
      });
      await firstLoad;
      expect(controller.state, isA<AgentStateReadLogLoading>());

      pending2.complete({
        'reads': [_rawRead('fresh-s2')],
        'nextBefore': null,
      });
      await secondLoad;
      expect(
        (controller.state as AgentStateReadLogReady).reads.first.id,
        'fresh-s2',
      );

      // Revalidation failure with cached ready state keeps existing rows.
      final revalController = AgentStateReadLogController(
        query: (path, {query}) async =>
            throw const RaftApiException('down', status: 503),
        serverId: 's2',
        readScopeIdentity: () => 'scope-2',
        initialPage: cached,
      );
      await revalController.load();
      expect(
        (revalController.state as AgentStateReadLogReady).reads.first.id,
        'cached',
      );
      revalController.dispose();

      // Dispose ignores late completion without throwing.
      final late = Completer<dynamic>();
      final disposable = AgentStateReadLogController(
        query: (path, {query}) => late.future,
        serverId: 's1',
        readScopeIdentity: () => 'scope-1',
      );
      final inflight = disposable.load();
      disposable.dispose();
      late.complete({
        'reads': [_rawRead('late')],
        'nextBefore': null,
      });
      await inflight;

      controller.dispose();
    },
  );

  test('revisit load and loadMore race: neither completion order drops rows or wipes page 2', () async {
    // Order 1: revisit load resolves BEFORE loadMore -> load dropped, no gap.
    final reval1 = Completer<dynamic>();
    final more1 = Completer<dynamic>();
    final seeded = AgentStateReadLogPage(
      reads: [_entry('r2'), _entry('r3')],
      nextBefore: const AgentStateReadLogCursor(
        readAt: '2026-12-03T08:00:00.000Z',
        id: 'r3',
      ),
    );
    final c1 = AgentStateReadLogController(
      query: (path, {query}) =>
          query?['before'] == null ? reval1.future : more1.future,
      serverId: 's1',
      readScopeIdentity: () => 'scope-1',
      initialPage: seeded,
    );
    addTearDown(c1.dispose);

    final fReval1 = c1.load();
    final fMore1 = c1.loadMore();
    reval1.complete({
      'reads': [_rawRead('r1'), _rawRead('r2')],
      'nextBefore': {'readAt': '2026-12-03T08:30:00.000Z', 'id': 'r2'},
    });
    await fReval1;
    expect((c1.state as AgentStateReadLogReady).loadingMore, true);
    expect(
      (c1.state as AgentStateReadLogReady).reads.map((r) => r.id).toList(),
      ['r2', 'r3'],
    );

    more1.complete({
      'reads': [_rawRead('r4')],
      'nextBefore': null,
    });
    await fMore1;
    final after1 = c1.state as AgentStateReadLogReady;
    expect(after1.reads.map((r) => r.id).toList(), ['r2', 'r3', 'r4']);
    expect(after1.next, isNull);
    expect(after1.loadingMore, false);

    // Order 2: loadMore resolves BEFORE revisit load -> late load dropped.
    final reval2 = Completer<dynamic>();
    final more2 = Completer<dynamic>();
    final c2 = AgentStateReadLogController(
      query: (path, {query}) =>
          query?['before'] == null ? reval2.future : more2.future,
      serverId: 's1',
      readScopeIdentity: () => 'scope-1',
      initialPage: seeded,
    );
    addTearDown(c2.dispose);

    final fReval2 = c2.load();
    final fMore2 = c2.loadMore();
    more2.complete({
      'reads': [_rawRead('r4')],
      'nextBefore': null,
    });
    await fMore2;
    expect(
      (c2.state as AgentStateReadLogReady).reads.map((r) => r.id).toList(),
      ['r2', 'r3', 'r4'],
    );

    reval2.complete({
      'reads': [_rawRead('r1'), _rawRead('r2')],
      'nextBefore': {'readAt': '2026-12-03T08:30:00.000Z', 'id': 'r2'},
    });
    await fReval2;
    expect(
      (c2.state as AgentStateReadLogReady).reads.map((r) => r.id).toList(),
      ['r2', 'r3', 'r4'],
    );
  });

  test('reload ending with next=null drops stale loadMore failure without stuck banner', () async {
    final staleMore = Completer<dynamic>();
    final reloadPage = Completer<dynamic>();
    final seeded = AgentStateReadLogPage(
      reads: [_entry('r1')],
      nextBefore: const AgentStateReadLogCursor(
        readAt: '2026-12-03T08:00:00.000Z',
        id: 'r1',
      ),
    );
    final controller = AgentStateReadLogController(
      query: (path, {query}) =>
          query?['before'] != null ? staleMore.future : reloadPage.future,
      serverId: 's1',
      readScopeIdentity: () => 'scope-1',
      initialPage: seeded,
    );
    addTearDown(controller.dispose);

    final fMore = controller.loadMore();
    final fReload = controller.reload();
    reloadPage.complete({
      'reads': [_rawRead('r-only')],
      'nextBefore': null,
    });
    await fReload;

    staleMore.completeError(const RaftApiException('boom', status: 500));
    await fMore;

    final state = controller.state as AgentStateReadLogReady;
    expect(state.reads.map((r) => r.id).toList(), ['r-only']);
    expect(state.next, isNull);
    expect(state.moreFailed, false);
    expect(state.loadingMore, false);
  });

  test('live authGeneration change hides stale state and drops in-flight and new reads', () async {
    var authGen = 1;
    var accepted = 0;
    var queries = 0;
    final inflight = Completer<dynamic>();
    final controller = AgentStateReadLogController(
      query: (path, {query}) {
        queries++;
        if (queries == 1) {
          return Future.value({
            'reads': [_rawRead('secret-audit')],
            'nextBefore': {'readAt': '2026-12-03T08:00:00.000Z', 'id': 's1'},
          });
        }
        return inflight.future;
      },
      serverId: 's1',
      readScopeIdentity: () => ('s1', 'u1', 'owner', authGen),
      onPageAccepted: (_, _) => accepted++,
    );
    addTearDown(controller.dispose);

    await controller.load();
    expect(accepted, 1);
    expect(
      (controller.state as AgentStateReadLogReady).reads.first.id,
      'secret-audit',
    );

    final pendingMore = controller.loadMore();
    authGen++;

    // Immediately masked without waiting for updateScope.
    expect(controller.state, isA<AgentStateReadLogLoading>());

    inflight.complete({
      'reads': [_rawRead('late-page-2')],
      'nextBefore': null,
    });
    await pendingMore;
    expect(controller.state, isA<AgentStateReadLogLoading>());

    // New load/loadMore calls are blocked until updateScope rebinds.
    final callsBefore = queries;
    await controller.load();
    await controller.loadMore();
    expect(queries, callsBefore);
    expect(accepted, 1);
  });

  test('non-resetting load cancelling in-flight loadMore clears loadingMore even on failure', () async {
    final staleMore = Completer<dynamic>();
    var moreCalls = 0;
    final seeded = AgentStateReadLogPage(
      reads: [_entry('r1')],
      nextBefore: const AgentStateReadLogCursor(
        readAt: '2026-12-03T08:00:00.000Z',
        id: 'r1',
      ),
    );
    final controller = AgentStateReadLogController(
      query: (path, {query}) {
        if (query?['before'] == null) {
          return Future.error(const RaftApiException('down', status: 500));
        }
        moreCalls++;
        if (moreCalls == 1) return staleMore.future;
        return Future.value({
          'reads': [_rawRead('r2')],
          'nextBefore': null,
        });
      },
      serverId: 's1',
      readScopeIdentity: () => 'scope-1',
      initialPage: seeded,
    );
    addTearDown(controller.dispose);

    final fStaleMore = controller.loadMore();
    expect((controller.state as AgentStateReadLogReady).loadingMore, true);

    await controller.load();
    expect((controller.state as AgentStateReadLogReady).loadingMore, false);

    staleMore.complete({
      'reads': [_rawRead('stale')],
      'nextBefore': null,
    });
    await fStaleMore;
    expect(
      (controller.state as AgentStateReadLogReady).reads
          .map((r) => r.id)
          .toList(),
      ['r1'],
    );
    expect((controller.state as AgentStateReadLogReady).loadingMore, false);

    await controller.loadMore();
    final after = controller.state as AgentStateReadLogReady;
    expect(after.reads.map((r) => r.id).toList(), ['r1', 'r2']);
    expect(after.next, isNull);
    expect(after.loadingMore, false);
  });
}
