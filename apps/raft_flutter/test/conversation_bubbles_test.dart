// Android conversation bubbles: what goes to the bubble bridge and what stays
// an ordinary notification, the open bubble's own conversation, and the way
// back to where the person was.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/raft_location.dart';
import 'package:raft_flutter/data/raft_navigation_history.dart';
import 'package:raft_flutter/features/mobile_workspace_pages.dart';
import 'package:raft_flutter/features/notification_settings_view.dart';
import 'package:raft_flutter/features/workspace_history_controls.dart'
    show restoreAcceptedLocation;
import 'package:raft_flutter/platform/background_notifications.dart'
    show messageChannelId;
import 'package:raft_flutter/platform/background_inbox.dart'
    show conversationNotificationId;
import 'package:raft_flutter/platform/battery_optimization.dart';
import 'package:raft_flutter/platform/content_coordinator.dart';
import 'package:raft_flutter/platform/conversation_bubbles.dart';
import 'package:raft_flutter/platform/native_notifications.dart';
import 'package:raft_flutter/platform/stay_online.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'chat_focus_receipt_test.dart' show paintedMessage;
import 'flutter_test_config.dart' show leakDebt;
import 'native_notifications_test.dart' show NotificationPluginFixture;
import 'notification_tap_navigation_test.dart' show notificationRoutes;
import 'workspace_source_location_contract_test.dart'
    show LocalNotifications, frames, mountPage, pageFixture;

const _channel = MethodChannel('app.raft/bubbles');
const _scope = 'https://example.invalid\nalice\ns1';

class _Android extends AndroidFlutterLocalNotificationsPlugin {
  _Android(this.plugin);
  final _Plugin plugin;
  final channels = <String>[];
  @override
  Future<bool?> areNotificationsEnabled() async => true;
  @override
  Future<bool?> requestNotificationsPermission() async => true;
  @override
  Future<void> createNotificationChannel(
    AndroidNotificationChannel channel,
  ) async => channels.add(channel.id);
  @override
  Future<List<ActiveNotification>> getActiveNotifications() async => [
    for (final id in plugin.active) ActiveNotification(id: id),
  ];
}

class _Plugin extends NotificationPluginFixture {
  _Plugin() {
    initialized.complete(true);
    android = _Android(this);
  }

  /// Every notification on the screen, the bridge's too.
  final active = <int>{};
  final cancelled = <int>[];

  @override
  Future<void> cancel({required int id, String? tag}) async {
    cancelled.add(id);
    active.remove(id);
  }

  @override
  Future<void> cancelAll() async => active.clear();
}

/// The Android side.
class _Bridge {
  _Bridge(this.plugin) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
          calls.add(call.method);
          switch (call.method) {
            case 'supported':
              return supported;
            case 'allowed':
              return allowed;
            case 'show':
              if (refuses) throw PlatformException(code: 'bubble');
              final notification = call.arguments as Map;
              shown.add(notification);
              plugin?.active.add(notification['id'] as int);
              return true;
            case 'showOnly':
              launcher.add((call.arguments as Map)['server'] as String);
            case 'current':
              return current;
            case 'openSettings' || 'openApp':
              return true;
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_channel, null),
    );
  }
  final _Plugin? plugin;
  final calls = <String>[];
  final shown = <Map<Object?, Object?>>[];

  /// The servers whose conversations stayed under the launcher's icon.
  final launcher = <String>[];
  bool supported = true, allowed = true, refuses = false;

  /// The bubble that started the app.
  Map<String, String>? current;

  /// What Android tells: a bubble opened or closed.
  Future<void> tell(String method, [Object? arguments]) =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage(
            _channel.name,
            _channel.codec.encodeMethodCall(MethodCall(method, arguments)),
            (_) {},
          );
}

String _payload(String uri) => jsonEncode({
  'origin': 'https://example.invalid',
  'principal': 'alice',
  'serverId': 's1',
  'uri': uri,
});
final _dm = _payload('raft://v1/servers/s1/dms/d1/messages/m1');
final _general = _payload('raft://v1/servers/s1/channels/c2/messages/m2');
const _bob = (id: 'bob', type: 'user', name: 'Bob');

Future<(NativeNotificationService, _Plugin, _Bridge)> _service() async {
  SharedPreferences.setMockInitialValues({});
  final plugin = _Plugin(), bridge = _Bridge(plugin);
  final service = NativeNotificationService(
    plugin: plugin,
    platform: TargetPlatform.android,
    bubbles: ConversationBubbles(supported: true),
  )..deliveryAllowed = (() => true);
  addTearDown(service.dispose);
  await service.initialize();
  await service.bind(_scope);
  await service.requestEnable(true);
  expect(service.enabled, isTrue);
  return (service, plugin, bridge);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  leakDebt(const ['LocalNotifications']);

  group('posting', () {
    test('not allowed: the ordinary notification, nothing else', () async {
      final (service, plugin, bridge) = await _service();
      bridge.allowed = false;
      await service.show(title: 'Bob', body: 'hi', payload: _dm, sender: _bob);
      expect(plugin.sent, contains(_dm));
      expect(bridge.shown, isEmpty);
    });

    test('allowed: the bubble replaces it, same id, count and group', () async {
      final (service, plugin, bridge) = await _service();
      await service.show(
        title: 'Bob',
        body: 'hi',
        payload: _dm,
        unread: 3,
        sender: _bob,
      );
      expect(plugin.sent, isNot(contains(_dm)));
      expect((plugin.android! as _Android).channels, [messageChannelId]);
      expect(bridge.shown.single, {
        'id': conversationNotificationId(_scope, 'd1'),
        'conversation': 'd1',
        'server': 's1',
        'channel': messageChannelId,
        'title': 'Bob',
        'body': 'hi',
        'payload': _dm,
        'sender': 'Bob',
        'senderId': 'bob',
        'icon': null,
        'senderIcon': null,
        'groupConversation': false,
        'group': isNotNull,
        'number': 3,
        'subText': '3 unread',
        'onlyAlertOnce': false,
      });
      // A channel's message names its sender through MessagingStyle.
      await service.show(
        title: '#general',
        body: 'Bob: look',
        payload: _general,
        sender: _bob,
      );
      expect(bridge.shown.last['groupConversation'], isTrue);
      expect(bridge.shown.last['body'], 'look');
    });

    test('refused by the phone: the ordinary notification', () async {
      final (service, plugin, bridge) = await _service();
      bridge.refuses = true;
      await service.show(title: 'Bob', body: 'hi', payload: _dm, sender: _bob);
      expect(plugin.sent, contains(_dm));
    });

    test('restored without an alert or without a sender: no bubble', () async {
      final (service, plugin, bridge) = await _service();
      await service.show(
        title: 'Bob',
        body: 'hi',
        payload: _dm,
        quiet: true,
        sender: _bob,
      );
      await service.show(title: 'Task', body: 'done', payload: _general);
      expect(bridge.shown, isEmpty);
      expect(plugin.sent, containsAll([_dm, _general]));
    });
  });

  test('reading in the open bubble removes its notification on close; others at once', () async {
    final (service, plugin, bridge) = await _service();
    for (final (title, payload) in [('Bob', _dm), ('#general', _general)]) {
      await service.show(
        title: title,
        body: 'hi',
        payload: payload,
        sender: _bob,
      );
    }
    final dm = conversationNotificationId(_scope, 'd1');
    final general = conversationNotificationId(_scope, 'c2');
    expect(plugin.active, containsAll([dm, general]));
    service.bubbleOpened(_dm);
    plugin.cancelled.clear();
    await service.cancelConversations(['d1', 'c2']);
    expect(plugin.cancelled, [general]);
    expect(plugin.active, contains(dm));
    service.bubbleClosed();
    await service.cancelConversations(const []);
    await pumpEventQueue();
    expect(plugin.cancelled, contains(dm));
    expect(plugin.active, isNot(contains(dm)));
    expect(bridge.calls, isNot(contains('forget')));
  });

  test('a message after reading keeps the open bubble', () async {
    final (service, plugin, _) = await _service();
    Future<void> post() =>
        service.show(title: 'Bob', body: 'hi', payload: _dm, sender: _bob);
    await post();
    service.bubbleOpened(_dm);
    await service.cancelConversations(['d1']);
    await post();
    service.bubbleClosed();
    await pumpEventQueue();
    expect(plugin.active, contains(conversationNotificationId(_scope, 'd1')));
  });

  test('a count refresh does not take the place of the open bubble', () async {
    final (service, plugin, bridge) = await _service();
    await service.show(title: 'Bob', body: 'hi', payload: _dm, sender: _bob);
    service.bubbleOpened(_dm);
    await service.cancelConversations(['d1']);
    // A file picker covers the bubble: Raft counts as in the background, and
    // the unread rows come back quietly.
    await service.show(title: 'Bob', body: 'hi', payload: _dm, quiet: true);
    expect(plugin.sent, isNot(contains(_dm)));
    await service.show(title: 'Bob', body: 'new', payload: _dm, sender: _bob);
    expect(bridge.shown.last['body'], 'new');
    service.bubbleClosed();
    await service.show(title: 'Bob', body: 'new', payload: _dm, quiet: true);
    expect(bridge.shown, hasLength(3));
  });

  test('a bubble that started the app stays while the old ones go', () async {
    SharedPreferences.setMockInitialValues({});
    final plugin = _Plugin(), bridge = _Bridge(plugin);
    bridge.current = {'conversation': 'd1', 'payload': _dm};
    final dm = conversationNotificationId(_scope, 'd1');
    final general = conversationNotificationId(_scope, 'c2');
    final summary = conversationNotificationId(_scope, 'summary');
    plugin.active.addAll([dm, general, summary]);
    final service = NativeNotificationService(
      plugin: plugin,
      platform: TargetPlatform.android,
      bubbles: ConversationBubbles(supported: true),
    );
    addTearDown(service.dispose);
    await service.initialize();
    expect(plugin.active, {dm, summary}, reason: 'no account yet');
    await service.bind(_scope);
    expect(plugin.active, {dm, summary});
    service.bubbleClosed();
    await pumpEventQueue();
    expect(plugin.active, isEmpty);
  });

  test('a bubble that started the app: another notice going takes neither the bubble nor its group, reading takes it on close', () async {
    SharedPreferences.setMockInitialValues({});
    final plugin = _Plugin(), bridge = _Bridge(plugin);
    bridge.current = {'conversation': 'd1', 'payload': _dm};
    final dm = conversationNotificationId(_scope, 'd1');
    final summary = conversationNotificationId(_scope, 'summary');
    plugin.active.addAll([dm, summary]);
    final service = NativeNotificationService(
      plugin: plugin,
      platform: TargetPlatform.android,
      bubbles: ConversationBubbles(supported: true),
    )..deliveryAllowed = (() => true);
    addTearDown(service.dispose);
    await service.initialize();
    await service.bind(_scope);
    await service.requestEnable(true);
    await service.show(title: '#general', body: 'hi', payload: _general);
    await service.cancelConversations(['c2', 'd1']);
    expect(plugin.active, containsAll([dm, summary]));
    service.bubbleClosed();
    await service.idle;
    expect(plugin.active, isEmpty);
  });

  test('the launcher keeps the open server\'s conversations only', () async {
    final (service, _, bridge) = await _service();
    expect(bridge.launcher, ['s1'], reason: 'an earlier run left others');
    await service.bind('https://example.invalid\nalice\ns2');
    expect(bridge.launcher, ['s1', 's2']);
  });

  test('signed out while its picture loads: nothing is posted', () async {
    final (service, plugin, bridge) = await _service();
    final picture = Completer<Never>();
    final asked = Completer<void>();
    service.bubbles.art = (_, _) {
      asked.complete();
      return picture.future;
    };
    final showing = service.show(
      title: 'Bob',
      body: 'hi',
      payload: _dm,
      sender: _bob,
    );
    await asked.future;
    final out = service.bindAuthenticatedWorkspace(null);
    unawaited(service.bubbles.forget());
    picture.completeError(TimeoutException('slow'));
    await (showing, out).wait;
    expect(bridge.shown, isEmpty);
    expect(plugin.sent, isNot(contains(_dm)));
    expect(plugin.active, isEmpty);
  });

  test('signing out removes the open bubble too', () async {
    SharedPreferences.setMockInitialValues({});
    final plugin = _Plugin();
    _Bridge(plugin);
    final service = NativeNotificationService(
      plugin: plugin,
      platform: TargetPlatform.android,
      bubbles: ConversationBubbles(supported: true),
    );
    addTearDown(service.dispose);
    await service.initialize();
    await service.bind(_scope);
    plugin.active.add(conversationNotificationId(_scope, 'd1'));
    service.bubbleOpened(_dm);
    await service.bind(null);
    expect(plugin.active, isEmpty);
  });

  testWidgets(
    'an open bubble shows its conversation alone, then the person is back where they were',
    (t) async {
      final (w, api) = await pageFixture(t, section: 'chat');
      notificationRoutes(w, api);
      final bridge = _Bridge(null);
      final bubbles = ConversationBubbles(supported: true);
      final previous = ConversationBubbles.instance;
      ConversationBubbles.instance = bubbles;
      addTearDown(() => ConversationBubbles.instance = previous);
      final n = LocalNotifications();
      final coordinator = NativeContentCoordinator(
        notifications: n,
        links: const Stream.empty(),
      );
      await t.runAsync(coordinator.init);
      coordinator.bindWorkspace(w);
      await mountPage(t, w, false, width: 390, height: 640);
      final before = w.location, entries = w.navigation.entries.length;

      await bridge.tell('opened', {
        'conversation': 'c2',
        'payload': jsonEncode({
          'origin': w.client.origin,
          'principal': w.client.user!.id,
          'serverId': 's1',
          'uri': 'raft://v1/servers/s1/channels/c2/messages/m2',
        }),
      });
      for (var i = 0; i < 30; i++) {
        await frames(t, () {});
      }
      expect(paintedMessage(t, 'm2'), isNotNull);
      expect(w.navigation.objectWindow, isTrue);
      // One page: Back is Android's, and closes the bubble.
      expect(mobilePageStack(w.navigation), [w.location]);
      expect(find.byType(RaftChannelHeader), findsOneWidget);
      expect(
        t.widget<RaftChannelHeader>(find.byType(RaftChannelHeader)).onBack,
        isNull,
      );
      // The name keeps the room: one button, the rest behind it.
      final header = find.byType(RaftChannelHeader);
      expect(
        find.descendant(
          of: header,
          matching: find.byType(RaftThreadOverflowAction),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: header,
          matching: find.byTooltip('Search This Channel'),
        ),
        findsNothing,
      );
      await t.tap(find.byKey(const Key('bubble-header-menu')));
      for (var i = 0; i < 5; i++) {
        await frames(t, () {});
      }
      expect(find.text('Search'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);
      // The next start does not open at the bubble's conversation.
      expect(coordinator.placeOf(w), before.uri);
      await t.tap(find.text('Open in Rafft'));
      await frames(t, () {});
      expect(bridge.calls, contains('openApp'));
      expect(bubbles.leaveFor?.path, w.location.uri.path);
      bubbles.leaveFor = null;

      await bridge.tell('closed', {'conversation': 'c2'});
      await frames(t, () {});
      expect(w.navigation.objectWindow, isFalse);
      // Raft's own window is there again.
      t.view.physicalSize = const Size(390, 844);
      for (var i = 0; i < 5; i++) {
        await frames(t, () {});
      }
      expect(w.navigation.objectWindow, isFalse);
      expect(w.location, before);
      expect(w.navigation.index, entries - 1);
      await t.runAsync(coordinator.dispose);
      await t.pumpWidget(const SizedBox());
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'a notification that opens Raft after a bubble opens its own conversation',
    (t) async {
      final (w, api) = await pageFixture(t, section: 'chat');
      notificationRoutes(w, api);
      final bridge = _Bridge(null);
      final previous = ConversationBubbles.instance;
      ConversationBubbles.instance = ConversationBubbles(supported: true);
      addTearDown(() => ConversationBubbles.instance = previous);
      final n = LocalNotifications();
      final coordinator = NativeContentCoordinator(
        notifications: n,
        links: const Stream.empty(),
      );
      await t.runAsync(coordinator.init);
      coordinator.bindWorkspace(w);
      await mountPage(t, w, false, width: 390, height: 640);
      final before = w.location, index = w.navigation.index;
      String payload(String uri) => jsonEncode({
        'origin': w.client.origin,
        'principal': w.client.user!.id,
        'serverId': 's1',
        'uri': uri,
      });
      Future<void> settle(int turns) async {
        for (var i = 0; i < turns; i++) {
          await frames(t, () {});
        }
      }

      await bridge.tell('opened', {
        'conversation': 'c2',
        'payload': payload('raft://v1/servers/s1/channels/c2/messages/m2'),
      });
      await settle(20);
      await bridge.tell('closed', {'conversation': 'c2'});
      // The tap comes before Raft's window has its own size.
      n.onTap!(payload('raft://v1/servers/s1/channels/c2/messages/m2'));
      await settle(5);
      t.view.physicalSize = const Size(390, 844);
      await settle(20);
      expect(w.location.entityId, 'c2');
      expect(paintedMessage(t, 'm2'), isNotNull);
      // Back goes to the place from before the bubble.
      expect(w.navigation.index, index + 1);
      expect(w.navigation.entries[index], before);
      await t.runAsync(coordinator.dispose);
      await t.pumpWidget(const SizedBox());
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'a bubble that starts the app shows its conversation, not the last place',
    (t) async {
      final (w, api) = await pageFixture(t, section: 'chat');
      notificationRoutes(w, api);
      _Bridge(null).current = {
        'conversation': 'c2',
        'payload': jsonEncode({
          'origin': w.client.origin,
          'principal': w.client.user!.id,
          'serverId': 's1',
          'uri': 'raft://v1/servers/s1/channels/c2/messages/m2',
        }),
      };
      final previous = ConversationBubbles.instance;
      ConversationBubbles.instance = ConversationBubbles(supported: true);
      addTearDown(() => ConversationBubbles.instance = previous);
      final coordinator = NativeContentCoordinator(
        notifications: LocalNotifications(),
        links: const Stream.empty(),
      );
      await t.runAsync(coordinator.init);
      // As the app root does it: bind, then restore, in one turn.
      final last = w.location;
      w.navigation.navigate(
        RaftLocation.at(serverSlug: last.serverSlug, route: RaftRoute.home),
        kind: RaftNavigationKind.replace,
      );
      coordinator.bindWorkspace(w);
      restoreAcceptedLocation(w, last.uri);
      await mountPage(t, w, false, width: 390, height: 640);
      for (var i = 0; i < 30; i++) {
        await frames(t, () {});
      }
      expect(paintedMessage(t, 'm2'), isNotNull);
      expect(w.navigation.objectWindow, isTrue);
      expect(coordinator.placeOf(w), last.uri);

      await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage(
            'app.raft/bubbles',
            const StandardMethodCodec().encodeMethodCall(
              const MethodCall('closed'),
            ),
            (_) {},
          );
      t.view.physicalSize = const Size(390, 844);
      for (var i = 0; i < 5; i++) {
        await frames(t, () {});
      }
      expect(w.location, last);
      await t.runAsync(coordinator.dispose);
      await t.pumpWidget(const SizedBox());
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    },
  );

  group('settings row', () {
    Future<void> pump(WidgetTester t, _Bridge bridge) async {
      SharedPreferences.setMockInitialValues({});
      final service = NativeNotificationService(
        plugin: _Plugin(),
        platform: TargetPlatform.android,
        bubbles: ConversationBubbles(supported: true),
      );
      addTearDown(service.dispose);
      final stay = StayOnline(supported: false);
      addTearDown(stay.dispose);
      await t.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('en'), Locale('zh')],
          theme: raftTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: NotificationSettingsView(
                service: service,
                battery: BatteryOptimization(supported: false),
                stayOnline: stay,
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
    }

    testWidgets('opens the system page and follows its switch', (t) async {
      final bridge = _Bridge(null)..allowed = false;
      await pump(t, bridge);
      expect(find.text('聊天气泡'), findsOneWidget);
      RaftBadge status() =>
          t.widget(find.byKey(const ValueKey('chat-bubbles-status')));
      expect(status().label, '未启用');
      await t.tap(find.text('打开气泡设置'));
      await t.pumpAndSettle();
      expect(bridge.calls, contains('openSettings'));
      bridge.allowed = true;
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpAndSettle();
      expect(status().label, '已开启');
    });

    testWidgets('a phone without bubbles has no row', (t) async {
      await pump(t, _Bridge(null)..supported = false);
      expect(find.text('聊天气泡'), findsNothing);
    });
  });
}
