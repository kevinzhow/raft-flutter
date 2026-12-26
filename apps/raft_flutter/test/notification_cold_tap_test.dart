// A notification that started the app, driven through the real app root: the
// tap waits for the workspace, and the root restores the remembered place in
// the same turn as it binds one.
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/platform/content_coordinator.dart';
import 'package:raft_flutter/platform/conversation_bubbles.dart';

import 'app_global_server_selector_test.dart' show RootFixture;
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

void main() {
  // Leak debt (app root): see docs/development.md, Leak tracking.
  leakDebt(const ['LocalNotifications', '_Launched']);

  Future<RootFixture> start(
    WidgetTester t,
    String server, {
    Duration channelsTake = Duration.zero,
    String path = 'channels/cx/messages/mx',
    String last = '/s/alpha/channel/ca',
    Uri? link,
    double width = 412,
    void Function(RootFixture)? before,
  }) async {
    final content = NativeContentCoordinator(
      notifications: _Launched(
        link == null ? _payload(server, path: path) : null,
      ),
      links: link == null ? const Stream.empty() : Stream.value(link),
    );
    final f = RootFixture(contentOverride: content);
    const page = {
      'messages': [
        {
          'id': 'mx',
          'channelId': 'cx',
          'seq': '1',
          'senderId': 'alice',
          'senderName': 'Alice',
          'content': 'Tapped message',
          'createdAt': '2026-10-10T00:00:00Z',
        },
      ],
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
      'GET /messages/channel/cx': (_) => page,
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

  testWidgets('a bubble that starts Raft shows no server list on the way', (
    t,
  ) async {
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
    final f = await start(
      t,
      'a',
      channelsTake: const Duration(milliseconds: 200),
    );
    expect(f.surfaces, contains('workspace'));
    expect(f.surfaces, isNot(contains('selector')));
    await f.close(t);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}
