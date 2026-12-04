import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/device_preferences.dart';
import 'package:raft_flutter/data/source_time_formatter.dart'
    show sourceTimeNow;
import 'package:raft_flutter/features/activity_list_view.dart';
import 'package:raft_flutter/features/task_surface.dart';
import 'package:raft_ui/raft_ui.dart'
    show RaftInboxItem, RaftInboxItemListGroup, RaftPixelAvatar;
import 'package:shared_preferences/shared_preferences.dart';

import 'app_global_server_selector_test.dart' show RootFixture;
import 'chat_focus_receipt_test.dart' show paintedMessage;
import 'message_context_transition_test.dart' show row;
import 'message_presentation_test.dart' show MessageAdapter;
import 'mounted_message_navigation_test.dart' show mountPage, pageFixture;
import 'task_content_slot_test.dart' show v2Task;

const _flag = 'to_answer_list';
const _filterButton = ValueKey('inbox-filter-button');
const _question = 'Which window?';
const _messageId = 'answer-card';

Finder get _filter => find.textContaining('To answer', findRichText: true);

void _seedActivity(MessageAdapter api, bool enabled) {
  api.routes['POST /feature-flags/evaluate'] = (request) => {
    'evaluations': [
      for (final key in request.data['keys'] as List)
        {'key': key, 'enabled': key == _flag && enabled},
    ],
  };
  api.routes['GET /channels/inbox'] = (_) => {
    'items': [],
    'totalCount': 0,
    'totalUnreadCount': 0,
    'hasMore': false,
  };
}

const _answer = {
  'messageId': _messageId,
  'kind': 'question',
  'addressee': 'you',
  'conversation': {'id': 'c1', 'type': 'channel', 'name': 'test'},
  'requester': {'type': 'user', 'id': 'bob', 'name': 'Bob'},
  'text': _question,
  'moreQuestions': 0,
  'createdAt': '2026-12-04T12:00:00Z',
  'expiresAt': null,
};

RootFixture _liveFixture(Object? Function() list) {
  final f = RootFixture();
  f.overrides['POST /feature-flags/evaluate'] = (request) => {
    'evaluations': [
      for (final key in request.data['keys'] as List)
        {'key': key, 'enabled': key == _flag},
    ],
  };
  f.overrides['GET /actions/to-answer'] = (_) => list();
  return f;
}

Future<void> _openLiveFilter(
  WidgetTester t,
  RootFixture f, {
  Future<void> Function()? beforeFilter,
}) async {
  await f.mount(t, 'light', 1440, uri: Uri.parse('/s/alpha'));
  f.client.event('rooms:joined', null);
  await f.flush(t);
  await t.tap(find.byKey(const ValueKey('rail-activity')));
  await f.flush(t);
  await beforeFilter?.call();
  await t.tap(find.byKey(_filterButton));
  await f.flush(t);
  await t.tap(_filter);
  await f.flush(t);
}

const _ended = {
  'serverId': 'a',
  'messageId': _messageId,
  'change': 'ended',
  'state': 'executed',
};
const _opened = {'serverId': 'a', 'messageId': _messageId, 'change': 'opened'};

double _answerOpacity(WidgetTester t) => t
    .widget<FadeTransition>(
      find
          .ancestor(
            of: find.text('Answered by Bob'),
            matching: find.byType(FadeTransition),
          )
          .first,
    )
    .opacity
    .value;

void main() {
  testWidgets('To answer preserves ended body and day group spacing', (
    t,
  ) async {
    final previousClock = sourceTimeNow;
    final today = DateTime.utc(2026, 6, 19, 12);
    sourceTimeNow = () => today;
    addTearDown(() => sourceTimeNow = previousClock);
    const next = 'Follow-up question';
    const yesterday = 'Yesterday’s question';
    final f = _liveFixture(
      () => {
        'count': 3,
        'items': [
          {..._answer, 'createdAt': today.toIso8601String()},
          {
            ..._answer,
            'messageId': 'next',
            'createdAt': today.toIso8601String(),
            'text': next,
          },
          {
            ..._answer,
            'messageId': 'yesterday',
            'createdAt': today
                .subtract(const Duration(days: 1))
                .toIso8601String(),
            'text': yesterday,
          },
        ],
      },
    );
    await _openLiveFilter(t, f);
    try {
      Rect rowRect(String body) => t.getRect(
        find.ancestor(
          of: find.text(body),
          matching: find.byType(RaftInboxItem),
        ),
      );
      final waiting = rowRect(_question);
      expect(find.text(yesterday).hitTestable(), findsOneWidget);

      f.client.event('to-answer:changed', {..._ended, 'byName': 'Bob'});
      await t.pump();
      await t.pump();
      final ended = rowRect('Answered by Bob');
      final nextToday = rowRect(next);
      final yesterdayHeading = t.getRect(
        find.widgetWithText(RaftInboxItemListGroup, 'Yesterday'),
      );
      expect(ended.top, waiting.top);
      expect(
        (
          endedGrowth: ended.height - waiting.height,
          sameDayGap: nextToday.top - ended.bottom,
          nextDayGap: yesterdayHeading.top - nextToday.bottom,
        ),
        (endedGrowth: 2.0, sameDayGap: 2.0, nextDayGap: 8.0),
      );
    } finally {
      await f.close(t);
    }
  });

  testWidgets('To answer shows request deadlines and scoped agent art', (
    t,
  ) async {
    final previousClock = sourceTimeNow;
    sourceTimeNow = t.binding.clock.now;
    addTearDown(() => sourceTimeNow = previousClock);
    final now = sourceTimeNow();
    final createdAt = now.subtract(const Duration(hours: 2, minutes: 10));
    final f = _liveFixture(() {
      String expiry(Duration offset) =>
          now.add(offset).toUtc().toIso8601String();
      return {
        'count': 3,
        'items': [
          {
            ..._answer,
            'kind': 'request',
            'createdAt': createdAt.toUtc().toIso8601String(),
            'requester': {'type': 'agent', 'id': 'warden', 'name': 'Warden'},
            'expiresAt': expiry(const Duration(days: 1, seconds: 8)),
          },
          {
            ..._answer,
            'messageId': 'later',
            'kind': 'request',
            'createdAt': createdAt.toUtc().toIso8601String(),
            'text': 'Later request',
            'expiresAt': expiry(const Duration(days: 30, seconds: 8)),
          },
          {
            ..._answer,
            'messageId': 'question-only',
            'text': 'A question with a deadline',
            'expiresAt': expiry(const Duration(days: 5)),
          },
        ],
      };
    });
    f.overrides['GET /agents'] = (_) => [
      {'id': 'warden', 'name': 'warden', 'avatarUrl': 'pixel:targetbot'},
    ];
    await _openLiveFilter(t, f);
    try {
      expect(find.text('Expires in 2 days'), findsOneWidget);
      expect(find.text('Expires in 30 days'), findsNothing);
      expect(find.text('Expires in 5 days'), findsNothing);
      final requester = find.ancestor(
        of: find.text('Warden'),
        matching: find.byType(RaftInboxItem),
      );
      final avatar = find.descendant(
        of: requester,
        matching: find.byType(RaftPixelAvatar),
      );
      expect(t.widget<RaftPixelAvatar>(avatar).avatarKey, 'targetbot');
      await t.pump(const Duration(seconds: 16));
      expect(find.text('Expires in 2 days'), findsNothing);
      expect(find.text('Expires in 1 day'), findsOneWidget);
      expect(find.text('Expires in 30 days'), findsOneWidget);
    } finally {
      await f.close(t);
    }
  });

  testWidgets('To answer applies ended opacity immediately in reduced motion', (
    t,
  ) async {
    final previousClock = sourceTimeNow;
    sourceTimeNow = t.binding.clock.now;
    addTearDown(() => sourceTimeNow = previousClock);
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final f = _liveFixture(
      () => {
        'count': 1,
        'items': [_answer],
      },
    );
    await _openLiveFilter(t, f);
    try {
      f.client.event('to-answer:changed', {..._ended, 'byName': 'Bob'});
      await t.pump();
      await t.pump();
      expect(_answerOpacity(t), closeTo(.55, .001));
      await t.pump(const Duration(milliseconds: 1999));
      expect(find.text('Answered by Bob'), findsOneWidget);
      await t.pump(const Duration(milliseconds: 1));
      expect(find.text('Answered by Bob'), findsNothing);
    } finally {
      await f.close(t);
    }
  });

  testWidgets(
    'To answer ends immediately and a held read cannot restore a row',
    (t) async {
      final previousClock = sourceTimeNow;
      sourceTimeNow = t.binding.clock.now;
      addTearDown(() => sourceTimeNow = previousClock);
      final other = {
        ..._answer,
        'messageId': 'other-card',
        'text': 'Next step?',
      };
      final added = {
        ..._answer,
        'messageId': 'new-card',
        'text': 'Where next?',
      };
      final held = Completer<Map<String, dynamic>>.sync();
      var reads = 0;
      final f = _liveFixture(() {
        if (++reads > 1) return held.future;
        return {
          'count': 2,
          'items': [_answer, other],
        };
      });
      await _openLiveFilter(t, f);
      try {
        expect(find.text(_question), findsOneWidget);
        f.client.event('to-answer:changed', {
          'serverId': 'a',
          'messageId': 'new-card',
          'change': 'opened',
        });
        await t.pump();
        await t.pump(const Duration(milliseconds: 500));
        await f.flush(t);
        expect(reads, 2);

        const event = {..._ended, 'byName': 'Bob'};
        f.client.event('to-answer:changed', event);
        f.client.event('to-answer:changed', event);
        // Deliver the event and paint its result without advancing the clock.
        await t.pump();
        await t.pump();
        expect(find.text('Answered by Bob'), findsOneWidget);
        expect(
          find.text('1 card waiting on you', findRichText: true),
          findsOneWidget,
        );
        expect(_answerOpacity(t), closeTo(1, .001));
        await t.pump(const Duration(milliseconds: 350));
        expect(_answerOpacity(t), inExclusiveRange(.55, 1));
        await t.pump(const Duration(milliseconds: 350));
        expect(_answerOpacity(t), closeTo(.55, .001));
        await t.pump(const Duration(milliseconds: 1299));
        expect(find.text('Answered by Bob'), findsOneWidget);
        await t.pump(const Duration(milliseconds: 1));
        expect(find.text('Answered by Bob'), findsNothing);

        held.complete({
          'count': 3,
          'items': [_answer, other, added],
        });
        await f.flush(t);
        expect(find.text(_question), findsNothing);
        expect(find.text('Where next?'), findsOneWidget);
        expect(
          find.text('2 cards waiting on you', findRichText: true),
          findsOneWidget,
        );
        expect(reads, 2);
      } finally {
        if (!held.isCompleted) held.complete({'count': 0, 'items': []});
        await f.close(t);
      }
    },
  );

  testWidgets('To answer ends at its deadline without a socket event', (
    t,
  ) async {
    final previousClock = sourceTimeNow;
    sourceTimeNow = t.binding.clock.now;
    addTearDown(() => sourceTimeNow = previousClock);
    final deadline = sourceTimeNow().add(const Duration(seconds: 10));
    var reads = 0;
    final f = _liveFixture(() {
      reads++;
      return {
        'count': 1,
        'items': [
          {..._answer, 'expiresAt': deadline.toUtc().toIso8601String()},
        ],
      };
    });
    await _openLiveFilter(t, f);
    try {
      await t.pump(
        deadline.difference(sourceTimeNow()) - const Duration(milliseconds: 1),
      );
      expect(find.text(_question), findsOneWidget);
      await t.pump(const Duration(milliseconds: 1));
      expect(find.text('Expired'), findsOneWidget);
      expect(
        find.text('0 cards waiting on you', findRichText: true),
        findsOneWidget,
      );
      await t.pump(const Duration(milliseconds: 1999));
      expect(find.text('Expired'), findsOneWidget);
      await t.pump(const Duration(milliseconds: 1));
      expect(find.text('No cards are waiting on you'), findsOneWidget);
      expect(reads, 1);
    } finally {
      await f.close(t);
    }
  });

  for (final type in ['thread', 'task', 'dm']) {
    testWidgets(
      'To answer opens the $type in its source route and Back returns',
      (t) async {
        final thread = type == 'thread';
        final direct = type == 'dm';
        final channel = switch (type) {
          'thread' => 'thread-1',
          'task' => 'task-conv',
          _ => 'dm-1',
        };
        final parent = direct ? channel : 'ca';
        final route = direct ? 'dm' : 'channel';
        const parentMessage = 'thread-parent';
        final parentRecord = {
          'id': parent,
          'name': 'general-a',
          'type': route,
          'serverId': 'a',
          'joined': true,
        };
        final f = _liveFixture(
          () => {
            'count': 1,
            'items': [
              {
                ..._answer,
                'conversation': {
                  'id': channel,
                  'type': type,
                  'name': 'Discussion',
                  if (!direct) 'parent': parentRecord,
                  if (thread) 'parentMessageId': parentMessage,
                },
              },
            ],
          },
        );
        final task = {
          ...v2Task,
          'channelId': parent,
          'conversationReplyCount': 2,
        };
        final sourceIdentity = {
          'id': channel,
          'type': type,
          'serverId': 'a',
          'parentChannelId': parent,
          if (thread) 'parentMessageId': parentMessage else 'taskId': 'task-1',
        };
        Completer<Object?>? heldTaskIdentity;
        f.overrides.addAll({
          'GET /announcements/active': (_) => {'announcements': []},
          'GET /channels/$parent': (_) => parentRecord,
          if (direct)
            'GET /channels/dm': (_) => [parentRecord]
          else
            'GET /channels/$channel': (_) =>
                heldTaskIdentity?.future ?? sourceIdentity,
          if (thread) ...{
            'GET /channels/$parent/threads/$parentMessage': (_) => {
              'threadChannelId': channel,
            },
            'GET /messages/context/$parentMessage': (_) => {
              'messages': [row(parentMessage, parent, 1)],
            },
          } else if (!direct) ...{
            'GET /channels/inbox': (_) => {
              'items': [
                {
                  'kind': 'task',
                  'threadChannelId': channel,
                  'parentChannelId': parent,
                  'parentChannelName': 'general-a',
                  'parentChannelType': 'channel',
                  'taskId': 'task-1',
                  'taskTitle': task['title'],
                  'taskNumber': 8,
                  'taskStatus': 'todo',
                  'latestActivityPreview': 'An earlier task reply',
                  'unreadCount': 0,
                },
              ],
              'totalCount': 1,
              'totalUnreadCount': 0,
              'hasMore': false,
            },
            'GET /tasks/channel/$parent': (_) => {
              'tasks': [task],
            },
            'GET /tasks/channel/$parent/number/8': (_) => {'task': task},
            'GET /tasks/task-1/history': (_) => {'events': []},
          },
          'GET /messages/channel/$channel': (_) => {
            'messages': [row('latest', channel, 2)],
            'hasMore': false,
          },
          // The carrier is absent from the latest page. Opening only the
          // conversation cannot satisfy the focus assertion.
          'GET /messages/context/$_messageId': (_) => {
            'messages': [row(_messageId, channel, 1)],
            'targetMessageId': _messageId,
            'hasOlder': false,
            'hasNewer': true,
          },
          'POST /channels/$channel/read': (_) => {'maxReadSeq': 1},
        });
        await _openLiveFilter(
          t,
          f,
          beforeFilter: type == 'task'
              ? () async {
                  final preview = find.byKey(
                    ValueKey('activity-thread-$channel'),
                  );
                  expect(preview.hitTestable(), findsOneWidget);
                  await t.tap(preview);
                  await f.flush(t);
                  expect(find.byType(SourceTaskSurface), findsOneWidget);
                }
              : null,
        );
        try {
          final workspace = f.workspace(t);
          final activity = workspace.location.uri;
          expect(activity.path, '/s/alpha/activity');
          expect(
            workspace.location.query('open'),
            type == 'task' ? 'task:task-1' : null,
          );
          final previousIndex = workspace.navigation.index;
          expect(paintedMessage(t, _messageId), isNull);
          if (type == 'task') heldTaskIdentity = Completer<Object?>();
          await t.tap(find.text(_question).hitTestable());
          await f.flush(t);
          if (heldTaskIdentity case final pending?) {
            expect(workspace.location.uri, activity);
            final listReads = f.adapter.calls.where(
              (request) => request.path == '/actions/to-answer',
            );
            final beforeRefresh = listReads.length;
            f.client.event('to-answer:changed', {
              ..._opened,
              'messageId': 'unrelated-card',
            });
            await t.pump(const Duration(milliseconds: 650));
            await f.flush(t);
            expect(listReads, hasLength(beforeRefresh + 1));
            expect(find.text(_question).hitTestable(), findsOneWidget);
            pending.complete(sourceIdentity);
            await f.flush(t);
          }

          final requested = f.adapter.calls.map((r) => '${r.method} ${r.uri}');
          expect(workspace.location.uri.path, '/s/alpha/$route/$parent');
          expect(workspace.location.content, isNull);
          expect(workspace.channel?.id, parent);
          expect(workspace.navigation.index, previousIndex + 1);
          if (direct) {
            expect(workspace.location.messageId, _messageId);
          } else if (thread) {
            expect(workspace.location.thread?.channelId, parent);
            expect(workspace.location.thread?.itemId, parentMessage);
            expect(workspace.location.threadFocusedMessageId, _messageId);
            expect(workspace.threadChannelId, channel);
            expect(workspace.messageDomain.threadParentChannelId, parent);
            expect(
              workspace.messageDomain.threadParentMessageId,
              parentMessage,
            );
          } else {
            final taskSurface = find.byType(SourceTaskSurface);
            expect(taskSurface, findsOneWidget, reason: '$requested');
            expect(
              t.widget<SourceTaskSurface>(taskSurface).owner.task['id'],
              'task-1',
            );
            expect(workspace.location.task?.channelId, parent);
            expect(workspace.location.task?.itemId, 'task:task-1');
            expect(workspace.location.taskFocusedConversationId, channel);
            expect(workspace.location.taskFocusedMessageId, _messageId);
            final lookup = f.adapter.calls.firstWhere(
              (request) => request.path == '/channels/$channel',
            );
            expect(lookup.headers['X-Server-Id'], 'a');
          }
          expect(
            f.adapter.calls.where(
              (request) =>
                  request.path == '/messages/context/$_messageId' &&
                  request.queryParameters['channelId'] == channel,
            ),
            isNotEmpty,
            reason: '$requested',
          );
          expect(
            paintedMessage(t, _messageId),
            isNotNull,
            reason: '$requested',
          );

          if (type == 'task') {
            // The desktop task overlay handles platform Back while it covers
            // the workspace's history controls.
            expect(await t.binding.handlePopRoute(), isTrue);
          } else {
            final back = find
                .byKey(const ValueKey('topbar-back'))
                .hitTestable();
            expect(back, findsOneWidget);
            await t.tap(back);
          }
          await f.flush(t);
          expect(f.workspace(t).location.uri, activity);
          expect(find.text(_question).hitTestable(), findsOneWidget);
          expect(paintedMessage(t, _messageId), isNull);
          expect(
            find.byType(SourceTaskSurface),
            type == 'task' ? findsOneWidget : findsNothing,
          );
        } finally {
          await f.close(t);
        }
      },
      variant: TargetPlatformVariant({TargetPlatform.linux}),
    );
  }

  testWidgets('open To answer rereads after a new card and a room rejoin', (
    t,
  ) async {
    var visible = false;
    var reads = 0;
    final f = _liveFixture(() {
      reads++;
      return {
        'count': visible ? 1 : 0,
        'items': [if (visible) _answer],
      };
    });
    await _openLiveFilter(t, f);
    try {
      expect(f.workspace(t).activityUnreadIfBound, isNotNull);
      expect(find.text('No cards are waiting on you'), findsOneWidget);
      final initialReads = reads;
      f.client.event('to-answer:changed', {..._opened, 'serverId': 'b'});
      f.client.event('to-answer:changed', {
        'serverId': 'a',
        'change': 'opened',
      });
      await t.pump(const Duration(milliseconds: 600));
      await f.flush(t);
      expect(reads, initialReads);

      visible = true;
      f.client.event('to-answer:changed', _opened);
      f.client.event('to-answer:changed', _opened);
      await t.pump();
      await t.pump(const Duration(milliseconds: 499));
      expect(find.text(_question), findsNothing);
      expect(reads, initialReads);
      await t.pump(const Duration(milliseconds: 1));
      await f.flush(t);
      expect(find.text(_question), findsOneWidget);
      expect(reads, initialReads + 1);

      f.client.event('disconnected', null);
      visible = false;
      f.client.event('connected', null);
      await t.pump(const Duration(milliseconds: 600));
      await f.flush(t);
      expect(find.text(_question), findsOneWidget);
      final beforeRejoin = reads;
      f.client.event('rooms:joined', null);
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      await f.flush(t);
      expect(find.text('No cards are waiting on you'), findsOneWidget);
      expect(reads, beforeRejoin + 1);
    } finally {
      await f.close(t);
    }
  });

  testWidgets('a live To answer read cannot return a card from the old role', (
    t,
  ) async {
    final held = Completer<Map<String, dynamic>>.sync();
    var holdRefresh = false, oldRoleRequested = false;
    var allowed = true;
    final f = _liveFixture(() {
      if (holdRefresh) {
        oldRoleRequested = true;
        return held.future;
      }
      return {
        'count': allowed ? 1 : 0,
        'items': [if (allowed) _answer],
      };
    });
    await _openLiveFilter(t, f);
    try {
      expect(find.text(_question), findsOneWidget);
      holdRefresh = true;
      f.client.event('to-answer:changed', _opened);
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      await f.flush(t);
      expect(oldRoleRequested, isTrue);

      final w = f.workspace(t);
      holdRefresh = false;
      allowed = false;
      w.server = RaftRecord({...w.server!.json, 'role': 'member'});
      w.notifyListeners();
      await f.flush(t);
      expect(find.text('No cards are waiting on you'), findsOneWidget);
      held.complete({
        'count': 1,
        'items': [_answer],
      });
      await f.flush(t);
      expect(find.text('No cards are waiting on you'), findsOneWidget);
      expect(find.text(_question), findsNothing);
    } finally {
      if (!held.isCompleted) held.complete({'count': 0, 'items': []});
      await f.close(t);
    }
  });

  for (final enabled in [false, true]) {
    testWidgets(
      'mounted Activity offers To answer only with the flag $enabled',
      (t) async {
        final (w, api) = await pageFixture(t);
        _seedActivity(api, enabled);
        final waiting = Completer<Map<String, dynamic>>.sync();
        api.routes['GET /actions/to-answer'] = (_) => waiting.future;
        final message = row(_messageId, 'c1', 1);
        api.routes['GET /channels/c1'] = (_) => w.channels.first.json;
        api.routes['GET /messages/channel/c1'] = (_) => {
          'messages': [message],
        };
        api.routes['GET /messages/context/$_messageId'] = (_) => {
          'messages': [message],
        };

        await mountPage(t, w, false);
        addTearDown(() async {
          if (!waiting.isCompleted) waiting.complete({'count': 0, 'items': []});
          await t.pumpWidget(const SizedBox());
          await t.pump();
        });
        expect(
          api.calls.where(
            (request) =>
                request.path == '/feature-flags/evaluate' &&
                (request.data['keys'] as List).contains(_flag),
          ),
          isEmpty,
        );
        await t.tap(find.byKey(const ValueKey('rail-activity')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(_filterButton));
        await t.pumpAndSettle();
        final requests = api.calls.where((c) => c.path == '/actions/to-answer');
        if (!enabled) {
          expect(_filter, findsNothing);
          expect(requests, isEmpty);
          return;
        }
        expect(_filter, findsOneWidget);
        expect(requests.single.headers['X-Server-Id'], 's1');
        expect(requests.single.headers['Authorization'], 'Bearer fixture-only');
        await t.tap(_filter);
        await t.pump(const Duration(milliseconds: 250));
        expect(find.byType(ActivityInboxLoadingList), findsOneWidget);

        waiting.complete({
          'items': [_answer],
          'count': 1,
        });
        await t.pumpAndSettle();
        expect(
          find.text('1 card waiting on you', findRichText: true),
          findsOneWidget,
        );
        await t.tap(find.text(_question));
        await t.pumpAndSettle();
        expect(paintedMessage(t, _messageId), isNotNull);
      },
    );
  }

  testWidgets(
    'phone Activity retries a To answer failure into its empty state',
    (t) async {
      final (w, api) = await pageFixture(t);
      _seedActivity(api, true);
      w.section = 'activity';
      api.routes['GET /actions/to-answer'] = (_) =>
          (503, {'error': 'Try again'});
      await mountPage(t, w, false, width: 390);
      await t.tap(find.byKey(_filterButton));
      await t.pumpAndSettle();
      await t.tap(_filter);
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('to-answer-load-failed')),
        findsOneWidget,
      );
      api.routes['GET /actions/to-answer'] = (_) => {'count': 0, 'items': []};
      await t.tap(find.text('Retry'));
      await t.pumpAndSettle();
      expect(find.text('No cards are waiting on you'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('inbox-filter-clear')));
      await t.pumpAndSettle();
      expect(find.text('No conversations'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets('a late To answer response cannot cross a role change', (
    t,
  ) async {
    final (w, api) = await pageFixture(t);
    DevicePreferences.adopt(await SharedPreferences.getInstance());
    addTearDown(DevicePreferences.reset);
    _seedActivity(api, true);
    w.section = 'activity';
    final pending = Completer<Map<String, dynamic>>.sync();
    api.routes['GET /actions/to-answer'] = (_) => pending.future;
    await mountPage(t, w, false);
    addTearDown(() async {
      if (!pending.isCompleted) pending.complete({'count': 0, 'items': []});
      await t.pumpWidget(const SizedBox());
      await t.pump();
    });
    await t.tap(find.byKey(_filterButton));
    await t.pumpAndSettle();
    await t.tap(_filter);
    await t.pump();
    api.routes['GET /actions/to-answer'] = (_) => {'count': 0, 'items': []};
    w.server = RaftRecord({...w.server!.json, 'role': 'member'});
    w.notifyListeners();
    await t.pumpAndSettle();
    expect(find.text('No cards are waiting on you'), findsOneWidget);
    pending.complete({
      'count': 1,
      'items': [_answer],
    });
    await t.pumpAndSettle();
    expect(find.text('No cards are waiting on you'), findsOneWidget);
    expect(find.text(_question), findsNothing);
  });
}
