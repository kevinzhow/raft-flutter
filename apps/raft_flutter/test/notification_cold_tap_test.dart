// A notification that started the app, driven through the real app root: the
// tap waits for the workspace, and the root restores the remembered place in
// the same turn as it binds one.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/message_window_snapshot.dart';
import 'package:raft_flutter/platform/content_coordinator.dart';
import 'package:raft_flutter/platform/conversation_bubbles.dart';

import 'app_global_server_selector_test.dart' show RootCache, RootFixture;
import 'flutter_test_config.dart' show leakDebt;
import 'workspace_source_location_contract_test.dart' show LocalNotifications;

const _memory = 'raft.server-surface.https%3A%2F%2Ffixture.invalid.alice';

/// Android tells of the tap that started the app while it initializes.
class _Launched extends LocalNotifications {
  _Launched(this.payload);
  final String? payload;
  @override
  Future<void> initialize() async {
    if (payload != null) onTap!(payload!);
  }
}

String _payload(String server, {String path = 'channels/cx/messages/mx'}) =>
    jsonEncode({
      'origin': 'https://fixture.invalid',
      'principal': 'alice',
      'serverId': server,
      'uri': 'raft://v1/servers/$server/$path',
    });

const _taskComment = 'channels/cx/tasks/t1?conversationId=tc&messageId=mt';

Map<String, Object?> _channel(String id) => {
  'id': id,
  'name': 'general-$id',
  'type': 'channel',
  'serverId': 'a',
  'joined': true,
  'latestSeq': '1',
};

const _empty = 'No messages yet', _loading = 'Loading messages…';

const _message = {
  'id': 'mx',
  'channelId': 'cx',
  'seq': '1',
  'senderId': 'alice',
  'senderName': 'Alice',
  'content': 'Tapped message',
  'createdAt': '2026-10-10T00:00:00Z',
};

/// What Raft kept on the device: `cx` was open last, with [window] as its
/// messages, or none read yet.
RootCache _device({List<Map<String, Object>>? window, RootCache? on}) {
  final cache = on ?? RootCache();
  void keep(String kind, String id, Object value) =>
      cache.rows[cache.key('https://fixture.invalid', 'alice', 'a', kind, id)] =
          value;
  keep('channels', '', {
    'channels': [_channel('ca'), _channel('cx')],
    'dms': <Object>[],
  });
  keep('selection', '', 'cx');
  if (window != null) {
    keep('window', 'cx', {
      'version': 1,
      'windowKind': 'tail',
      'authority': messageWindowAuthority('owner', _channel('cx')),
      'parentChannelId': 'cx',
      'messages': window,
      'hasMore': false,
      'hasNewer': false,
      'historyLimited': false,
      'threadSummaries': <String, Object>{},
    });
  }
  return cache;
}

/// Written while the first page of `cx` was not read yet.
final _live = {..._message, 'id': 'ml', 'seq': '9', 'content': 'Live message'};

/// The device answers for the window of a conversation only when told to.
class _SlowWindow extends RootCache {
  final answer = Completer<void>();
  @override
  Future<dynamic> read(
    String origin,
    String principal,
    String server,
    String kind,
    String id,
  ) async {
    if (kind == 'window') await answer.future;
    return super.read(origin, principal, server, kind, id);
  }
}

/// The timeline states painted since the start, in any frame.
final _seen = <String>{};
void _watchTimeline(RootFixture f) {
  _seen.clear();
  f.onFrame = () => _seen.addAll([
    for (final text in [_empty, _loading])
      if (find.text(text).evaluate().isNotEmpty) text,
  ]);
}

void _pageFails(RootFixture f) =>
    f.adapter.statuses['GET /messages/channel/cx'] = 503;

int _pageReads(RootFixture f) =>
    f.adapter.calls.where((c) => c.path == '/messages/channel/cx').length;

void main() {
  // Leak debt (app root): see docs/development.md, Leak tracking.
  leakDebt(const ['LocalNotifications', '_Launched']);

  Future<RootFixture> start(
    WidgetTester t,
    String server, {
    Duration channelsTake = Duration.zero,
    Duration pageTakes = Duration.zero,
    String path = 'channels/cx/messages/mx',
    String last = '/s/alpha/channel/ca',
    Uri? link,
    double width = 412,
    bool tapped = true,
    RootCache? cache,
    void Function(RootFixture)? before,
  }) async {
    final content = NativeContentCoordinator(
      notifications: _Launched(
        tapped && link == null ? _payload(server, path: path) : null,
      ),
      links: link == null ? const Stream.empty() : Stream.value(link),
    );
    final f = RootFixture(contentOverride: content, cache: cache);
    const page = {
      'messages': [_message],
      'targetMessageId': 'mx',
      'hasMore': false,
      'hasOlder': false,
      'hasNewer': false,
    };
    f.overrides.addAll({
      'GET /channels': (_) async {
        await Future<void>.delayed(channelsTake);
        return [_channel('ca'), _channel('cx')];
      },
      'GET /channels/ca': (_) => _channel('ca'),
      'GET /channels/cx': (_) => _channel('cx'),
      'GET /messages/channel/cx': (_) async {
        await Future<void>.delayed(pageTakes);
        return page;
      },
      'GET /messages/context/mx': (_) => page,
      'POST /channels/cx/read': (_) => {},
      'GET /channels/cx/members': (_) => [],
      'GET /channels/tc': (_) => {
        'id': 'tc',
        'serverId': 'a',
        'type': 'task',
        'taskId': 't1',
        'parentChannelId': 'cx',
      },
      'GET /messages/context/mt': (_) => {
        'messages': [
          {'id': 'mt', 'channelId': 'tc', 'seq': '1'},
        ],
        'targetMessageId': 'mt',
      },
    });
    before?.call(f);
    await f.mount(
      t,
      'light',
      width,
      cachedSession: true,
      preferences: {'$_memory.last': 'alpha', '$_memory.a': last},
    );
    for (var i = 0; i < 8; i++) {
      await f.flush(t);
    }
    addTearDown(() => t.runAsync(content.dispose));
    return f;
  }

  testWidgets('the tapped message opens, not the place Raft was left at', (
    t,
  ) async {
    final f = await start(t, 'a');
    final w = f.workspace(t);
    expect(w.location.entityId, 'cx');
    expect(w.location.messageId, 'mx');
    expect(find.text('Tapped message'), findsOneWidget);
    expect(find.text('Accepted a'), findsNothing);
    // The place it replaced was never visited: Back is the server home.
    await t.binding.handlePopRoute();
    await f.flush(t);
    expect(w.location.toString(), '/s/alpha');
    await f.close(t);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  // The last place may name a message (`?msg=`): opening that message by
  // itself would take over from the task still waiting for the server.
  for (final last in ['/s/alpha/channel/ca', '/s/alpha/channel/ca?msg=ma']) {
    testWidgets('the tapped task comment opens, last place $last', (t) async {
      final f = await start(t, 'a', path: _taskComment, last: last);
      final w = f.workspace(t);
      expect(w.location.task?.itemId, 'task:t1');
      expect(w.location.task?.channelId, 'cx');
      expect(w.error, isNull);
      await t.binding.handlePopRoute();
      await f.flush(t);
      expect(w.location.toString(), isNot(contains('/channel/ca')));
      await f.close(t);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));
  }

  testWidgets('a task comment that is gone leaves the last place open', (
    t,
  ) async {
    final f = await start(
      t,
      'a',
      path: _taskComment,
      last: '/s/alpha/channel/ca?msg=ma',
      before: (f) => f.adapter.statuses['GET /channels/tc'] = 404,
    );
    expect(f.workspace(t).location.entityId, 'ca');
    expect(find.text('Accepted a'), findsOneWidget);
    await f.close(t);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  // Nothing cached, a wide window: the server opens at its first channel,
  // which is also what the link names.
  testWidgets('a link to the channel already open is not left for the '
      'last place', (t) async {
    final f = await start(
      t,
      'a',
      link: Uri.parse('raft://v1/servers/a/channels/ca'),
      last: '/s/alpha/settings',
      width: 1280,
    );
    expect(f.workspace(t).location.toString(), '/s/alpha/channel/ca');
    await f.close(t);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets(
    'a notification of another server is ignored: the last place opens',
    (t) async {
      final f = await start(t, 'b');
      final w = f.workspace(t);
      expect(w.location.toString(), '/s/alpha/channel/ca');
      expect(find.text('Accepted a'), findsOneWidget);
      await f.close(t);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  /// Raft is started by the bubble of the conversation `cx`.
  void startedByBubble(WidgetTester t) {
    const channel = MethodChannel('app.raft/bubbles');
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async => call.method == 'current'
          ? {'conversation': 'cx', 'payload': _payload('a')}
          : null,
    );
    final before = ConversationBubbles.instance;
    ConversationBubbles.instance = ConversationBubbles(supported: true);
    addTearDown(() {
      ConversationBubbles.instance = before;
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
    });
  }

  testWidgets('a bubble that starts Raft shows no server list on the way', (
    t,
  ) async {
    startedByBubble(t);
    final f = await start(
      t,
      'a',
      channelsTake: const Duration(milliseconds: 200),
    );
    expect(f.surfaces, contains('workspace'));
    expect(f.surfaces, isNot(contains('selector')));
    await f.close(t);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  // The timeline takes its rows a few frames after the page is built: until
  // then it is on its way, not empty.
  for (final by in ['a notification', 'a bubble', 'its icon']) {
    testWidgets('Raft started by $by never calls a conversation empty that '
        'has messages on the device', (t) async {
      if (by == 'a bubble') startedByBubble(t);
      final f = await start(
        t,
        'a',
        tapped: by == 'a notification',
        cache: _device(window: [_message]),
        last: '/s/alpha/channel/cx',
        before: _watchTimeline,
      );
      expect(find.text('Tapped message'), findsOneWidget);
      expect(_seen, isNot(contains(_empty)));
      await f.close(t);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));
  }

  testWidgets('a conversation no page was read of yet is loading, not empty', (
    t,
  ) async {
    final f = await start(
      t,
      'a',
      tapped: false,
      width: 1280,
      cache: _device(),
      last: '/s/alpha',
      channelsTake: const Duration(milliseconds: 200),
      before: _watchTimeline,
    );
    expect(_seen, contains(_loading));
    expect(_seen, isNot(contains(_empty)));
    expect(find.text('Tapped message'), findsOneWidget);
    await f.close(t);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('offline, a conversation known to be empty shows "$_empty"', (
    t,
  ) async {
    final f = await start(
      t,
      'a',
      tapped: false,
      cache: _device(window: []),
      last: '/s/alpha/channel/cx',
      before: _pageFails,
    );
    expect(find.text(_empty), findsOneWidget);
    await f.close(t);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  // A first page that failed is neither on its way nor known to be empty.
  // The connection coming back, or Raft itself, reads it again.
  Future<RootFixture> failed(
    WidgetTester t, {
    void Function(RootFixture) before = _pageFails,
    String last = '/s/alpha/channel/cx',
    double width = 412,
  }) async {
    final f = await start(
      t,
      'a',
      tapped: false,
      cache: _device(),
      last: last,
      width: width,
      pageTakes: const Duration(milliseconds: 100),
      before: before,
    );
    expect(f.workspace(t).channel?.id, 'cx');
    expect(find.text(_loading), findsNothing);
    expect(find.text(_empty), findsNothing);
    return f;
  }

  Future<void> reconnect(WidgetTester t, RootFixture f) async {
    f.client.live = true;
    f.client.event('connected', null);
    f.client.event('rooms:joined', null);
    await f.flush(t);
  }

  Future<void> resume(WidgetTester t, RootFixture f) async {
    f.client.live = true;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      t.binding.handleAppLifecycleStateChanged(state);
    }
    await f.flush(t);
  }

  for (final (back, name) in [(reconnect, 'reconnect'), (resume, 'resume')]) {
    testWidgets('a first page that failed is read again on $name', (t) async {
      final f = await failed(t);
      // Still no answer: one read, then nothing is claimed again.
      final before = _pageReads(f);
      _watchTimeline(f);
      await back(t, f);
      expect(_pageReads(f), before + 1);
      expect(_seen, {_loading});
      expect(find.text(_loading), findsNothing);
      f.adapter.statuses.clear();
      await back(t, f);
      expect(_pageReads(f), before + 2);
      expect(find.text('Tapped message'), findsOneWidget);
      expect(_seen, isNot(contains(_empty)));
      expect(f.adapter.calls.map((c) => c.path), contains('/channels/cx/read'));
      // It is read now.
      await back(t, f);
      expect(_pageReads(f), before + 2);
      await f.close(t);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));
  }

  /// What the device keeps as the messages of `cx`.
  dynamic stored(RootFixture f) =>
      f.cache.rows[f.cache.key(
        'https://fixture.invalid',
        'alice',
        'a',
        'window',
        'cx',
      )];

  /// The server answers again: [rows] are the first page.
  void answers(RootFixture f, List<Map<String, Object>> rows) {
    f.adapter.statuses.clear();
    f.adapter.routes['GET /messages/sync'] = (_) => [];
    f.adapter.routes['GET /messages/channel/cx'] = (_) => {
      'messages': rows,
      'hasMore': false,
    };
  }

  // A live message is no page: the older ones are still to be read.
  testWidgets('a live message while the first page is on its way does not '
      'stand for it', (t) async {
    final page = Completer<dynamic>();
    final f = await start(
      t,
      'a',
      tapped: false,
      cache: _device(),
      last: '/s/alpha/channel/cx',
      before: (f) {
        _pageFails(f);
        f.holds['GET /messages/channel/cx'] = page;
      },
    );
    f.client.event('message:new', _live);
    await f.flush(t);
    expect(f.workspace(t).messageDomain.messages.map((m) => m.id), ['ml']);
    page.complete();
    await f.flush(t);
    expect(find.text('Live message'), findsOneWidget);
    final before = _pageReads(f);
    answers(f, [_message, _live]);
    await reconnect(t, f);
    expect(_pageReads(f), before + 1);
    expect(find.text('Tapped message'), findsOneWidget);
    expect(find.text('Live message'), findsOneWidget);
    await f.close(t);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  for (final (name, payload) in [
    ('message:new', _live),
    (
      'sync:resume:response',
      {
        'messages': [_live],
        'currentSeq': '9',
        'hasMore': false,
      },
    ),
  ]) {
    testWidgets('a retry that fails after $name is made again', (t) async {
      final f = await failed(t);
      final before = _pageReads(f);
      f.adapter.routes['GET /messages/sync'] = (_) => [];
      f.client.event(name, payload);
      await f.flush(t);
      expect(find.text('Live message'), findsOneWidget);
      await reconnect(t, f);
      expect(_pageReads(f), before + 1);
      answers(f, [_message, _live]);
      await reconnect(t, f);
      expect(_pageReads(f), before + 2);
      expect(find.text('Tapped message'), findsOneWidget);
      expect(find.text('Live message'), findsOneWidget);
      await f.close(t);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));
  }

  testWidgets('older messages can be loaded when the first page starts after '
      'a live message', (t) async {
    final f = await failed(t);
    f.client.event('message:new', _live);
    await f.flush(t);
    answers(f, [
      for (var i = 100; i < 150; i++)
        {..._message, 'id': 'm$i', 'seq': '$i', 'content': 'Message $i'},
    ]);
    await reconnect(t, f);
    expect(find.text('Message 149'), findsOneWidget);
    expect(f.workspace(t).messageDomain.state.hasMore, isTrue);
    await f.close(t);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('a live message alone is not kept as the messages of the '
      'conversation', (t) async {
    final f = await failed(t);
    f.client.event('message:new', _live);
    await f.flush(t);
    expect(find.text('Live message'), findsOneWidget);
    expect(stored(f), isNull);
    answers(f, [_message, _live]);
    await reconnect(t, f);
    expect((stored(f)['messages'] as List).map((m) => m['id']), ['mx', 'ml']);
    await f.close(t);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('a live message before the device answers does not replace the '
      'messages it holds', (t) async {
    final cache = _SlowWindow();
    final f = await start(
      t,
      'a',
      tapped: false,
      cache: _device(window: [_message], on: cache),
      last: '/s/alpha/channel/cx',
      before: _pageFails,
    );
    f.client.event('message:new', _live);
    await f.flush(t);
    cache.answer.complete();
    await f.flush(t);
    expect(find.text('Tapped message'), findsOneWidget);
    answers(f, [_message, _live]);
    f.adapter.routes['GET /messages/sync'] = (_) => [_live];
    await reconnect(t, f);
    expect(find.text('Tapped message'), findsOneWidget);
    expect(find.text('Live message'), findsOneWidget);
    await f.close(t);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('the channel behind a tapped reply is read again too', (t) async {
    final f = await start(
      t,
      'a',
      path: 'channels/cx/messages/mr',
      width: 1280,
      before: (f) {
        _pageFails(f);
        f.overrides.addAll({
          'GET /channels/cx/threads/mp': (_) => {'threadChannelId': 'th'},
          'GET /messages/context/mp': (_) => {
            'messages': [
              {..._message, 'id': 'mp', 'content': 'Parent message'},
            ],
          },
          'GET /messages/context/mr': (_) => {
            'messages': [
              {
                ..._message,
                'id': 'mr',
                'channelId': 'th',
                'content': 'Tapped reply',
              },
            ],
            'canonicalTarget': {
              'kind': 'thread',
              'channelId': 'cx',
              'threadChannelId': 'th',
              'threadParentMessageId': 'mp',
              'messageId': 'mr',
            },
          },
          'POST /channels/th/read': (_) => {},
        });
      },
    );
    expect(find.text('Tapped reply'), findsOneWidget);
    expect(find.text(_loading), findsNothing);
    final before = _pageReads(f);
    answers(f, [_message]);
    await reconnect(t, f);
    expect(_pageReads(f), before + 1);
    expect(find.text('Tapped message'), findsOneWidget);
    expect(find.text('Tapped reply'), findsOneWidget);
    await f.close(t);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('the channel lists failed too: its first page is read on '
      'reconnect', (t) async {
    final f = await failed(
      t,
      last: '/s/alpha',
      width: 1280,
      before: (f) => f.adapter.statuses['GET /channels'] = 503,
    );
    expect(_pageReads(f), 0);
    f.adapter.statuses.clear();
    await reconnect(t, f);
    expect(find.text('Tapped message'), findsOneWidget);
    expect(_pageReads(f), 1);
    await f.close(t);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('a failed first page is not read again once another '
      'conversation is open', (t) async {
    final f = await failed(t);
    final w = f.workspace(t), before = _pageReads(f);
    unawaited(w.selectChannel(w.channels.firstWhere((c) => c.id == 'ca')));
    await f.flush(t);
    await reconnect(t, f);
    expect(w.channel?.id, 'ca');
    expect(_pageReads(f), before);
    await f.close(t);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('a retry the server refuses ends there', (t) async {
    final f = await failed(t);
    final before = _pageReads(f);
    f.adapter.statuses['GET /messages/channel/cx'] = 403;
    await reconnect(t, f);
    expect(_pageReads(f), before + 1);
    expect(f.workspace(t).channel?.id, isNot('cx'));
    await reconnect(t, f);
    expect(_pageReads(f), before + 1);
    await f.close(t);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}
