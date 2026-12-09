import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/user_activity.dart';
import 'package:raft_flutter/platform/content_coordinator.dart';
import 'package:raft_flutter/platform/desktop_cache_scope.dart';

import 'app_global_server_selector_test.dart' show RootFixture;
import 'chat_focus_receipt_test.dart' show paintedMessage;
import 'desktop_server_window_root_test.dart' show ObjectStartupWindow;

Map<String, dynamic> _message(int seq) => {
  'id': 'startup-$seq',
  'channelId': 'cb',
  'seq': '$seq',
  'senderType': 'user',
  'senderId': 'bob',
  'senderName': 'Bob',
  'content': 'Startup message $seq',
  'createdAt': '2026-12-08T12:00:00Z',
};

typedef _Companion = ({
  RootFixture root,
  NativeContentCoordinator content,
  Completer<Object?> reply,
  Future<void> Function() close,
});

Future<void> _withCompanion(
  WidgetTester t,
  Future<void> Function(_Companion) run,
) async {
  t.binding.resetInternalState();
  const channel = MethodChannel('app.raft/desktop-window');
  const identity = 'companion-startup-fixture';
  final reply = Completer<Object?>();
  var activationRequests = 0;
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) {
    if (call.method == 'directoryIdentity') return Future.value(identity);
    if (call.method == 'isActive') {
      activationRequests++;
      return reply.future;
    }
    return Future.value();
  });
  addTearDown(
    () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      null,
    ),
  );
  final lease = (await t.runAsync(() async {
    final lease = await DesktopOwnedCache.create(
      identify: (_) async => identity,
    );
    await DesktopCacheScope.initializeChild(lease.descriptor);
    return lease;
  }))!;
  final content = NativeContentCoordinator(ownsSystemIntegration: false);
  final root = RootFixture(contentOverride: content);
  var closed = false;

  Future<void> close() async {
    if (closed) return;
    closed = true;
    await root.close(t);
    await content.dockUnread.dispose();
    await root.content.dispose();
    content.notifications.dispose();
  }

  root.overrides['GET /announcements/active'] = (_) => {'announcements': []};
  root.overrides['GET /messages/channel/cb'] = (_) => {
    'messages': [_message(60)],
    'hasMore': false,
    'hasNewer': false,
  };
  const location = '/s/beta/channel/cb';
  try {
    await root.mount(
      t,
      'light',
      1280,
      uri: Uri.parse(location),
      desktopWindows: ObjectStartupWindow(location),
    );
    expect(activationRequests, 1);
    expect(t.binding.lifecycleState, isNull);
    expect(root.workspace(t).navigation.objectWindow, isTrue);
    expect(root.workspace(t).foreground, isFalse);
    expect(paintedMessage(t, 'startup-60'), isNotNull);
    await run((root: root, content: content, reply: reply, close: close));
  } finally {
    if (!reply.isCompleted) reply.complete(false);
    await close();
    expect(await t.runAsync(lease.remove), isTrue);
    RaftUserActivity.forget();
  }
}

List<String> _reads(RootFixture root) => [
  for (final call in root.adapter.calls)
    if (call.method == 'POST' && call.path == '/channels/cb/read')
      '${(call.data as Map)['seq']}',
];

void main() {
  testWidgets(
    'delayed companion activation enables reads without a lifecycle event',
    (t) => _withCompanion(t, (window) async {
      expect(_reads(window.root), isEmpty);
      window.reply.complete(true);
      await window.root.flush(t);
      expect(t.binding.lifecycleState, isNull);
      expect(
        (window.content.appForeground, window.root.workspace(t).foreground),
        (true, true),
      );
      window.root.adapter.calls.clear();
      RaftUserActivity.forget();
      window.root.client.event('message:new', _message(61));
      await window.root.flush(t);
      expect(paintedMessage(t, 'startup-61'), isNotNull);
      expect(_reads(window.root), isEmpty);

      await t.tapAt(
        t.getCenter(find.byKey(const ValueKey('chat-list-channel'))),
        kind: PointerDeviceKind.mouse,
      );
      await window.root.flush(t);
      expect(_reads(window.root), ['61']);
    }),
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  for (final lifecycle in [
    AppLifecycleState.resumed,
    AppLifecycleState.inactive,
  ]) {
    testWidgets(
      'companion lifecycle $lifecycle wins over an opposite activation reply',
      (t) => _withCompanion(t, (window) async {
        final active = lifecycle == AppLifecycleState.resumed;
        t.binding.handleAppLifecycleStateChanged(lifecycle);
        window.reply.complete(!active);
        await window.root.flush(t);
        expect(t.binding.lifecycleState, lifecycle);
        expect(
          (window.content.appForeground, window.root.workspace(t).foreground),
          (active, active),
        );
      }),
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );
  }

  testWidgets(
    'a late activation reply leaves a closed companion inactive',
    (t) => _withCompanion(t, (window) async {
      await window.close();
      window.reply.complete(true);
      await t.pump();
      expect(window.content.appForeground, isFalse);
    }),
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );
}
