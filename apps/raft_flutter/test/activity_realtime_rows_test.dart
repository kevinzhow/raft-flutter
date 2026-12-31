import 'dart:async';

import 'package:flutter/foundation.dart' show ValueKey;
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/device_preferences.dart';
import 'package:raft_flutter/data/source_activity_unread_store.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/activity_card_row.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'activity_incremental_refresh_test.dart' show shown;
import 'activity_open_clears_new_test.dart' show activityRow;
import 'app_global_server_selector_test.dart' show RootFixture;
import 'support/activity_row_actions.dart' show activityNewCount;

const _target = 'b40d6509-a3d1-47e1-89bd-8372808da8cb';
const _other = '76803c25-3a2b-41cf-94e7-7df33c681018';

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

void _remoteDone(RootFixture fixture, String? position, {bool? done}) {
  fixture.client.event('activity_done:updated', {
    'serverId': 'a',
    'rowKind': 'channel',
    'rowId': _target,
    'done': done ?? (position != null),
    'position': position,
  });
}

class _RowRereadClient extends RaftClient {
  _RowRereadClient(this.readInbox)
    : super(
        origin: 'https://fixture.invalid',
        sessionStore: MemorySessionStore(),
      ) {
    user = RaftRecord({'id': 'alice'});
    selectServer('a');
  }

  final Map<String, Object> Function(String? ids) readInbox;
  final ingress = StreamController<RaftEvent>.broadcast(sync: true);

  @override
  bool get signedIn => true;

  @override
  Stream<RaftEvent> get events => ingress.stream;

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
    expectSync((method, path), ('GET', '/channels/inbox'));
    return readInbox(query?['ids'] as String?);
  }

  @override
  Future<void> dispose() async {
    await ingress.close();
    await super.dispose();
  }
}

void main() {
  testWidgets('Undo without a prior local Done inserts an unlisted row', (
    t,
  ) async {
    final f = _fixture();
    final restored = _row(_target, unread: 3, preview: 'Previously absent');
    final other = _row(_other, unread: 2, preview: 'Other conversation');
    final requests = <String>[];
    f.overrides['GET /channels/inbox'] = (request) {
      final ids = request.queryParameters['ids'] as String?;
      requests.add(ids ?? 'list');
      return ids == null
          ? _window([other])
          : {
              'items': [restored],
            };
    };
    await f.mount(t, 'light', 1440, uri: Uri.parse('/s/alpha/activity'));
    try {
      f.client.event('rooms:joined', null);
      await f.flush(t);
      requests.clear();
      _remoteDone(f, null);
      await t.pump(const Duration(seconds: 2));
      await f.flush(t);
      expect(requests, [_target]);
      expect(shown('Previously absent'), findsOneWidget);
      expect(f.workspace(t).activityUnread.totalUnreadCount, 5);
    } finally {
      await f.close(t);
    }
  });

  for (final (inFlight, laggingList) in [
    (false, true),
    (true, true),
    (true, false),
  ]) {
    testWidgets(
      laggingList
          ? 'repeated remote Done fences a stale list during ${inFlight ? 'in-flight' : 'queued'} Undo'
          : 'repeated remote Done fences the earlier Undo response',
      (t) async {
        final f = _fixture();
        final initial = _row(_target, unread: 1, preview: 'Target before Done');
        final lagging = _row(
          _target,
          unread: 3,
          seq: '6',
          preview: 'Covered stale target',
        );
        final restored = {...lagging, 'lastMessagePreview': 'Restored target'};
        final other = _row(_other, unread: 2, preview: 'Other conversation');
        final requests = <String>[];
        final firstRead = Completer<Map<String, Object>>();
        var serveLagging = false;
        f.overrides['GET /channels/inbox'] = (request) {
          final ids = request.queryParameters['ids'] as String?;
          requests.add(ids ?? 'list');
          if (ids == null) {
            return _window([other, serveLagging ? lagging : initial]);
          }
          if (inFlight && requests.where((id) => id == _target).length == 1) {
            return firstRead.future;
          }
          return {
            'items': [restored],
          };
        };
        await f.mount(t, 'light', 1440, uri: Uri.parse('/s/alpha/activity'));
        try {
          f.client.event('rooms:joined', null);
          await f.flush(t);
          final store = f.workspace(t).activityUnread;
          expect(shown('Target before Done').hitTestable(), findsOneWidget);
          _remoteDone(f, '5');
          await f.flush(t);
          expect(store.totalUnreadCount, 2);
          requests.clear();

          _remoteDone(f, null);
          await f.flush(t);
          if (inFlight) {
            await t.pump(const Duration(seconds: 2));
            await f.flush(t);
          }
          expect(requests, [if (inFlight) _target]);

          _remoteDone(f, '6');
          await f.flush(t);
          if (laggingList) {
            serveLagging = true;
            final refresh = store.refresh();
            await f.flush(t);
            await refresh;
            expect(shown('Covered stale target').hitTestable(), findsNothing);
            expect(store.totalUnreadCount, 2);
          }

          _remoteDone(f, null);
          await f.flush(t);
          firstRead.complete({
            'items': [lagging],
          });
          await f.flush(t);
          expect(shown('Covered stale target').hitTestable(), findsNothing);
          await t.pump(const Duration(seconds: 2));
          await f.flush(t);
          expect(requests, [
            if (inFlight) _target,
            if (laggingList) 'list',
            _target,
          ]);
          expect(shown('Restored target').hitTestable(), findsOneWidget);
          expect(store.totalUnreadCount, 5);
        } finally {
          if (!firstRead.isCompleted) firstRead.complete({'items': <Object>[]});
          await f.close(t);
        }
      },
    );
  }

  testWidgets(
    'remote Undo restores one conversation in a complete mixed page',
    (t) async {
      final f = _fixture();
      final initial = _row(_target, unread: 1, preview: 'Mixed target');
      final restored = _row(
        _target,
        unread: 3,
        seq: '6',
        preview: 'Restored mixed target',
      );
      final other = _row(_other, unread: 2, preview: 'Other conversation');
      final artifact = {
        'kind': 'object',
        'objectKind': 'artifact',
        'objectId': 'art1',
        'summary': {'title': 'Artifact activity', 'kind': 'html'},
        'lastActivityAt': '2026-10-10T01:00:02Z',
        'unreadCount': 1,
        'hasMention': true,
        'doneFrontierSeq': '9',
      };
      final requests = <String>[];
      f.overrides['GET /channels/inbox'] = (request) {
        final ids = request.queryParameters['ids'] as String?;
        requests.add(ids ?? 'list');
        if (ids != null) {
          return {
            'items': [restored],
          };
        }
        return {
          'items': [artifact, other, initial],
          'totalCount': 2,
          'allCount': 2,
          'totalUnreadCount': 3,
          'activeUnreadCount': 3,
          'hasMore': false,
          'objectCount': 1,
          'objectUnreadCount': 1,
          'objectMentionUnreadCount': 1,
          'groups': [
            for (final row in [other, initial])
              {
                'channelId': row['channelId'],
                'channelName': row['channelName'],
                'channelType': row['channelType'],
                'lastActivityAt': row['lastMessageAt'],
                'count': 1,
              },
          ],
        };
      };
      await f.mount(t, 'light', 1440, uri: Uri.parse('/s/alpha/activity'));
      try {
        f.client.event('rooms:joined', null);
        await f.flush(t);
        final store = f.workspace(t).activityUnread;
        expect(shown('Mixed target').hitTestable(), findsOneWidget);
        _remoteDone(f, '5');
        await f.flush(t);
        expect(store.totalUnreadCount, 3);
        requests.clear();

        _remoteDone(f, null);
        await f.flush(t);
        await t.pump(const Duration(seconds: 2));
        await f.flush(t);

        expect(requests, [_target]);
        expect(shown('Restored mixed target').hitTestable(), findsOneWidget);
        expect(
          store.acceptedRows.map((row) => row['channelId'] ?? row['objectId']),
          ['art1', _other, _target],
        );
        expect(store.totalUnreadCount, 6);
        final window = store.windowSince(0)!;
        expect(window['totalCount'], 2);
        expect(window['totalUnreadCount'], 5);
        expect(window['activeUnreadCount'], 5);
        expect(window['objectCount'], 1);
        expect(window['objectUnreadCount'], 1);
        expect(window['objectMentionUnreadCount'], 1);
        expect((window['groups'] as List).map((group) => group['channelId']), [
          _other,
          _target,
        ]);
      } finally {
        await f.close(t);
      }
    },
  );

  for (final laterDone in [null, '6', '5']) {
    final covered = laterDone == '6';
    testWidgets(
      switch (laterDone) {
        '6' => 'a later remote Done discards a covered in-flight Undo row',
        '5' => 'a later remote Done keeps newer activity from the Undo answer',
        _ => 'remote Undo restores only its Activity row at its served rank',
      },
      (t) async {
        final f = _fixture();
        final original = _row(_target, unread: 1, preview: 'Target original');
        final other = _row(_other, unread: 2, preview: 'Other original');
        final returned = {
          ..._row(_target, unread: 3, seq: '6', preview: 'Restored target'),
          'lastMessageAt': '2026-10-10T01:00:02Z',
        };
        final requests = <String>[];
        final answer = Completer<Map<String, Object>>();
        f.overrides['GET /channels/inbox'] = (request) {
          final ids = request.queryParameters['ids'] as String?;
          requests.add(ids ?? 'list');
          return ids != null
              ? answer.future
              : {
                  ..._window([other, original]),
                  'activeUnreadCount': 3,
                  'allCount': 2,
                  'groups': [
                    for (final row in [other, original])
                      {
                        'channelId': row['channelId'],
                        'channelName': row['channelName'],
                        'channelType': row['channelType'],
                        'lastActivityAt': row['lastMessageAt'],
                        'count': 1,
                      },
                  ],
                };
        };
        await f.mount(t, 'light', 1440, uri: Uri.parse('/s/alpha/activity'));
        void remoteDone(String? position, {String server = 'a'}) =>
            f.client.event('activity_done:updated', {
              'serverId': server,
              'rowKind': 'channel',
              'rowId': _target,
              'done': position != null,
              'position': position,
            });

        try {
          f.client.event('rooms:joined', null);
          await f.flush(t);
          expect(shown('Target original').hitTestable(), findsOneWidget);
          remoteDone('5');
          await f.flush(t);
          expect(shown('Target original').hitTestable(), findsNothing);
          final store = f.workspace(t).activityUnread;
          expect(store.totalUnreadCount, 2);

          requests.clear();
          remoteDone(null, server: 'b');
          await t.pump(const Duration(seconds: 2));
          await f.flush(t);
          expect(requests, isEmpty);

          remoteDone(null);
          remoteDone(null);
          await f.flush(t);
          await t.pump(const Duration(seconds: 2));
          await f.flush(t);
          expect(requests, [_target]);
          if (laterDone != null) {
            remoteDone(laterDone);
            await f.flush(t);
          }
          answer.complete({
            'items': [returned],
          });
          await f.flush(t);

          expect(requests, [_target]);
          expect(
            shown('Restored target').hitTestable(),
            covered ? findsNothing : findsOneWidget,
          );
          expect(shown('Other original').hitTestable(), findsOneWidget);
          final ids = [if (!covered) _target, _other];
          expect(store.acceptedRows.map((row) => row['channelId']), ids);
          expect(store.totalUnreadCount, covered ? 2 : 5);
          final window = store.windowSince(0)!;
          expect(window['activeUnreadCount'], covered ? 2 : 5);
          expect(window['allCount'], ids.length);
          expect(
            (window['groups'] as List).map((group) => group['channelId']),
            ids,
          );
        } finally {
          if (!answer.isCompleted) answer.complete({'items': <Object>[]});
          await f.close(t);
        }
      },
    );
  }

  for (final mode in [
    'new',
    'retry',
    'behind',
    'reopen',
    'done',
    'nullQueued',
    'nullActive',
    'below',
    'counted',
    'joint',
  ]) {
    testWidgets('unlisted Activity message reconciles its row: $mode', (
      t,
    ) async {
      final f = _fixture();
      final other = _row(_other, unread: 2, preview: 'Other conversation');
      final reopen = mode == 'reopen';
      final seq = reopen ? '7' : '6';
      final pending = Completer<Map<String, Object>>();
      final incoming = {
        ..._row(_target, unread: 1, seq: seq, preview: 'New conversation'),
        if (mode != 'below') 'lastMessageAt': '2026-10-10T01:00:02Z',
        if (mode == 'joint') 'channelType': 'joint',
      };
      final requests = <String>[];
      final retry = reopen || mode == 'retry' || mode == 'behind';
      final paged = mode == 'below' || mode == 'counted' || mode == 'new';
      f.overrides['GET /channels/inbox'] = (request) {
        final ids = request.queryParameters['ids'] as String?;
        requests.add(ids ?? 'list');
        if (ids != null) {
          if (mode == 'nullActive') return pending.future;
          return {
            'items': [
              if (!retry || requests.length > 1)
                incoming
              else if (mode == 'behind' || reopen)
                {
                  ...incoming,
                  'latestActivitySeq': reopen ? '6' : '5',
                  'lastMessageId': 'old',
                  'lastMessagePreview': 'Stale preview',
                },
            ],
          };
        }
        return {
          ..._window([
            other,
            if (reopen) _row(_target, unread: 0, seq: '6', preview: 'Old'),
          ]),
          'activeUnreadCount': 2,
          'totalCount': paged ? 3 : (reopen ? 2 : 1),
          'hasMore': paged,
          'groups': [
            for (final row in [other, if (mode == 'counted') incoming])
              {
                'channelId': row['channelId'],
                'channelName': row['channelName'],
                'channelType': row['channelType'],
                'lastActivityAt': row['lastMessageAt'],
                'count': 1,
              },
          ],
        };
      };
      await f.mount(
        t,
        'light',
        1440,
        uri: Uri.parse(paged ? '/s/alpha' : '/s/alpha/activity'),
      );
      try {
        f.client.event('rooms:joined', null);
        await f.flush(t);
        final store = f.workspace(t).activityUnread;
        if (reopen) {
          _remoteDone(f, '6');
          await f.flush(t);
          expect(store.acceptedRows.single['channelId'], _other);
        }
        requests.clear();
        f.client.event('message:new', {
          ..._message(seq, 'New conversation'),
          if (mode == 'joint') 'conversationContext': {'channelType': 'joint'},
        });
        if (mode == 'done') _remoteDone(f, '6');
        if (mode == 'nullActive') {
          await t.pump(const Duration(seconds: 2));
          await f.flush(t);
          expect(requests, [_target]);
        }
        if (mode.startsWith('null')) {
          _remoteDone(f, null, done: true);
          await f.flush(t);
          pending.complete({
            'items': [incoming],
          });
        }
        await f.flush(t);
        for (var i = 0; i < 2; i++) {
          await t.pump(const Duration(seconds: 2));
          await f.flush(t);
        }
        if (mode == 'done' || mode.startsWith('null')) {
          expect(requests, [if (mode == 'nullActive') _target]);
          expect(store.acceptedRows.map((row) => row['channelId']), [_other]);
          expect(store.totalUnreadCount, 2);
        } else if (mode == 'new' || retry) {
          expect(requests, [_target, if (retry) _target]);
          expect(store.acceptedRows.take(2).map((row) => row['channelId']), [
            _target,
            _other,
          ]);
          if (!paged) {
            expect(shown('New conversation').hitTestable(), findsOneWidget);
          }
          final window = store.windowSince(0)!;
          expect(window['totalCount'], paged ? 4 : 2);
          expect(window['totalUnreadCount'], 3);
          expect(window['activeUnreadCount'], 3);
          expect((window['groups'] as List).first['channelId'], _target);
          requests.clear();
          f.client.event('message:new', _message(seq, 'New conversation'));
          await t.pump(const Duration(seconds: 2));
          await f.flush(t);
          expect(requests, isEmpty);
        } else {
          expect(requests.first, mode == 'joint' ? 'list' : _target);
          expect(requests, contains('list'));
          expect(store.acceptedRows.first['channelId'], _other);
          expect(store.totalUnreadCount, 2);
        }
      } finally {
        await f.close(t);
      }
    });
  }

  for (final missing in [false, true]) {
    testWidgets(
      missing
          ? 'a missing Activity row answer falls back to the list'
          : 'Activity fetches only the live row and applies the returned rank',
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
        f.overrides['GET /channels/inbox'] = (request) {
          final ids = request.queryParameters['ids'] as String?;
          requests.add(ids ?? 'list');
          if (ids == null) {
            return {
              ..._window([other, answeredRow ? canonical : initial]),
              'activeUnreadCount': answeredRow ? 6 : 3,
            };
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
          final store = f.workspace(t).activityUnread;
          expect(store.totalUnreadCount, 6);
          if (!missing) {
            expect(store.acceptedRows.map((r) => r['channelId']), [
              _other,
              _target,
            ]);
            expect(store.windowSince(0)!['activeUnreadCount'], 6);
          }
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

  for (final (kind, parentMuted, listedOnly) in [
    for (final kind in ['thread', 'task'])
      for (final parentMuted in [false, true]) (kind, parentMuted, false),
    ('thread', true, true),
  ]) {
    testWidgets(
      listedOnly
          ? 'Unread advances a listed thread whose muted parent serves no follow flag'
          : 'Unread revives a $kind with no follow flag and parent mute $parentMuted',
      (t) async {
        final f = _fixture();
        SourceActivityUnreadStore.clock = t.binding.clock.now;
        addTearDown(() => SourceActivityUnreadStore.clock = DateTime.now);
        final initial = {
          ...(activityRow('thread')..remove('isFollowing')),
          'kind': kind,
          'threadChannelId': _target,
          'parentChannelId': _other,
          'parentChannelName': 'Topic parent',
          'parentChannelType': 'channel',
          'latestActivityPreview': 'Read this topic',
          if (kind == 'task') ...{
            'parentMessageId': null,
            'parentMessagePreview': 'Task title',
            'taskId': 'task-1',
            'taskNumber': 1,
            'taskTitle': 'Task title',
            'taskStatus': 'todo',
          },
        };
        final requests = <String?>[];
        var served = [initial];
        f.overrides['GET /channels'] = (_) => [
          {
            'id': _other,
            'name': 'Topic parent',
            'type': 'channel',
            'serverId': 'a',
            'joined': true,
            'activityMuted': parentMuted,
          },
        ];
        f.overrides['GET /channels/inbox'] = (request) {
          requests.add(request.queryParameters['filter'] as String?);
          return _window(served);
        };
        await f.mount(
          t,
          'light',
          1440,
          uri: Uri.parse('/s/alpha/activity'),
          preferences: {'raft.activity.filter.a': 'unread'},
        );
        Map<String, dynamic> expectTopic(String preview, int unread) {
          final text = shown(preview).hitTestable();
          expect(text, findsOneWidget);
          final card = find.ancestor(
            of: text,
            matching: find.byType(ActivityCardRow),
          );
          final row = t.widget<ActivityCardRow>(card).row;
          expect(row['unreadCount'], unread);
          expect(row.containsKey('isFollowing'), isFalse);
          if (kind == 'task') {
            expect(row['conversationKind'], 'task');
            expect(row['parentMessageId'], '');
          }
          expect(
            find.descendant(
              of: card,
              matching: find.byKey(const ValueKey('conversation-card-muted')),
            ),
            parentMuted ? findsOneWidget : findsNothing,
          );
          return row;
        }

        void reply(String seq, String preview) {
          final result = {
            ..._message(seq, preview),
            'conversationContext': {
              'channelType': kind,
              'parentChannelId': _other,
              'parentChannelType': 'channel',
              if (kind == 'thread') 'parentMessageId': 'parent',
            },
          };
          if (kind == 'task') {
            f.client.event('message:new', result);
          } else {
            f.client.event('thread:updated', {
              'threadChannelId': _target,
              'parentMessageId': 'parent',
              'replyCount': int.parse(seq) - 2,
              'lastReplyAt': '2026-10-10T01:00:02Z',
              'latestReply': result,
            });
          }
        }

        try {
          f.client.event('rooms:joined', null);
          await f.flush(t);
          expectTopic('Read this topic', 2);

          if (listedOnly) {
            reply('6', 'Reply to the listed topic');
            await f.flush(t);
            expectTopic('Reply to the listed topic', 3);
            return;
          }

          served = [];
          f.client.event('read_state:updated', {
            'serverId': 'a',
            'scopeId': _target,
            'maxReadSeq': 5,
            'readStateVersion': 2,
          });
          await f.flush(t);
          final retained = expectTopic('Read this topic', 0);
          expect(
            f.workspace(t).activityUnread.canReviveUnreadRow({
              ...retained,
              'isFollowing': false,
            }),
            isFalse,
          );

          requests.clear();
          reply('6', 'First new topic reply');
          await f.flush(t);
          expect(requests, contains('unread'));
          expectTopic('First new topic reply', 1);

          reply('7', 'Second new topic reply');
          await f.flush(t);
          expectTopic('Second new topic reply', 2);
        } finally {
          await f.close(t);
        }
      },
    );
  }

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
      if (!rowAnswer.isCompleted) {
        rowAnswer.complete({
          'items': [canonical],
        });
      }
      await f.close(t);
    }
  });

  testWidgets('a newly assigned listed task rereads just its Activity row', (
    t,
  ) async {
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    SharedPreferences.setMockInitialValues({});
    addTearDown(DevicePreferences.reset);
    SourceActivityUnreadStore.clock = t.binding.clock.now;
    addTearDown(() => SourceActivityUnreadStore.clock = DateTime.now);
    await t.runAsync(DevicePreferences.load);
    final requests = <String>[];
    final visible = {
      'kind': 'thread',
      'conversationKind': 'task',
      'taskId': 'task-1',
      'taskStatus': 'todo',
      'threadChannelId': _target,
      'parentChannelId': _other,
      'parentChannelType': 'channel',
      'isFollowing': true,
      'latestActivitySeq': '5',
      'unreadCount': 0,
    };
    final waiting = {'since': '2026-12-10T01:00:00Z', 'via': 'assign'};
    final client = _RowRereadClient((ids) {
      requests.add(ids ?? 'list');
      return _window([
        ids == null ? visible : {...visible, 'waiting': waiting},
      ]);
    });
    FeatureFlagMemory.write(
      [client.origin, 'alice', 'a', 'owner'],
      {'task_waiting_on_you_v0': true},
    );
    final w = WorkspaceController(client)
      ..server = RaftRecord({'id': 'a', 'slug': 'alpha', 'role': 'owner'})
      ..channels = [
        RaftChannel({'id': _other, 'type': 'channel', 'joined': true}),
      ]
      ..loading = false
      ..section = 'chat';
    final store = w.activityUnread;
    addTearDown(() async {
      w.dispose();
      await client.dispose();
    });
    store.addListener(() {});
    await store.refresh();
    expect(store.acceptedRows.single['taskId'], 'task-1');
    client.ingress.add(
      const RaftEvent('task:updated', {
        'serverId': 'a',
        'task': {
          'id': 'task-1',
          'status': 'todo',
          'claimedByType': 'user',
          'claimedById': 'alice',
        },
      }),
    );
    await t.pump();
    await t.pump(const Duration(seconds: 2));
    expect(requests, ['list', _target]);
    final row = store.acceptedRows.single;
    expect(row['waiting'], waiting);
    expect(row['latestActivitySeq'], '5');
    expect(store.totalUnreadCount, 0);
  });

  testWidgets(
    'a task returned to waiting re-reads its row at the same claimedAt',
    (t) async {
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      SharedPreferences.setMockInitialValues({});
      addTearDown(DevicePreferences.reset);
      SourceActivityUnreadStore.clock = t.binding.clock.now;
      addTearDown(() => SourceActivityUnreadStore.clock = DateTime.now);
      await t.runAsync(DevicePreferences.load);
      final requests = <String>[];
      final waiting = {'since': '2026-12-10T01:00:00Z', 'via': 'claim'};
      final visible = {
        'kind': 'thread',
        'conversationKind': 'task',
        'taskId': 'task-1',
        'taskStatus': 'in_progress',
        'threadChannelId': _target,
        'parentChannelId': _other,
        'parentChannelType': 'channel',
        'isFollowing': true,
        'latestActivitySeq': '5',
        'unreadCount': 0,
        'waiting': waiting,
      };
      final client = _RowRereadClient((ids) {
        requests.add(ids ?? 'list');
        return _window([
          ids == null ? visible : {...visible, 'waiting': waiting},
        ]);
      });
      FeatureFlagMemory.write(
        [client.origin, 'alice', 'a', 'owner'],
        {'task_waiting_on_you_v0': true},
      );
      final w = WorkspaceController(client)
        ..server = RaftRecord({'id': 'a', 'slug': 'alpha', 'role': 'owner'})
        ..channels = [
          RaftChannel({'id': _other, 'type': 'channel', 'joined': true}),
        ]
        ..loading = false
        ..section = 'chat';
      final store = w.activityUnread;
      addTearDown(() async {
        w.dispose();
        await client.dispose();
      });
      store.addListener(() {});
      await store.refresh();
      const claimedAt = '2026-12-10T00:00:00Z';
      // The task stops waiting on Alice: the row keeps its served mark, no read.
      client.ingress.add(
        const RaftEvent('task:updated', {
          'serverId': 'a',
          'task': {
            'id': 'task-1',
            'status': 'done',
            'claimedByType': 'user',
            'claimedById': 'alice',
            'claimedAt': claimedAt,
          },
        }),
      );
      await t.pump();
      await t.pump(const Duration(seconds: 2));
      expect(requests, ['list']);
      // It waits on her again with the same claimedAt and the same row mark:
      // Web's !liveTaskWaitsOn(previous) re-reads the row.
      client.ingress.add(
        const RaftEvent('task:updated', {
          'serverId': 'a',
          'task': {
            'id': 'task-1',
            'status': 'in_progress',
            'claimedByType': 'user',
            'claimedById': 'alice',
            'claimedAt': claimedAt,
          },
        }),
      );
      await t.pump();
      await t.pump(const Duration(seconds: 2));
      expect(requests, ['list', _target]);
    },
  );

  testWidgets('reattaching Activity pays for a scheduled row reread', (
    t,
  ) async {
    final requests = <String>[];
    var listed = _row(_target, unread: 2, preview: 'Original activity');
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    SharedPreferences.setMockInitialValues({});
    addTearDown(DevicePreferences.reset);
    SourceActivityUnreadStore.clock = t.binding.clock.now;
    addTearDown(() => SourceActivityUnreadStore.clock = DateTime.now);
    await t.runAsync(DevicePreferences.load);
    final client = _RowRereadClient((ids) {
      requests.add(ids ?? 'list');
      return _window([listed]);
    });
    final w = WorkspaceController(client)
      ..server = RaftRecord({'id': 'a', 'slug': 'alpha', 'role': 'owner'})
      ..channels = [
        RaftChannel({'id': _target, 'type': 'channel', 'joined': true}),
      ]
      ..loading = false
      ..section = 'chat';
    final store = w.activityUnread;
    void watch() {}

    store.addListener(watch);
    try {
      await store.refresh();
      expect(requests, ['list']);
      expect(store.hasAcceptedWindow, isTrue);
      client.ingress.add(
        RaftEvent('message:new', _message('6', 'Live activity')),
      );
      await t.pump();
      expect(store.acceptedRows.single['lastMessagePreview'], 'Live activity');

      store.removeListener(watch);
      await t.pump(const Duration(seconds: 2));
      expect(requests, ['list']);

      listed = _row(
        _target,
        unread: 4,
        seq: '6',
        preview: 'Canonical activity',
      );
      store.addListener(watch);
      await t.pump();
      expect(requests, ['list', 'list']);
      expect(
        store.acceptedRows.single['lastMessagePreview'],
        'Canonical activity',
      );
    } finally {
      w.dispose();
      await t.pump();
    }
  });
}
