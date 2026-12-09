import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/platform/content_coordinator.dart';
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
  StartupWindow({this.server = 's2'});
  final String server;
  bool resolved = false;
  @override
  bool get isChild => true;
  @override
  String get navigationNamespace => 'fixture-child';
  @override
  String? get startupServerId => resolved ? null : server;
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

enum _ReadWindow { main, secondary, companion }

Future<RootFixture> _mountReadWindow(
  WidgetTester t,
  double width, {
  _ReadWindow kind = _ReadWindow.companion,
  NativeContentCoordinator? content,
}) async {
  addTearDown(RaftUserActivity.forget);
  t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  final fixture = RootFixture(contentOverride: content);
  fixture.overrides['GET /announcements/active'] = (_) => {'announcements': []};
  fixture.overrides['GET /messages/channel/cb'] = (_) => {
    'messages': [for (var seq = 1; seq <= 60; seq++) _conversationMessage(seq)],
    'hasMore': false,
    'hasNewer': false,
  };
  const location = '/s/beta/channel/cb';
  final window = switch (kind) {
    _ReadWindow.main => null,
    _ReadWindow.secondary => StartupWindow(server: 'b'),
    _ReadWindow.companion => ObjectStartupWindow(location),
  };
  await fixture.mount(
    t,
    'light',
    width,
    uri: Uri.parse(location),
    desktopWindows: window,
  );
  try {
    final workspace = fixture.workspace(t);
    if (kind == _ReadWindow.secondary) {
      final channel = workspace.channels.singleWhere((row) => row.id == 'cb');
      unawaited(workspace.selectChannel(channel));
      await fixture.flush(t);
    }
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await fixture.flush(t);
    expect(workspace.navigation.objectWindow, kind == _ReadWindow.companion);
    expect(workspace.client.serverId, 'b');
    expect(workspace.channel?.id, 'cb');
    expect(workspace.foreground, true);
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
  for (final kind in [_ReadWindow.companion, _ReadWindow.main]) {
    testWidgets('a scrolled-up ${kind.name} window does not read on refocus', (
      t,
    ) async {
      final fixture = await _mountReadWindow(t, 1280, kind: kind);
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
  }

  for (final kind in _ReadWindow.values) {
    testWidgets(
      'a compact ${kind.name} requires recent input for live auto-read',
      (t) async {
        final fixture = await _mountReadWindow(t, 630, kind: kind);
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
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );
  }

  testWidgets('a foreground handheld at the latest end reads live arrivals', (
    t,
  ) async {
    final fixture = await _mountReadWindow(t, 630, kind: _ReadWindow.main);
    try {
      expect(RaftUserActivity.recent, isFalse);
      await _arrive(fixture, t, 61);
      expect(paintedMessage(t, 'read-61'), isNotNull);
      expect(_postedReadSequences(fixture), ['61']);
    } finally {
      await fixture.close(t);
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  for (final keyboard in [false, true]) {
    testWidgets(
      'companion input reads an idle arrival without refocus (${keyboard ? 'key' : 'tap'})',
      (t) async {
        final content = NativeContentCoordinator(ownsSystemIntegration: false);
        final fixture = await _mountReadWindow(t, 1280, content: content);
        try {
          Future<void> interact() async {
            if (keyboard) {
              await t.sendKeyEvent(LogicalKeyboardKey.shiftLeft);
            } else {
              await t.tapAt(
                t.getCenter(find.byKey(const ValueKey('chat-list-channel'))),
                kind: PointerDeviceKind.mouse,
              );
            }
            await fixture.flush(t);
          }

          await interact();
          expect(_postedReadSequences(fixture), isEmpty);
          RaftUserActivity.forget();
          await _arrive(fixture, t, 61);
          expect(paintedMessage(t, 'read-61'), isNotNull);
          expect(fixture.workspace(t).conversationReads.unread['cb'], 1);
          expect(_postedReadSequences(fixture), isEmpty);

          await interact();
          expect(fixture.workspace(t).foreground, isTrue);
          expect(_postedReadSequences(fixture), ['61']);
          await interact();
          expect(_postedReadSequences(fixture), ['61']);

          RaftUserActivity.forget();
          await _arrive(fixture, t, 62);
          final timeline = find.byKey(const ValueKey('chat-list-channel'));
          final scrollable = find
              .descendant(of: timeline, matching: find.byType(Scrollable))
              .first;
          final position = t.state<ScrollableState>(scrollable).position;
          position.jumpTo(position.maxScrollExtent - 760);
          await fixture.flush(t);
          expect(paintedMessage(t, 'read-62'), isNull);
          await interact();
          expect(_postedReadSequences(fixture), ['61']);
        } finally {
          await fixture.close(t);
          await content.dockUnread.dispose();
          await fixture.content.dispose();
          content.notifications.dispose();
        }
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );
  }

  testWidgets(
    'trackpad pan catches up once and attends the next companion arrival',
    (t) async {
      final content = NativeContentCoordinator(ownsSystemIntegration: false);
      final fixture = await _mountReadWindow(t, 1280, content: content);
      final firstRead = Completer<void>();
      fixture.adapter.routes['POST /channels/cb/read'] = (request) async {
        if ((request.data as Map)['seq'].toString() == '61') {
          await firstRead.future;
        }
        return {};
      };
      try {
        await _arrive(fixture, t, 61);
        expect(paintedMessage(t, 'read-61'), isNotNull);
        expect(fixture.workspace(t).conversationReads.unread['cb'], 1);
        expect(_postedReadSequences(fixture), isEmpty);

        final trackpad = TestPointer(42, PointerDeviceKind.trackpad);
        final at = t.getCenter(
          find.byKey(const ValueKey('chat-list-channel')).hitTestable(),
        );
        await t.sendEventToBinding(trackpad.panZoomStart(at));
        await t.sendEventToBinding(trackpad.panZoomUpdate(at, scale: 1.2));
        await t.sendEventToBinding(trackpad.panZoomEnd());
        await fixture.flush(t);
        expect(RaftUserActivity.recent, isFalse);
        expect(_postedReadSequences(fixture), isEmpty);

        await t.sendEventToBinding(trackpad.panZoomStart(at));
        await t.sendEventToBinding(
          trackpad.panZoomUpdate(at, pan: const Offset(0, -2)),
        );
        await fixture.flush(t);
        expect(_postedReadSequences(fixture), ['61']);

        await t.sendEventToBinding(
          trackpad.panZoomUpdate(at, pan: const Offset(0, -4)),
        );
        await t.sendEventToBinding(trackpad.panZoomEnd());
        await fixture.flush(t);
        expect(_postedReadSequences(fixture), ['61']);
        expect(RaftUserActivity.recent, isTrue);

        firstRead.complete();
        await fixture.flush(t);
        await _arrive(fixture, t, 62);
        expect(paintedMessage(t, 'read-62'), isNotNull);
        expect(_postedReadSequences(fixture), ['61', '62']);
      } finally {
        if (!firstRead.isCompleted) firstRead.complete();
        await fixture.close(t);
        await content.dockUnread.dispose();
        await fixture.content.dispose();
        content.notifications.dispose();
      }
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  for (final (platform, beforeCover, gap, manualUnread) in [
    (TargetPlatform.linux, true, false, false),
    (TargetPlatform.linux, false, false, false),
    (TargetPlatform.linux, false, true, false),
    (TargetPlatform.linux, false, false, true),
    (TargetPlatform.android, false, false, false),
    (TargetPlatform.iOS, false, false, false),
  ]) {
    final arrival = gap ? 'in a gap under' : (beforeCover ? 'before' : 'under');
    testWidgets(
      manualUnread
          ? 'a manual unread mark survives returning from Settings'
          : 'a message arriving $arrival Settings is read once on return to chat',
      (t) async {
        final companion = platform == TargetPlatform.linux;
        final content = companion
            ? NativeContentCoordinator(ownsSystemIntegration: false)
            : null;
        final fixture = await _mountReadWindow(
          t,
          630,
          kind: companion ? _ReadWindow.companion : _ReadWindow.main,
          content: content,
        );
        try {
          fixture.adapter.routes['GET /servers/b/sidebar-order'] = (_) => {
            'pinned': [],
          };
          fixture.adapter.routes['GET /channels/cb/message-display-settings'] =
              (_) => {'collapseLongMessages': true};
          fixture.adapter.routes['GET /channels/cb/notification-settings'] = (
            _,
          ) => {'activityMuted': false};
          if (gap) {
            fixture.adapter.routes['GET /messages/sync'] = (_) => [
              for (var seq = 61; seq <= 63; seq++) _conversationMessage(seq),
            ];
          }
          final workspace = fixture.workspace(t);
          final seq = gap ? 63 : 61;
          if (manualUnread) {
            fixture.adapter.routes['POST /channels/cb/unread'] = (_) => {
              'outcome': 'marked',
              'markedUnread': true,
              'unreadCount': 0,
              'maxReadSeq': 60,
              'readStateVersion': 2,
            };
            final marked = workspace.conversationReads.markUnread('cb');
            await fixture.flush(t);
            await marked;
            expect(
              workspace.conversationReads.queue.holdsManualUnread('cb'),
              isTrue,
            );
          }
          if (beforeCover) {
            await _arrive(fixture, t, 61);
            expect(paintedMessage(t, 'read-61'), isNotNull);
          }
          workspace.navigation.navigate(
            workspace.location.withQuery({'channelPage': 'settings:cb'}),
          );
          workspace.notifyListeners();
          await fixture.flush(t);
          expect(workspace.location.channelPage?.channelId, 'cb');
          expect(
            find.byKey(const ValueKey('channel-settings-cb')),
            findsOneWidget,
          );
          if (!beforeCover) await _arrive(fixture, t, seq);
          if (gap) {
            expect(
              fixture.adapter.calls.where(
                (call) => call.path == '/messages/sync',
              ),
              hasLength(1),
            );
          }
          expect(
            find
                .text('Conversation message $seq', findRichText: true)
                .hitTestable(),
            findsNothing,
          );
          await t.sendKeyEvent(LogicalKeyboardKey.shiftLeft);
          await fixture.flush(t);
          expect(_postedReadSequences(fixture), isEmpty);
          expect(workspace.conversationReads.unread['cb'], gap ? 3 : 1);

          if (companion) {
            await t.sendKeyEvent(LogicalKeyboardKey.escape);
          } else {
            await t.tap(find.byKey(const Key('channel-overflow-back')));
          }
          await fixture.flush(t);
          expect(workspace.location.channelPage, isNull);
          expect(paintedMessage(t, 'read-$seq'), isNotNull);
          final expectedReads = [if (!manualUnread) '$seq'];
          expect(_postedReadSequences(fixture), expectedReads);

          await t.tapAt(
            t.getCenter(find.byKey(const ValueKey('chat-list-channel'))),
          );
          await fixture.flush(t);
          expect(_postedReadSequences(fixture), expectedReads);
        } finally {
          await fixture.close(t);
          if (content != null) {
            await content.dockUnread.dispose();
            await fixture.content.dispose();
            content.notifications.dispose();
          }
        }
      },
      variant: TargetPlatformVariant.only(platform),
    );
  }

  testWidgets(
    'a companion retains a manual unread mark across refocus and input',
    (t) async {
      final fixture = await _mountReadWindow(t, 1280);
      try {
        fixture.adapter.routes['POST /channels/cb/unread'] = (_) => {
          'outcome': 'marked',
          'markedUnread': true,
          'unreadCount': 0,
          'maxReadSeq': 60,
          'readStateVersion': 2,
        };
        final target = find.text('Conversation message 60', findRichText: true);
        await t.tapAt(
          t.getCenter(target),
          kind: PointerDeviceKind.mouse,
          buttons: kSecondaryMouseButton,
        );
        await fixture.flush(t);
        await t.tap(
          find.byKey(const ValueKey('message-menu-mark-conversation-unread')),
        );
        await fixture.flush(t);
        final reads = fixture.workspace(t).conversationReads;
        expect(reads.marks.contains('cb'), isTrue);
        expect(
          fixture.adapter.calls.where(
            (call) => call.path == '/channels/cb/unread',
          ),
          hasLength(1),
        );

        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await fixture.flush(t);
        expect(_postedReadSequences(fixture), isEmpty);
        expect(reads.marks.contains('cb'), isTrue);
        expect(reads.queue.holdsManualUnread('cb'), isTrue);

        await t.tapAt(
          t.getCenter(find.byKey(const ValueKey('chat-list-channel'))),
        );
        expect(RaftUserActivity.recent, isTrue);
        await _arrive(fixture, t, 61);
        expect(paintedMessage(t, 'read-61'), isNotNull);
        expect(_postedReadSequences(fixture), isEmpty);
        expect(reads.unread['cb'], 1);
      } finally {
        await fixture.close(t);
      }
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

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
