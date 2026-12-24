import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/im_bridges_section.dart';
import 'package:raft_flutter/features/settings_sub_pages.dart';
import 'package:raft_ui/raft_ui.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.handler);
  final (int, Object?) Function(RequestOptions options) handler;
  final requests = <(String method, String path, Object? data)>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    requests.add((options.method, options.path, options.data));
    final (status, body) = handler(options);
    return ResponseBody.fromString(
      body == null ? '' : jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _directions(bool a, bool b) => {'toIm': a, 'fromIm': b};

Map<String, dynamic> _caps() => {
  'pausable': false,
  'deliveriesList': false,
  'reauthorize': true,
  'replaceCredentials': false,
  'files': _directions(true, true),
  'reactions': _directions(true, true),
  'edits': _directions(false, true),
  'deletes': _directions(false, false),
  'threads': _directions(true, true),
  'mentions': _directions(true, true),
};

Map<String, dynamic> _slack({bool canManage = true, bool connected = true}) => {
  'id': 'slack',
  'displayName': 'Slack',
  'enabled': true,
  'canManage': canManage,
  'capabilities': _caps(),
  'connection': connected
      ? {
          'state': 'connected',
          'accountName': 'Acme',
          'health': {'state': 'healthy', 'reason': 'healthy'},
          'linkCount': 1,
        }
      : null,
  'error': null,
};

Map<String, dynamic> _overview({
  bool canManage = true,
  bool connected = true,
}) => {
  'providers': [_slack(canManage: canManage, connected: connected)],
  'links': [
    if (connected)
      {
        'provider': 'slack',
        'raftChannelId': 'c1',
        'remoteConversation': {'id': 'C1', 'name': 'general'},
        'status': 'syncing',
        'reason': null,
        'bindingId': 'b1',
        'bindingEpoch': 1,
      },
  ],
};

Future<WorkspaceController> _controller(
  WidgetTester tester, {
  required (int, Object?) Function(RequestOptions options) handler,
}) async {
  final client = RaftClient(
    origin: 'https://raft.example.invalid',
    transport: Dio()..httpClientAdapter = _Adapter(handler),
    sessionStore: MemorySessionStore(),
  );
  final w = WorkspaceController(client);
  addTearDown(() {
    w.dispose();
    client.dispose();
  });
  w.server = RaftRecord({
    'id': 's1',
    'name': 'Alpha',
    'slug': 'alpha',
    'role': 'owner',
  });
  return w;
}

Widget _host(
  Widget child, {
  void Function(String id, Map<String, String> q)? onOpen,
  bool toastHost = false,
}) => MaterialApp(
  theme: raftTheme(),
  builder: toastHost ? (context, child) => RaftToastHost(child: child!) : null,
  home: Scaffold(
    body: SettingsSubPageScope(
      open: onOpen ?? (_, _) {},
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: child,
      ),
    ),
  ),
);

(int, Object?) _flags({bool slack = true, bool feishu = false}) => (
  200,
  {
    'evaluations': [
      {'key': 'slack_bridge_v0', 'enabled': slack, 'variant': 'flag'},
      {'key': 'feishu_bridge_v0', 'enabled': feishu, 'variant': 'flag'},
    ],
  },
);

Map<String, dynamic> _linkJson({
  String provider = 'slack',
  String channelId = 'c1',
  String remoteId = 'C1',
  String? remoteName = 'general',
  String status = 'syncing',
  String? reason,
  String bindingId = 'b1',
  int bindingEpoch = 1,
}) => {
  'provider': provider,
  'raftChannelId': channelId,
  'remoteConversation': {'id': remoteId, 'name': remoteName},
  'status': status,
  'reason': reason,
  'bindingId': bindingId,
  'bindingEpoch': bindingEpoch,
};

Map<String, dynamic> _overviewWith({
  bool canManage = true,
  List<Map<String, dynamic>>? links,
}) => {
  'providers': [_slack(canManage: canManage)],
  'links': links ?? [_linkJson()],
};

Future<(WorkspaceController, _Adapter)> _fixture(
  WidgetTester tester,
  (int, Object?) Function(RequestOptions options) handler,
) async {
  final adapter = _Adapter(handler);
  final client = RaftClient(
    origin: 'https://raft.example.invalid',
    transport: Dio()..httpClientAdapter = adapter,
    sessionStore: MemorySessionStore(),
  );
  final w = WorkspaceController(client);
  addTearDown(() {
    w.dispose();
    client.dispose();
  });
  w.server = RaftRecord({
    'id': 's1',
    'name': 'Alpha',
    'slug': 'alpha',
    'role': 'owner',
  });
  return (w, adapter);
}

RaftChannel _channel(String id, String name) =>
    RaftChannel({'id': id, 'name': name, 'type': 'channel', 'joined': true});

void main() {
  testWidgets('a connected provider and its linked channels show', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final w = await _controller(
      tester,
      handler: (options) => switch (options.path) {
        '/feature-flags/evaluate' => _flags(),
        '/im-bridges' => (200, _overview()),
        _ => (404, {'error': 'not found'}),
      },
    );
    final opened = <String>[];
    await tester.pumpWidget(
      _host(
        ImBridgesSettingsSection(controller: w),
        onOpen: (id, _) => opened.add(id),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey('im-bridges-overview')), findsOneWidget);
    expect(find.text('Connections'), findsOneWidget);
    expect(find.text('Acme'), findsOneWidget);
    expect(find.text('Slack · 1 channel'), findsOneWidget);
    expect(find.text('Connected channels'), findsOneWidget);
    expect(find.text('Slack · #general'), findsOneWidget);
    // The channel name is unknown to the workspace: the row still names it.
    expect(find.text("A channel you can't see"), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('im-bridges-connection-slack')));
    await tester.pump();
    expect(opened, ['im-bridges/slack']);
  });

  testWidgets('an owner with nothing connected is offered Slack Connect', (
    tester,
  ) async {
    final w = await _controller(
      tester,
      handler: (options) => switch (options.path) {
        '/feature-flags/evaluate' => _flags(),
        '/im-bridges' => (200, _overview(connected: false)),
        _ => (404, {'error': 'not found'}),
      },
    );
    await tester.pumpWidget(_host(ImBridgesSettingsSection(controller: w)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.byKey(const ValueKey('im-bridges-connectable-slack')),
      findsOneWidget,
    );
    expect(find.text('Connect'), findsOneWidget);
  });

  testWidgets('a member sees the empty state naming who can connect', (
    tester,
  ) async {
    final w = await _controller(
      tester,
      handler: (options) => switch (options.path) {
        '/feature-flags/evaluate' => _flags(),
        '/im-bridges' => (200, _overview(canManage: false, connected: false)),
        _ => (404, {'error': 'not found'}),
      },
    );
    await tester.pumpWidget(_host(ImBridgesSettingsSection(controller: w)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.byKey(const ValueKey('im-bridges-member-empty')),
      findsOneWidget,
    );
    expect(find.text('No IMs connected yet'), findsOneWidget);
    expect(
      find.text('A server owner or admin can connect Slack.'),
      findsOneWidget,
    );
  });

  testWidgets('no provider flag on: the tab draws nothing', (tester) async {
    final w = await _controller(
      tester,
      handler: (options) => switch (options.path) {
        '/feature-flags/evaluate' => _flags(slack: false),
        _ => (404, {'error': 'not found'}),
      },
    );
    await tester.pumpWidget(_host(ImBridgesSettingsSection(controller: w)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey('im-bridges-overview')), findsNothing);
    expect(find.byType(RaftBanner), findsNothing);
  });

  testWidgets('a failed overview shows its banner and Try again', (
    tester,
  ) async {
    final w = await _controller(
      tester,
      handler: (options) => switch (options.path) {
        '/feature-flags/evaluate' => _flags(),
        '/im-bridges' => (500, {'error': 'boom'}),
        _ => (404, {'error': 'not found'}),
      },
    );
    await tester.pumpWidget(_host(ImBridgesSettingsSection(controller: w)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.byKey(const ValueKey('im-bridges-overview-failed')),
      findsOneWidget,
    );
    expect(find.text("Couldn't load IM bridges."), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets(
    'a connection page for a provider that is off shows the overview',
    (tester) async {
      final w = await _controller(
        tester,
        handler: (options) => switch (options.path) {
          '/feature-flags/evaluate' => _flags(slack: false, feishu: true),
          '/im-bridges' => (
            200,
            {
              'providers': [
                {..._slack(), 'enabled': false},
              ],
              'links': const [],
            },
          ),
          _ => (404, {'error': 'not found'}),
        },
      );
      await tester.pumpWidget(
        _host(ImBridgesConnectionPage(controller: w, provider: 'slack')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.byKey(const ValueKey('im-bridges-member-empty')),
        findsOneWidget,
      );
      expect(
        find.text('A server owner or admin can connect Feishu.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('a waiting link shows its badge and Enable retries the link', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final (w, adapter) = await _fixture(tester, (options) {
      if (options.path == '/feature-flags/evaluate') return _flags();
      if (options.path == '/im-bridges') {
        return (
          200,
          _overviewWith(
            links: [_linkJson(status: 'pending', reason: 'preflight_pending')],
          ),
        );
      }
      if (options.path == '/channels/c1/im-bridge' && options.method == 'PUT') {
        return (
          200,
          {
            'outcome': 'waiting',
            'waitingReason': 'preflight_audience',
            'link': _linkJson(status: 'pending', reason: 'preflight_audience'),
          },
        );
      }
      return (404, {'error': 'not found'});
    });
    w.channels = [_channel('c1', 'design')];
    await tester.pumpWidget(_host(ImBridgesSettingsSection(controller: w)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('#design'), findsOneWidget);
    expect(find.text('Slack · #general'), findsOneWidget);
    expect(find.text('Waiting to enable'), findsOneWidget);
    // preflight_pending shows no sentence: the row's own Enable is the step.
    expect(find.byKey(const ValueKey('im-bridge-link-reason')), findsNothing);
    await tester.tap(
      find.byKey(const ValueKey('im-bridge-link-action-enable')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final put = adapter.requests.where((r) => r.$1 == 'PUT').single;
    expect(put.$2, '/channels/c1/im-bridge');
    expect(put.$3, {'provider': 'slack', 'conversationId': 'C1'});
    // The Enable's answer says why it still waits, over the stored reason.
    expect(
      find.text(
        'Make sure the Raft app is in #general in Slack, then try again.',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'Disconnect from the row menu asks first, then deletes the link',
    (tester) async {
      tester.view.physicalSize = const Size(900, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var deleted = false;
      final (w, adapter) = await _fixture(tester, (options) {
        if (options.path == '/feature-flags/evaluate') return _flags();
        if (options.path == '/im-bridges') {
          return (
            200,
            _overviewWith(links: deleted ? const [] : [_linkJson()]),
          );
        }
        if (options.path == '/channels/c1/im-bridge' &&
            options.method == 'DELETE') {
          deleted = true;
          return (
            200,
            {'outcome': 'unlinked', 'waitingReason': null, 'link': null},
          );
        }
        return (404, {'error': 'not found'});
      });
      w.channels = [_channel('c1', 'design'), _channel('c2', 'random')];
      await tester.pumpWidget(_host(ImBridgesSettingsSection(controller: w)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byKey(const ValueKey('im-bridge-link-menu')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Disconnect'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Disconnect #design from #general?'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('im-bridge-disconnect-confirm')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final delete = adapter.requests.where((r) => r.$1 == 'DELETE').single;
      expect(delete.$2, '/channels/c1/im-bridge');
      expect(delete.$3, {'expectedBindingId': 'b1', 'expectedBindingEpoch': 1});
      expect(find.text('No channels are connected yet.'), findsOneWidget);
    },
  );

  testWidgets('a refused change says someone changed the link meanwhile', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final (w, _) = await _fixture(tester, (options) {
      if (options.path == '/feature-flags/evaluate') return _flags();
      if (options.path == '/im-bridges') return (200, _overviewWith());
      if (options.path == '/channels/c1/im-bridge' &&
          options.method == 'DELETE') {
        return (409, {'error': 'refused', 'code': 'im_bridge_link_changed'});
      }
      return (404, {'error': 'not found'});
    });
    w.channels = [_channel('c1', 'design')];
    await tester.pumpWidget(_host(ImBridgesSettingsSection(controller: w)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const ValueKey('im-bridge-link-menu')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Disconnect'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(
      find.byKey(const ValueKey('im-bridge-disconnect-confirm')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.byKey(const ValueKey('im-bridges-notice-changed')),
      findsOneWidget,
    );
    expect(
      find.text(
        "Someone just changed this channel's link. Check the current link, then decide whether to change it.",
      ),
      findsOneWidget,
    );
  });

  testWidgets('a member reads the reason and gets no row actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final (w, _) = await _fixture(tester, (options) {
      if (options.path == '/feature-flags/evaluate') return _flags();
      if (options.path == '/im-bridges') {
        return (
          200,
          _overviewWith(
            canManage: false,
            links: [_linkJson(status: 'pending', reason: 'preflight_audience')],
          ),
        );
      }
      return (404, {'error': 'not found'});
    });
    w.channels = [_channel('c1', 'design')];
    await tester.pumpWidget(_host(ImBridgesSettingsSection(controller: w)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.text(
        'Make sure the Raft app is in #general in Slack, then try again · An owner or admin can fix it',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('im-bridge-link-menu')), findsNothing);
    expect(
      find.byKey(const ValueKey('im-bridge-link-action-retry')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('im-bridges-connect-channel')),
      findsNothing,
    );
  });

  testWidgets('Connect a channel picks a channel and connects it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final (w, adapter) = await _fixture(tester, (options) {
      if (options.path == '/feature-flags/evaluate') return _flags();
      if (options.path == '/im-bridges') return (200, _overviewWith());
      if (options.path == '/channels/c2/im-bridge' && options.method == 'GET') {
        return (
          200,
          {
            'channelId': 'c2',
            'canManage': true,
            'link': null,
            'providers': [
              {
                'id': 'slack',
                'displayName': 'Slack',
                'usable': true,
                'unusableReason': null,
                'attentionReason': null,
                'accountName': 'Acme',
                'conversationsPath': '/channels/c2/im-bridge/conversations',
                'capabilities': _caps(),
              },
            ],
          },
        );
      }
      if (options.path == '/channels/c2/im-bridge/conversations') {
        return (
          200,
          {
            'provider': 'slack',
            'conversations': [
              {
                'id': 'C2',
                'name': 'random-slack',
                'available': true,
                'unavailableReason': null,
                'current': false,
              },
            ],
          },
        );
      }
      if (options.path == '/channels/c2/im-bridge' && options.method == 'PUT') {
        return (
          200,
          {
            'outcome': 'linked',
            'waitingReason': null,
            'link': _linkJson(
              channelId: 'c2',
              remoteId: 'C2',
              remoteName: 'random-slack',
              bindingId: 'b2',
            ),
          },
        );
      }
      return (404, {'error': 'not found'});
    });
    w.channels = [_channel('c1', 'design'), _channel('c2', 'random')];
    await tester.pumpWidget(
      _host(ImBridgesSettingsSection(controller: w), toastHost: true),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const ValueKey('im-bridges-connect-channel')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Connect a channel to an IM'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('im-bridge-dialog-submit')),
      findsOneWidget,
    );
    await tester.tap(
      find.byKey(const ValueKey('im-bridge-dialog-raft-channel')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // Only an unlinked channel is offered (c1 is already connected).
    expect(find.text('#design'), findsOneWidget);
    expect(find.text('#random'), findsOneWidget);
    await tester.tap(find.text('#random'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Connect #random to Slack'), findsOneWidget);
    expect(
      adapter.requests.any(
        (r) => r.$1 == 'GET' && r.$2 == '/channels/c2/im-bridge',
      ),
      isTrue,
    );
    await tester.tap(
      find.byKey(const ValueKey('im-bridge-dialog-conversation-slack-C2')),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('im-bridge-dialog-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final put = adapter.requests.where((r) => r.$1 == 'PUT').single;
    expect(put.$2, '/channels/c2/im-bridge');
    expect(put.$3, {'provider': 'slack', 'conversationId': 'C2'});
    expect(
      find.text('#random is connected to #random-slack in Slack'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('im-bridge-link-dialog')), findsNothing);
  });
}
