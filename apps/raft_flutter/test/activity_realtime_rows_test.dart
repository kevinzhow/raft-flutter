import 'dart:async';

import 'package:flutter/foundation.dart' show ValueKey;
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/device_preferences.dart';
import 'package:raft_flutter/data/source_activity_unread_store.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'activity_incremental_refresh_test.dart' show shown;
import 'activity_open_clears_new_test.dart' show activityRow;
import 'app_global_server_selector_test.dart'
    show RootAdapter, RootClient, RootFixture;
import 'support/activity_row_actions.dart' show activityNewCount;

const _target = 'b40d6509-a3d1-47e1-89bd-8372808da8cb';
const _other = '76803c25-3a2b-41cf-94e7-7df33c681018';
const _flag = 'inbox_row_position_v1';

Map<String, dynamic> _row(
  String id, {
  required int unread,
  String seq = '5',
  required String preview,
}) => {
  ...activityRow('channel', unread: unread, seq: seq),
  'channelId': id,
  'channelName': id == _target ? 'Target conversation' : 'Other conversation',
  'channelType': 'channel',
  'lastMessageId': '$id-$seq',
  'lastMessagePreview': preview,
  'lastMessageAt': '2026-10-10T01:00:0${id == _other ? 1 : 0}Z',
};

Map<String, Object> _message(String seq, String preview) => {
  'serverId': 'a',
  'id': '$_target-$seq',
  'channelId': _target,
  'seq': seq,
  'content': preview,
  'senderId': 'bob',
  'senderType': 'user',
  'senderName': 'Bob',
  'createdAt': '2026-10-10T01:00:02Z',
};

RootFixture _fixture() {
  final fixture = RootFixture();
  fixture.overrides['GET /announcements/active'] = (_) => {'announcements': []};
  fixture.overrides['GET /channels'] = (_) => [
    for (final id in [_target, _other])
      {
        'id': id,
        'name': id == _target ? 'Target conversation' : 'Other conversation',
        'type': 'channel',
        'serverId': 'a',
        'joined': true,
      },
  ];
  return fixture;
}

Map<String, Object> _window(List<Map<String, dynamic>> rows) => {
  'items': rows,
  'totalCount': rows.length,
  'totalUnreadCount': rows.fold<int>(
    0,
    (sum, row) => sum + (row['unreadCount'] as int),
  ),
  'hasMore': false,
};

void main() {
  for (final missing in [false, true]) {
    testWidgets(
      missing
          ? 'a missing Activity row answer falls back to the list'
          : 'flagged Activity fetches only the live conversation row',
      (t) async {
        final f = _fixture();
        SourceActivityUnreadStore.clock = t.binding.clock.now;
        addTearDown(() => SourceActivityUnreadStore.clock = DateTime.now);
        final initial = _row(_target, unread: 1, preview: 'Target original');
        final other = _row(_other, unread: 2, preview: 'Other original');
        final canonical = _row(
          _target,
          unread: 4,
          seq: '6',
          preview: 'Canonical target preview',
        );
        final requests = <String>[];
        var answeredRow = false;
        f.overrides['POST /feature-flags/evaluate'] = (_) => {
          'evaluations': [
            {'key': _flag, 'enabled': true},
          ],
        };
        f.overrides['GET /channels/inbox'] = (request) {
          final ids = request.queryParameters['ids'] as String?;
          requests.add(ids ?? 'list');
          if (ids == null) {
            return _window([other, answeredRow ? canonical : initial]);
          }
          answeredRow = true;
          return {
            'items': [if (!missing) canonical],
          };
        };
        await f.mount(t, 'light', 1440, uri: Uri.parse('/s/alpha/activity'));
        try {
          f.client.event('rooms:joined', null);
          await f.flush(t);
          expect(shown('Target original').hitTestable(), findsOneWidget);
          expect(shown('Other original').hitTestable(), findsOneWidget);

          requests.clear();
          f.client.event('message:new', _message('6', 'Live target preview'));
          await f.flush(t);
          expect(shown('Live target preview').hitTestable(), findsOneWidget);
          await t.pump(const Duration(seconds: 4));
          await f.flush(t);

          expect(requests, [_target, if (missing) 'list']);
          expect(
            shown('Canonical target preview').hitTestable(),
            findsOneWidget,
          );
          expect(shown('Other original').hitTestable(), findsOneWidget);
          expect(activityNewCount(4).hitTestable(), findsOneWidget);
          expect(f.workspace(t).activityUnread.totalUnreadCount, 6);
        } finally {
          await f.close(t);
        }
      },
    );
  }

  testWidgets('Unread revives the last read row before its window catches up', (
    t,
  ) async {
    final f = _fixture();
    final initial = _row(_target, unread: 2, preview: 'Read this conversation');
    var served = [initial];
    f.overrides['GET /channels/inbox'] = (_) => _window(served);
    await f.mount(
      t,
      'light',
      1440,
      uri: Uri.parse('/s/alpha/activity'),
      preferences: {'raft.activity.filter.a': 'unread'},
    );
    try {
      f.client.event('rooms:joined', null);
      await f.flush(t);
      expect(activityNewCount(2).hitTestable(), findsOneWidget);

      served = [];
      f.client.event('read_state:updated', {
        'serverId': 'a',
        'scopeId': _target,
        'maxReadSeq': 5,
        'readStateVersion': 2,
      });
      await f.flush(t);
      expect(activityNewCount(2).hitTestable(), findsNothing);
      expect(shown('Read this conversation').hitTestable(), findsOneWidget);

      f.client.event('message:new', _message('6', 'New unread arrival'));
      await t.pump();
      // The list grows the revived row in with its normal arrival animation.
      for (var frame = 0; frame < 3; frame++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(shown('New unread arrival').hitTestable(), findsOneWidget);
      expect(activityNewCount(1).hitTestable(), findsOneWidget);

      // The old window still omits this conversation.
      await f.flush(t);
      expect(shown('New unread arrival').hitTestable(), findsOneWidget);
      expect(activityNewCount(1).hitTestable(), findsOneWidget);
    } finally {
      await f.close(t);
    }
  });

  testWidgets('flagged Unread keeps a revived row through a targeted reread', (
    t,
  ) async {
    final f = _fixture();
    final initial = _row(_target, unread: 2, preview: 'Read this conversation');
    final canonical = _row(
      _target,
      unread: 1,
      seq: '6',
      preview: 'Canonical revived row',
    );
    final rowAnswer = Completer<Map<String, Object>>();
    final requests = <String>[];
    var read = false, caughtUp = false;
    f.overrides['POST /feature-flags/evaluate'] = (_) => {
      'evaluations': [
        {'key': _flag, 'enabled': true},
        {'key': 'inbox_read_inplace_v1', 'enabled': true},
      ],
    };
    f.overrides['POST /channels/$_target/read-all'] = (_) {
      read = true;
      return {'maxReadSeq': 5, 'readStateVersion': 2};
    };
    f.overrides['GET /channels/inbox'] = (request) {
      final ids = request.queryParameters['ids'] as String?;
      requests.add(ids ?? '${request.queryParameters['filter']}');
      if (ids != null) return rowAnswer.future;
      return _window(
        caughtUp
            ? [canonical]
            : read
            ? []
            : [initial],
      );
    };
    await f.mount(
      t,
      'light',
      1440,
      uri: Uri.parse('/s/alpha/activity'),
      preferences: {'raft.activity.filter.a': 'unread'},
    );
    try {
      f.client.event('rooms:joined', null);
      await f.flush(t);
      await t.tapAt(
        t.getCenter(shown('Read this conversation').hitTestable()),
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await f.flush(t);
      await t.tap(find.byKey(const ValueKey('activity-menu-toggle-read')));
      await f.flush(t);
      expect(read, isTrue);
      expect(activityNewCount(2).hitTestable(), findsNothing);
      expect(shown('Read this conversation').hitTestable(), findsOneWidget);

      requests.clear();
      f.client.event('message:new', _message('6', 'New unread arrival'));
      await f.flush(t);
      expect(requests, ['unread']);
      expect(shown('New unread arrival').hitTestable(), findsOneWidget);
      expect(activityNewCount(1).hitTestable(), findsOneWidget);

      await t.pump(const Duration(milliseconds: 1500));
      await f.flush(t);
      expect(requests, ['unread', _target]);
      expect(shown('New unread arrival').hitTestable(), findsOneWidget);

      f.client.event('sync:resume:response', {'messages': []});
      await f.flush(t);
      expect(requests, ['unread', _target, 'unread']);
      expect(shown('New unread arrival').hitTestable(), findsOneWidget);

      caughtUp = true;
      rowAnswer.complete({
        'items': [canonical],
      });
      await f.flush(t);
      expect(requests, ['unread', _target, 'unread', 'unread']);
      expect(shown('Canonical revived row').hitTestable(), findsOneWidget);
      expect(activityNewCount(1).hitTestable(), findsOneWidget);
    } finally {
      if (!rowAnswer.isCompleted)
        rowAnswer.complete({
          'items': [canonical],
        });
      await f.close(t);
    }
  });

  for (final inFlight in [false, true]) {
    testWidgets(
      'reattaching Activity pays for a ${inFlight ? 'started' : 'scheduled'} row reread',
      (t) async {
        final answer = Completer<Map<String, Object>>();
        final requests = <String>[];
        final initial = _row(_target, unread: 2, preview: 'Original activity');
        final canonical = _row(
          _target,
          unread: 4,
          seq: '6',
          preview: 'Canonical activity',
        );
        var listed = initial;
        SharedPreferences.setMockInitialValues({});
        addTearDown(DevicePreferences.reset);
        SourceActivityUnreadStore.clock = t.binding.clock.now;
        addTearDown(() => SourceActivityUnreadStore.clock = DateTime.now);
        final (w, client) = (await t.runAsync(() async {
          await DevicePreferences.load();
          final adapter = RootAdapter();
          adapter.routes['POST /auth/login'] = (_) => {
            'accessToken': 'fixture-only',
            'refreshToken': 'fixture-only',
            'user': {'id': 'alice'},
          };
          adapter.routes['GET /channels/inbox'] = (request) {
            final ids = request.queryParameters['ids'] as String?;
            requests.add(ids ?? 'list');
            return ids == null ? _window([listed]) : answer.future;
          };
          final client = RootClient(
            'https://fixture.invalid',
            MemorySessionStore(),
            'linux',
            adapter,
          );
          await client.login('fixture', 'fixture');
          client.selectServer('a');
          FeatureFlagMemory.write(
            [client.origin, 'alice', 'a', 'owner'],
            {_flag: true},
          );
          final workspace = WorkspaceController(client)
            ..server = RaftRecord({'id': 'a', 'slug': 'alpha', 'role': 'owner'})
            ..channels = [
              RaftChannel({'id': _target, 'type': 'channel', 'joined': true}),
            ];
          await workspace.activityUnread.refresh();
          return (workspace, client);
        }))!;
        final store = w.activityUnread;
        void watch() {}
        Future<void> settleTransport() async {
          for (var turn = 0; turn < 6; turn++) {
            await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 2)),
            );
            await t.pump();
          }
        }

        store.addListener(watch);
        try {
          expect(requests, ['list']);
          client.event('message:new', _message('6', 'Live activity'));
          await settleTransport();
          expect(
            store.acceptedRows.single['lastMessagePreview'],
            'Live activity',
          );
          if (inFlight) {
            await t.pump(const Duration(milliseconds: 1500));
            await settleTransport();
          }
          expect(requests, ['list', if (inFlight) _target]);

          store.removeListener(watch);
          await t.pump(const Duration(seconds: 2));
          await settleTransport();
          expect(requests, ['list', if (inFlight) _target]);
          answer.complete({
            'items': [
              {...canonical, 'lastMessagePreview': 'Old watcher answer'},
            ],
          });
          await settleTransport();
          expect(
            store.acceptedRows.single['lastMessagePreview'],
            'Live activity',
          );

          listed = canonical;
          store.addListener(watch);
          await settleTransport();
          expect(requests, ['list', if (inFlight) _target, 'list']);
          expect(
            store.acceptedRows.single['lastMessagePreview'],
            'Canonical activity',
          );
        } finally {
          if (!answer.isCompleted)
            answer.complete({
              'items': [canonical],
            });
          w.dispose();
          await t.pump();
        }
      },
    );
  }
}
