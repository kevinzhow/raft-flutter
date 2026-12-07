import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/source_activity_unread_store.dart';

import 'activity_incremental_refresh_test.dart' show shown;
import 'activity_open_clears_new_test.dart' show activityRow;
import 'app_global_server_selector_test.dart' show RootFixture;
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
}
