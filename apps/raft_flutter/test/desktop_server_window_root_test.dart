import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/platform/desktop_object_windows.dart';
import 'package:raft_flutter/platform/desktop_windows.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/user_activity.dart';
import 'package:raft_flutter/data/workspace_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_global_server_selector_test.dart' show RootFixture;
import 'chat_focus_receipt_test.dart' show paintedMessage;
import 'desktop_server_windows_test.dart' show WindowsFixture;
import 'desktop_window_broker_test.dart' show Peer;

class StartupWindow extends WindowsFixture {
  bool resolved = false;
  @override
  bool get isChild => true;
  @override
  String get navigationNamespace => 'fixture-child';
  @override
  String? get startupServerId => resolved ? null : 's2';
  @override
  void bind(
    RaftClient? client,
    String? serverId, {
    Future<void> Function()? onLogout,
    WorkspaceCache? cache,
    Future<bool> Function()? prepareClose,
    void Function()? cancelClose,
  }) {
    if (serverId != null) resolved = true;
  }
}

/// A child engine started for an object of server b (beta).
class ObjectStartupWindow extends WindowsFixture
    implements DesktopObjectWindow {
  ObjectStartupWindow(String location)
    : object = ObjectWindowRoute(
        kind: ObjectWindowKind.chat,
        key: 'cb',
        location: Uri.parse(location),
      );
  @override
  final ObjectWindowRoute object;
  bool resolved = false;
  @override
  bool get isChild => true;
  @override
  String get navigationNamespace => 'fixture-object';
  @override
  String? get startupServerId => resolved ? null : 'b';
  @override
  Uri get initialLocation => object.location;
  @override
  void bind(
    RaftClient? client,
    String? serverId, {
    Future<void> Function()? onLogout,
    WorkspaceCache? cache,
    Future<bool> Function()? prepareClose,
    void Function()? cancelClose,
  }) {
    if (serverId != null) resolved = true;
  }

  @override
  Future<void> navigateMain(Uri location) async {}
  @override
  Future<bool> openInMain(Uri location) async => false;
  @override
  Future<void> close() async {}
}

Map<String, dynamic> _conversationMessage(int seq) => {
  'id': 'read-$seq',
  'channelId': 'cb',
  'seq': '$seq',
  'senderId': 'bob',
  'senderType': 'user',
  'senderName': 'Bob',
  'content': 'Conversation message $seq',
  'createdAt': '2026-12-08T12:00:00Z',
};

Future<RootFixture> _mountReadWindow(WidgetTester t, double width) async {
  addTearDown(RaftUserActivity.forget);
  t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  final fixture = RootFixture();
  fixture.overrides['GET /announcements/active'] = (_) => {'announcements': []};
  fixture.overrides['GET /messages/channel/cb'] = (_) => {
    'messages': [for (var seq = 1; seq <= 60; seq++) _conversationMessage(seq)],
    'hasMore': false,
    'hasNewer': false,
  };
  final window = ObjectStartupWindow('/s/beta/channel/cb');
  await fixture.mount(
    t,
    'light',
    width,
    uri: window.initialLocation,
    desktopWindows: window,
  );
  try {
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await fixture.flush(t);
    expect(fixture.workspace(t).navigation.objectWindow, true);
    expect(fixture.workspace(t).foreground, true);
    expect(paintedMessage(t, 'read-60'), isNotNull);
    fixture.adapter.calls.clear();
    RaftUserActivity.forget();
    return fixture;
  } catch (_) {
    await fixture.close(t);
    rethrow;
  }
}

List<String> _postedReadSequences(RootFixture fixture) => [
  for (final call in fixture.adapter.calls)
    if (call.method == 'POST' && call.path == '/channels/cb/read')
      '${(call.data as Map)['seq']}',
];

Future<void> _arrive(RootFixture fixture, WidgetTester t, int seq) async {
  fixture.client.event('message:new', _conversationMessage(seq));
  await fixture.flush(t);
}

void main() {
  testWidgets('a scrolled-up companion does not read on refocus', (t) async {
    final fixture = await _mountReadWindow(t, 1280);
    try {
      final timeline = find.byKey(const ValueKey('chat-list-channel'));
      final scrollable = find
          .descendant(of: timeline, matching: find.byType(Scrollable))
          .first;
      final position = t.state<ScrollableState>(scrollable).position;
      position.jumpTo(position.maxScrollExtent - 760);
      await fixture.flush(t);
      expect(paintedMessage(t, 'read-60'), isNull);

      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      expect(fixture.workspace(t).foreground, false);
      await _arrive(fixture, t, 61);
      expect(fixture.workspace(t).conversationReads.unread['cb'], 1);
      expect(_postedReadSequences(fixture), isEmpty);

      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await fixture.flush(t);
      expect(fixture.workspace(t).foreground, true);
      expect(paintedMessage(t, 'read-61'), isNull);
      expect(_postedReadSequences(fixture), isEmpty);
      expect(fixture.workspace(t).conversationReads.unread['cb'], 1);

      position.jumpTo(position.maxScrollExtent);
      await fixture.flush(t);
      expect(paintedMessage(t, 'read-61'), isNotNull);
      expect(_postedReadSequences(fixture), ['61']);
    } finally {
      await fixture.close(t);
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets('a compact companion requires recent input for live auto-read', (
    t,
  ) async {
    final fixture = await _mountReadWindow(t, 630);
    try {
      expect(fixture.workspace(t).mobileNavigation, true);
      await _arrive(fixture, t, 61);
      expect(paintedMessage(t, 'read-61'), isNotNull);
      expect(_postedReadSequences(fixture), isEmpty);
      expect(fixture.workspace(t).conversationReads.unread['cb'], 1);

      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await fixture.flush(t);
      expect(_postedReadSequences(fixture), ['61']);

      await t.tapAt(
        t.getCenter(find.byKey(const ValueKey('chat-list-channel'))),
      );
      expect(RaftUserActivity.recent, true);
      await _arrive(fixture, t, 62);
      expect(_postedReadSequences(fixture), ['61', '62']);
    } finally {
      await fixture.close(t);
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets(
    'real app root opens the native target by stable id after its slug changes and keeps child navigation off disk',
    (t) async {
      final f = RootFixture();
      f.overrides['GET /servers'] = (_) => [
        {'id': 's1', 'name': 'Alpha', 'slug': 'alpha', 'role': 'owner'},
        {
          'id': 's2',
          'name': 'Renamed Beta',
          'slug': 'renamed-beta',
          'role': 'owner',
        },
      ];
      await f.mount(
        t,
        'light',
        1280,
        uri: Uri(path: '/s/old-beta'),
        desktopWindows: StartupWindow(),
      );
      expect(f.workspace(t).server!.id, 's2');
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getKeys().where((key) => key.contains('.window.fixture-child')),
        isEmpty,
      );
      await f.close(t);
    },
  );

  testWidgets(
    'child logout waits for the primary Root revocation POST before disposing its client',
    (t) async {
      final gate = Completer<dynamic>(), reached = Completer<void>();
      final f = RootFixture();
      f.overrides['POST /auth/logout'] = (_) {
        if (!reached.isCompleted) reached.complete();
        return gate.future;
      };
      late Peer peer;
      final broker = DesktopSessionBroker(
        createWindow: (id, server, broker) async {
          peer = Peer(broker, id);
          return peer;
        },
        focusPrimary: () async {},
      );
      await f.mount(
        t,
        'light',
        1280,
        uri: Uri(path: '/s/alpha'),
        desktopWindows: broker,
      );
      await t.runAsync(() => broker.openServer(RaftRecord({'id': 'b'})));
      final primary = f.client;
      late Future<void> ending;
      await t.runAsync(() async {
        ending = broker.end(peer.id, SessionEndReason.userRequested);
      });
      await f.flush(t);
      try {
        expect(reached.isCompleted, isTrue);
        expect(
          primary.disposalCount,
          0,
          reason: 'Root must keep the primary transport alive until the logout request settles',
        );
      } finally {
        gate.complete({'ok': true});
        await t.runAsync(() => ending);
        await f.close(t);
        await broker.dispose();
        await peer.stream.close();
      }
      expect(primary.disposalCount, 1);
    },
  );

  for (final (location, expected) in [
    ('/s/beta/channel/cb', '/s/beta/channel/cb'),
    // Renamed since it opened: its server's root, never another server.
    ('/s/old-beta/channel/cb', '/s/beta'),
  ]) {
    testWidgets(
      'an object window starts at its object, not its server root ($location)',
      (t) async {
        final f = RootFixture();
        final window = ObjectStartupWindow(location);
        await f.mount(
          t,
          'light',
          1280,
          uri: window.initialLocation,
          desktopWindows: window,
        );
        final w = f.workspace(t);
        expect(w.server!.id, 'b');
        expect(w.location.uri.path, expected);
        await f.close(t);
      },
    );
  }
}
