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

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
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
}) => MaterialApp(
  theme: raftTheme(),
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
}
