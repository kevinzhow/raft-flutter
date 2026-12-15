import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart' show RaftRecord;

import 'app_global_server_selector_test.dart' show RootFixture;

enum _Scenario {
  read,
  newer,
  lateEcho,
  serverSwitch,
  accountSwitch,
  filterSwitch,
  pageExit,
  refused,
}

void main() {
  testWidgets(
    'remote Artifact Done holds by frontier, Undo waits for Activity',
    (t) async {
      final f = RootFixture();
      var frontier = '9';
      var reads = 0;
      f.overrides['GET /announcements/active'] = (_) => {'announcements': []};
      f.overrides['GET /channels/inbox'] = (_) {
        reads++;
        return {
          'items': [
            {
              'kind': 'object',
              'objectKind': 'artifact',
              'objectId': 'art1',
              'summary': {'title': 'Proposal', 'kind': 'html'},
              'lastActivityAt': '2026-10-10T01:00:02Z',
              'unreadCount': 3,
              'hasMention': true,
              'doneFrontierSeq': frontier,
            },
          ],
          'totalCount': 0,
          'allCount': 0,
          'totalUnreadCount': 2,
          'activeUnreadCount': 2,
          'hasMore': false,
          'objectCount': 1,
          'objectUnreadCount': 1,
          'objectMentionUnreadCount': 1,
        };
      };
      void emit(
        String? position, {
        bool done = true,
        String kind = 'artifact',
      }) {
        f.client.event('activity_done:updated', {
          'serverId': 'a',
          'rowKind': 'object',
          'objectKind': kind,
          'rowId': 'art1',
          'done': done,
          'position': position,
        });
      }

      await f.mount(t, 'light', 1440, uri: Uri.parse('/s/alpha/activity'));
      try {
        f.client.event('rooms:joined', null);
        await f.flush(t);
        final store = f.workspace(t).activityUnread;
        final row = find.byKey(const ValueKey('activity-object-art1'));
        Future<void> refresh() async {
          final read = store.refresh();
          await f.flush(t);
          await read;
        }

        reads = 0;
        emit('8');
        emit('9', kind: 'other');
        await f.flush(t);
        expect(row, findsOneWidget);
        expect(store.totalUnreadCount, 3);
        emit('9');
        await f.flush(t);
        expect(row, findsNothing);
        expect(reads, 0);
        await refresh();
        expect(row, findsNothing);
        expect(store.totalUnreadCount, 2);
        final window = store.windowSince(0)!;
        expect(window['activeUnreadCount'], 2);
        expect(window['objectCount'], 0);
        expect(window['objectMentionUnreadCount'], 0);
        frontier = '10';
        await refresh();
        expect(row, findsOneWidget);
        emit(null);
        await f.flush(t);
        expect(row, findsNothing);
        reads = 0;
        emit(null, done: false);
        await t.pump(const Duration(seconds: 2));
        await f.flush(t);
        expect(reads, 0);
        f.client.event('activity:changed', {
          'serverId': 'a',
          'source': 'object',
        });
        await t.pump(const Duration(seconds: 3));
        await f.flush(t);
        expect(row, findsOneWidget);
        expect(store.totalUnreadCount, 3);
      } finally {
        await f.close(t);
      }
    },
  );

  for (final scenario in _Scenario.values) {
    testWidgets('Artifact Undo after Done – ${scenario.name}', (t) async {
      final f = RootFixture();
      final done = Completer<Map<String, dynamic>>();
      final undo = Completer<Map<String, dynamic>>();
      final writes = <String>[];
      final ids = <String>[];
      final servers = <Object?>[];
      final bodies = <dynamic>[];
      final newer = scenario == _Scenario.newer;
      final lateEcho = scenario == _Scenario.lateEcho;
      var reads = 0;
      var scoped = 0;
      final refused = scenario == _Scenario.refused;
      final filterSwitch = scenario == _Scenario.filterSwitch;
      final pageExit = scenario == _Scenario.pageExit;
      f.overrides['GET /announcements/active'] = (_) => {'announcements': []};
      f.overrides['GET /channels/inbox'] = (request) {
        if (request.queryParameters['scope'] == 'artifacts') {
          scoped++;
        } else {
          reads++;
        }
        if (done.isCompleted && (!undo.isCompleted || refused)) {
          return {
            'items': [],
            'totalCount': 0,
            'totalUnreadCount': 0,
            'hasMore': false,
            'objectCount': 0,
            'objectUnreadCount': 0,
          };
        }
        final unread = undo.isCompleted && !newer ? 0 : 1;
        return {
          'items': [
            {
              'kind': 'object',
              'objectKind': 'artifact',
              'objectId': 'art1',
              'summary': {'title': 'Proposal', 'kind': 'html'},
              'lastActivityAt': '2026-10-10T01:00:02Z',
              'unreadCount': unread,
              'hasMention': unread > 0,
              'doneFrontierSeq': undo.isCompleted && newer ? '10' : '9',
            },
          ],
          'totalCount': 0,
          'allCount': 0,
          'totalUnreadCount': 0,
          'activeUnreadCount': 0,
          'hasMore': false,
          'objectCount': 1,
          'objectUnreadCount': unread,
          'objectMentionUnreadCount': unread,
        };
      };
      void echo(String action, String id) {
        f.client.event('activity:changed', {
          'source': 'object',
          'serverId': 'a',
          'requestId': id,
        });
        if (lateEcho && action == 'done') {
          f.client.event('typing:start', {
            'serverId': 'a',
            'channelId': 'other',
          });
          f.client.event('presence:updated', {'serverId': 'elsewhere'});
        }
        f.client.event('activity_done:updated', {
          'serverId': 'a',
          'rowKind': 'object',
          'objectKind': 'artifact',
          'rowId': 'art1',
          'done': action == 'done',
          'position': action == 'done' ? '9' : null,
        });
      }

      for (final action in ['done', 'undone']) {
        f.overrides['POST /objects/activity/$action'] = (request) {
          writes.add(action);
          final id = request.headers['X-Raft-Client-Request-Id'] as String;
          ids.add(id);
          servers.add(request.headers['X-Server-Id']);
          bodies.add(request.data);
          if (action == 'undone' && refused) {
            f.adapter.statuses['POST /objects/activity/undone'] = 404;
          } else if (!lateEcho) {
            echo(action, id);
          }
          return action == 'done' ? done.future : undo.future;
        };
      }
      await f.mount(t, 'light', 1440, uri: Uri.parse('/s/alpha/activity'));
      try {
        f.client.event('rooms:joined', null);
        await f.flush(t);
        final store = f.workspace(t).activityUnread;
        final row = find.byKey(const ValueKey('activity-object-art1'));
        expect(row, findsOneWidget);
        expect(store.totalUnreadCount, 1);
        reads = 0;
        await t.tapAt(
          t.getCenter(row),
          kind: PointerDeviceKind.mouse,
          buttons: kSecondaryMouseButton,
        );
        await f.flush(t);
        await t.tap(
          find.byKey(const ValueKey('activity-menu-done')).hitTestable(),
        );
        await f.flush(t);
        expect(writes, ['done']);
        expect(row, findsNothing);
        await t.tap(find.text('Undo'));
        await f.flush(t);
        expect(writes, ['done']);
        if (scenario == _Scenario.accountSwitch) {
          f.client.user = RaftRecord({'id': 'other'});
        } else if (scenario == _Scenario.serverSwitch) {
          await f.pushUri(t, '/s/beta/settings/account');
          await f.flush(t);
          expect(f.client.serverId, 'b');
          await t.pump(const Duration(seconds: 3));
          await f.flush(t);
          reads = 0;
        }
        done.complete({'ok': true});
        await f.flush(t);
        if (scenario == _Scenario.accountSwitch) {
          expect(writes, ['done']);
          return;
        }
        expect(writes, ['done', 'undone']);
        expect(servers, ['a', 'a']);
        expect(bodies, [
          {'kind': 'artifact', 'objectId': 'art1', 'throughSeq': '9'},
          {'kind': 'artifact', 'objectId': 'art1'},
        ]);
        expect(ids.toSet(), hasLength(2));
        await t.pump(const Duration(seconds: 3));
        await f.flush(t);
        expect(reads, 0);
        if (filterSwitch) {
          await t.tap(find.text('Filter').hitTestable().first);
          await f.flush(t);
          await t.tap(find.text('Artifacts').hitTestable().last);
          await f.flush(t);
          expect(scoped, 1);
          reads = 0; // Changing scope also loads its own unfiltered facets.
          expect(row, findsNothing);
        } else if (pageExit) {
          await f.pushUri(t, '/s/alpha/settings/account');
          await f.flush(t);
          expect(row, findsNothing);
        }
        undo.complete({'ok': true});
        await f.flush(t);
        if (scenario == _Scenario.serverSwitch) {
          expect(reads, 0);
          return;
        }
        if (lateEcho) {
          echo('done', ids.first);
          await f.flush(t);
          expect(store.acceptedRows, hasLength(1));
          echo('undone', ids.last);
        }
        await t.pump(const Duration(seconds: 3));
        await f.flush(t);
        expect(reads, 1);
        if (refused) {
          expect(row, findsNothing);
          expect(store.acceptedRows, isEmpty);
          return;
        }
        if (filterSwitch) expect(scoped, 2);
        if (!pageExit) expect(row, findsOneWidget);
        expect(store.totalUnreadCount, newer ? 1 : 0);
        expect(
          store.acceptedRows.single['doneFrontierSeq'],
          newer ? '10' : '9',
        );
        expect(
          store.windowSince(0)!['objectMentionUnreadCount'],
          newer ? 1 : 0,
        );
        if (lateEcho) {
          // The same object and frontier can legitimately be Done again.
          f.client.event('activity_done:updated', {
            'serverId': 'a',
            'rowKind': 'object',
            'objectKind': 'artifact',
            'rowId': 'art1',
            'done': true,
            'position': '9',
          });
          await f.flush(t);
          expect(store.acceptedRows, isEmpty);
        }
      } finally {
        await f.close(t);
      }
    });
  }
}
