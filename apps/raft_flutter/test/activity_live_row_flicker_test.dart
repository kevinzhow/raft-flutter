import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'activity_incremental_refresh_test.dart' show channelRow, shown;
import 'activity_open_clears_new_test.dart' show activityRow;
import 'app_global_server_selector_test.dart' show RootFixture;
import 'support/activity_row_actions.dart' show activityNewCount;

const _preview = 'New activity preview';
const _original = 'Original activity preview';
const _channel = 'ca';
const _name = 'Flickering conversation';

void main() {
  for (final filter in ['all', 'unread']) {
    testWidgets('Activity $filter keeps a live row over an older inbox page', (
      t,
    ) async {
      final target = {
        ...activityRow('channel', unread: 1),
        'channelId': _channel,
        'channelName': _name,
        'channelType': 'channel',
        'lastMessageId': 'ca-5',
        'lastMessagePreview': _original,
      };
      final controls = [
        for (var n = 0; n < 56; n++) channelRow(n, unread: n == 0 ? 1 : 0),
      ];
      final fresh = {
        ...activityRow('channel', seq: '6', unread: 2),
        'channelId': _channel,
        'channelName': _name,
        'channelType': 'channel',
        'lastMessageId': 'ca-6',
        'lastMessagePreview': _preview,
        'lastMessageAt': '2026-10-10T01:00:01Z',
      };
      final f = RootFixture();
      Map<String, Object> message(int seq) => {
        'id': 'ca-$seq',
        'channelId': _channel,
        'seq': '$seq',
        'content': seq == 6 ? _preview : _original,
        'senderId': 'bob',
        'senderType': 'user',
        'senderName': 'Bob',
        'createdAt': '2026-10-10T01:00:0${seq - 5}Z',
      };
      var liveDelivered = false;
      const channel = {
        'id': _channel,
        'name': _name,
        'type': 'channel',
        'serverId': 'a',
        'joined': true,
      };
      f.overrides['GET /channels/$_channel'] = (_) => channel;
      f.overrides['GET /messages/channel/$_channel'] = (_) => {
        'messages': [message(5), if (liveDelivered) message(6)],
        'hasMore': false,
      };
      f.overrides['GET /messages/sync'] = (request) {
        final since =
            int.tryParse('${request.queryParameters['since_seq']}') ?? 0;
        return [
          if (request.queryParameters['channel_id'] == _channel) ...[
            if (since < 5) message(5),
            if (since < 6 && liveDelivered) message(6),
          ],
        ];
      };
      final oldRead = Completer<void>();
      final oldResponse = Completer<Map<String, Object>>();
      final newResponse = Completer<Map<String, Object>>();
      var intercept = false, limit = 0;
      var servedRows = [target, ...controls.take(29)];
      final newRead = Completer<void>();
      Map<String, Object> window(
        List<Map<String, dynamic>> rows,
        String choice,
        int cap,
      ) {
        final listed = choice == 'unread'
            ? rows.where((row) => (row['unreadCount'] as int) > 0).toList()
            : rows;
        return {
          'items': listed.take(cap).toList(),
          'totalCount': listed.length,
          'totalUnreadCount': rows.fold<int>(
            0,
            (count, row) => count + (row['unreadCount'] as int),
          ),
          'hasMore': listed.length > cap,
        };
      }

      f.overrides['GET /announcements/active'] = (_) => {'announcements': []};
      f.overrides['GET /channels/inbox'] = (request) {
        final choice = request.queryParameters['filter'] as String? ?? 'all';
        final cap = request.queryParameters['limit'] as int? ?? 30;
        if (intercept && choice == filter) {
          if (!oldRead.isCompleted) {
            limit = cap;
            oldRead.complete();
            return oldResponse.future;
          }
          if (!newRead.isCompleted) newRead.complete();
          return newResponse.future;
        }
        return window(servedRows, choice, cap);
      };

      await f.mount(
        t,
        'light',
        1440,
        uri: Uri.parse('/s/alpha/activity'),
        preferences: {'raft.activity.filter.a': filter},
      );
      final visibleFrames = <(bool row, bool preview)>[];
      Finder visible(String text) => shown(text).hitTestable();
      try {
        f.client.event('rooms:joined', null);
        await f.flush(t);
        if (filter == 'unread') {
          final refresh = f.workspace(t).refreshChannels();
          await f.flush(t);
          await refresh;
          final admitted = f
              .workspace(t)
              .activityUnreadIfBound
              ?.workspace
              .channels;
          expect(admitted?.any((c) => c.id == _channel && c.joined), isTrue);
        }
        expect(visible(_original), findsWidgets);
        expect(visible(_preview), findsNothing);

        intercept = true;
        // Hold a list read already running in Unread. All takes its normal
        // socket-triggered read, which can also see an older checkpoint.
        if (filter == 'unread') {
          f.client.event('message:updated', {
            'id': 'ca-5',
            'channelId': _channel,
          });
          await f.flush(t);
          expect(oldRead.isCompleted, isTrue);
        }
        liveDelivered = true;
        f.client.event('message:new', message(6));
        await f.flush(t);
        if (filter == 'all' && !oldRead.isCompleted) {
          await t.pump(const Duration(milliseconds: 700));
          await f.flush(t);
        }
        expect(oldRead.isCompleted, isTrue);
        if (filter == 'all') expect(limit, 30);
        expect(visible(_preview), findsWidgets);
        final shared = f.workspace(t).activityUnreadIfBound;
        final windowWithLiveRow = shared?.windowSince(0);

        f.onFrame = () => visibleFrames.add((
          visible(_name).evaluate().isNotEmpty,
          visible(_preview).evaluate().isNotEmpty,
        ));
        oldResponse.complete(window(controls, filter, limit));
        await f.flush(t);
        final windowAfterOmission = shared?.windowSince(0);
        final framesBeforeConvergence = List.of(visibleFrames);
        f.client.event('message:updated', {
          'id': 'ca-6',
          'channelId': _channel,
        });
        await f.flush(t);
        expect(newRead.isCompleted, isTrue);
        newResponse.complete(window([fresh, ...controls], filter, limit));
        await f.flush(t);
        expect(visible(_name), findsWidgets);
        expect(visible(_preview), findsWidgets);

        if (filter == 'unread') {
          // The accepted read clears unread immediately. The existing visit
          // snapshot still shows this row as read.
          expect(activityNewCount(2).hitTestable(), findsOneWidget);
          f.client.event('read_state:updated', {
            'serverId': 'a',
            'scopeId': _channel,
            'maxReadSeq': 6,
            'readStateVersion': 2,
          });
          await t.pump();
          await t.pump();
          expect(activityNewCount(2).hitTestable(), findsNothing);
          expect(visible(_name), findsWidgets);
        } else {
          // Once the server serves the live frontier, a later omission wins.
          intercept = false;
          servedRows = controls;
          f.client.event('message:updated', {
            'id': 'ca-6',
            'channelId': _channel,
          });
          await f.flush(t);
          expect(visible(_name), findsNothing);
        }
        expect(framesBeforeConvergence, hasLength(8));
        expect(framesBeforeConvergence, everyElement((true, true)));
        if (filter == 'all') {
          expect(windowWithLiveRow, isNotNull);
          expect(windowAfterOmission, windowWithLiveRow);
        }
      } finally {
        f.onFrame = null;
        if (!oldResponse.isCompleted) {
          oldResponse.complete(window([target, ...controls], filter, 30));
        }
        if (!newResponse.isCompleted) {
          newResponse.complete(window([fresh, ...controls], filter, 30));
        }
        await f.close(t);
      }
    });
  }
}
