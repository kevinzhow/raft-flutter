// "Stay online in the background" (Android): when the foreground service runs
// and what its notification says, the switch in Settings › Notifications, and
// what the app does while its window is gone.
import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/device_preferences.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/notification_settings_view.dart';
import 'package:raft_flutter/platform/account_activity_unread.dart';
import 'package:raft_flutter/platform/battery_optimization.dart';
import 'package:raft_flutter/platform/content_coordinator.dart';
import 'package:raft_flutter/platform/native_notifications.dart';
import 'package:raft_flutter/platform/stay_online.dart';
import 'package:raft_flutter/platform/system_bars.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _channel = MethodChannel('app.raft/stay-online');

class _Client extends RaftClient {
  _Client()
    : super(
        origin: 'https://fixture.example',
        sessionStore: MemorySessionStore(),
      ) {
    user = RaftRecord({'id': 'alice'});
  }
  final stream = StreamController<RaftEvent>.broadcast(sync: true);
  bool online = true;
  int summaries = 0;
  @override
  bool get connected => online;
  @override
  bool get signedIn => user != null;
  @override
  Stream<RaftEvent> get events => stream.stream;
  @override
  Future<List<RaftRecord>> servers() async => [];
  @override
  Future<List<RaftRecord>> accountServers() async => [
    RaftRecord({'id': 's'}),
  ];
  @override
  Future<dynamic> accountUnreadSummary() async {
    summaries++;
    return const [];
  }

  void setOnline(bool value) {
    online = value;
    stream.add(RaftEvent(value ? 'connect' : 'disconnect', null));
  }
}

class _Notifications extends NativeNotificationService {
  _Notifications({this.grant = true, bool allowed = true})
    : super(platform: TargetPlatform.android) {
    available = true;
    initialized = true;
    permitted = allowed;
    enabled = allowed;
  }
  final bool grant;
  int asked = 0;
  @override
  Future<void> initialize() async {}
  @override
  Future<void> bind(String? scope) async {}
  @override
  Future<void> requestEnable(bool next) async {
    asked++;
    permitted = enabled = next && grant;
    notifyListeners();
  }
}

class _Battery extends BatteryOptimization {
  _Battery(this.value) : super(supported: true);
  final bool value;
  @override
  Future<bool?> exempt() async => value;
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late List<MethodCall> calls;
  late bool stopped;
  List<String> sent() => [
    for (final call in calls)
      call.method == 'stop'
          ? 'stop'
          : '${call.method} ${(call.arguments as Map)['title']}',
  ];
  void lifecycle(List<AppLifecycleState> states) =>
      states.forEach(binding.handleAppLifecycleStateChanged);
  void toBackground() => lifecycle(const [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]);
  void toForeground() => lifecycle(const [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    DevicePreferences.reset();
    calls = [];
    stopped = false;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (
      call,
    ) async {
      if (call.method == 'stoppedBySystem') return stopped;
      calls.add(call);
      return true;
    });
    lifecycle(const [AppLifecycleState.resumed]);
  });
  tearDown(() {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, null);
    lifecycle(const [AppLifecycleState.resumed]);
  });

  Future<StayOnline> on({RaftClient? client, bool server = true}) async {
    SharedPreferences.setMockInitialValues({StayOnline.preferenceKey: true});
    final stay = StayOnline(supported: true);
    addTearDown(stay.dispose);
    await stay.init();
    stay
      ..bindServer(server)
      ..bindAccount(client);
    return stay;
  }

  group('service', () {
    test('is off by default; the choice is kept on this device', () async {
      final client = _Client();
      final stay = StayOnline(supported: true);
      addTearDown(stay.dispose);
      await stay.init();
      stay
        ..bindAccount(client)
        ..bindServer(true);
      expect(stay.enabled, isFalse);
      expect(calls, isEmpty);

      await stay.setEnabled(true);
      expect(sent(), ['start Connected']);

      final next = StayOnline(supported: true);
      addTearDown(next.dispose);
      await next.init();
      expect(next.enabled, isTrue);

      await stay.setEnabled(false);
      expect(sent(), ['start Connected', 'stop']);
      final preferences = await SharedPreferences.getInstance();
      expect(preferences.getBool(StayOnline.preferenceKey), isFalse);
    });

    test('needs an account; sign-out stops it', () async {
      final client = _Client();
      final stay = await on();
      expect(calls, isEmpty, reason: 'signed out');
      stay.bindAccount(client);
      expect(sent(), ['start Connected']);
      stay.bindAccount(null);
      expect(sent().last, 'stop');
      client.setOnline(false);
      expect(calls, hasLength(2), reason: 'the old account is not followed');
    });

    test('a scheduled or requested account deletion stops it', () async {
      final client = _Client();
      await on(client: client);
      client.accountDeletion.markRequested(null);
      client.stream.add(const RaftEvent(accountDeletionEventName, null));
      expect(sent(), ['start Connected', 'stop']);
    });

    test('says what the connection is, and only when that changes', () async {
      final client = _Client();
      final stay = await on(client: client, server: false);
      stay.bindServer(true);
      client.setOnline(false);
      for (var i = 0; i < 5; i++) {
        client.stream.add(const RaftEvent('message:new', null));
      }
      client.setOnline(true);
      expect(sent(), [
        'start Not connected',
        'start Connected',
        'start Reconnecting',
        'start Connected',
      ]);
    });

    test('out of sight it updates a running one and never starts', () async {
      final client = _Client();
      final stay = await on(client: client);
      toBackground();
      client.setOnline(false);
      expect(sent(), ['start Connected', 'update Reconnecting']);
      lifecycle(const [AppLifecycleState.detached]);
      client.setOnline(true);
      expect(sent().last, 'update Connected');

      stay.bindAccount(null);
      calls.clear();
      stay.bindAccount(client);
      expect(calls, isEmpty, reason: 'Android refuses a start from here');
      lifecycle(const [AppLifecycleState.resumed]);
      expect(sent(), ['start Connected']);
    });

    test('coming back starts it again, in case Android stopped it', () async {
      await on(client: _Client());
      toBackground();
      toForeground();
      expect(sent(), ['start Connected', 'start Connected']);
    });

    test('"Turn off" in the notification turns the switch off', () async {
      final stay = await on(client: _Client());
      toBackground();
      await binding.defaultBinaryMessenger.handlePlatformMessage(
        _channel.name,
        _channel.codec.encodeMethodCall(const MethodCall('turnedOff')),
        (_) {},
      );
      expect(stay.enabled, isFalse);
      expect(sent().last, 'stop');
      final preferences = await SharedPreferences.getInstance();
      expect(preferences.getBool(StayOnline.preferenceKey), isFalse);
    });

    test('does nothing off Android', () async {
      SharedPreferences.setMockInitialValues({StayOnline.preferenceKey: true});
      final stay = StayOnline(supported: false);
      addTearDown(stay.dispose);
      await stay.init();
      stay
        ..bindAccount(_Client())
        ..bindServer(true);
      await stay.setEnabled(true);
      expect(stay.enabled, isFalse);
      expect(calls, isEmpty);
    });

    test('the app binds account, server and display language', () async {
      SharedPreferences.setMockInitialValues({StayOnline.preferenceKey: true});
      final client = _Client();
      final stay = StayOnline(supported: true);
      addTearDown(stay.dispose);
      final notifications = _Notifications()
        ..localize = (source) => raftChinese[source] ?? source;
      final links = NativeContentCoordinator(
        notifications: notifications,
        links: const Stream.empty(),
        stayOnline: stay,
      );
      await links.init();
      links.bindAccount(client);
      await pumpEventQueue();
      expect(sent(), ['start 未连接']);
      final w = WorkspaceController(client)
        ..server = RaftRecord({'id': 's', 'slug': 'team', 'role': 'owner'});
      addTearDown(w.dispose);
      links.bindWorkspace(w);
      expect(sent().last, 'start 已连接');
      final words = calls.last.arguments as Map;
      expect(words['turnOff'], '关闭');
      expect(words['channelName'], '后台保持在线');
      expect(words['channelDescription'], isNot(contains('Raft is')));
      links.bindWorkspace(null);
      expect(sent().last, 'start 未连接');
      links.bindAccount(null);
      expect(sent().last, 'stop');
      await links.dispose();
      notifications.dispose();
    });
  });

  group('settings', () {
    Future<StayOnline> pump(
      WidgetTester t, {
      bool enabled = false,
      bool exempt = false,
      _Notifications? service,
      Locale? locale,
    }) async {
      SharedPreferences.setMockInitialValues({
        if (enabled) StayOnline.preferenceKey: true,
      });
      final stay = StayOnline(supported: true);
      await t.runAsync(stay.init);
      stay
        ..bindAccount(_Client())
        ..bindServer(true);
      service ??= _Notifications();
      addTearDown(service.dispose);
      addTearDown(stay.dispose);
      await t.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('en'), Locale('zh')],
          theme: raftTheme(),
          home: RaftToastHost(
            child: Scaffold(
              body: SingleChildScrollView(
                child: NotificationSettingsView(
                  service: service,
                  battery: _Battery(exempt),
                  stayOnline: stay,
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      return stay;
    }

    final toggle = find.byKey(const ValueKey('stay-online-switch'));
    final hint = find.byKey(const ValueKey('stay-online-hint'));
    final notice = find.byKey(const ValueKey('battery-optimization-notice'));

    testWidgets('off: points at the switch, not at the battery settings', (
      t,
    ) async {
      final stay = await pump(t, locale: const Locale('zh'));
      expect(t.widget<RaftSwitch>(toggle).value, isFalse);
      expect(find.text('后台保持在线'), findsOneWidget);
      expect(find.text('锁屏后也能马上收到消息。通知栏会有一条固定的静音通知。'), findsOneWidget);
      expect(hint, findsOneWidget);
      expect(notice, findsNothing);

      await t.tap(toggle);
      await t.pumpAndSettle();
      expect(stay.enabled, isTrue);
      expect(sent(), ['start Connected']);
      expect(hint, findsNothing);
      expect(notice, findsOneWidget);
      expect(find.text('如果还是会断开，把 Rafft 设为「不受限制」。'), findsOneWidget);

      await t.tap(toggle);
      await t.pumpAndSettle();
      expect(stay.enabled, isFalse);
      expect(sent().last, 'stop');
      expect(notice, findsNothing);
    });

    final closed = find.byKey(const ValueKey('stay-online-stopped'));

    testWidgets('says so when the phone closed Raft last time', (t) async {
      stopped = true;
      final stay = await pump(
        t,
        enabled: true,
        exempt: true,
        locale: const Locale('zh'),
      );
      expect(closed, findsOneWidget);
      expect(
        find.text('上次在后台时，手机把 Rafft 关掉了。请在手机设置或手机管家里，允许 Rafft 后台运行。'),
        findsOneWidget,
      );

      await t.tap(find.byKey(const ValueKey('stay-online-stopped-ok')));
      await t.pumpAndSettle();
      expect(closed, findsNothing);
      expect(calls.last.method, 'acknowledgeStop');
      expect(stay.enabled, isTrue);

      // Android's side now answers no, also to a page or app opened again.
      stopped = false;
      await pump(t, enabled: true, exempt: true);
      expect(closed, findsNothing);
    });

    testWidgets('the switch clears it too, off and on again', (t) async {
      stopped = true;
      await pump(t, enabled: true, exempt: true);
      expect(closed, findsOneWidget);
      for (final _ in [1, 2]) {
        await t.tap(toggle);
        await t.pumpAndSettle();
        expect(closed, findsNothing);
      }
      expect(calls.where((c) => c.method == 'acknowledgeStop'), hasLength(1));
    });

    testWidgets('on and not optimised: no notice at all', (t) async {
      await pump(t, enabled: true, exempt: true);
      expect(closed, findsNothing);
      expect(t.widget<RaftSwitch>(toggle).value, isTrue);
      expect(hint, findsNothing);
      expect(notice, findsNothing);
    });

    testWidgets('asks for the missing permission and runs without it', (
      t,
    ) async {
      final service = _Notifications(grant: false, allowed: false);
      final stay = await pump(t, service: service);
      await t.tap(toggle);
      await t.pumpAndSettle();
      expect(service.asked, 1);
      expect(service.permitted, isFalse);
      expect(stay.enabled, isTrue);
      expect(sent(), ['start Connected']);

      await t.tap(toggle);
      await t.pumpAndSettle();
      expect(service.asked, 1, reason: 'turning it off asks nothing');
    });

    testWidgets('a granted permission is not asked for again', (t) async {
      final service = _Notifications();
      await pump(t, service: service);
      await t.tap(toggle);
      await t.pumpAndSettle();
      expect(service.asked, 0);
    });

    testWidgets('other platforms have no switch', (t) async {
      final service = NativeNotificationService(platform: TargetPlatform.iOS);
      addTearDown(service.dispose);
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: RaftToastHost(
            child: Scaffold(
              body: SingleChildScrollView(
                child: NotificationSettingsView(service: service),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(toggle, findsNothing);
      expect(hint, findsNothing);
    });
  });

  group('window gone', () {
    int polls(TargetPlatform platform) {
      debugDefaultTargetPlatformOverride = platform;
      try {
        return fakeAsync((async) {
          final client = _Client();
          final unread = AccountActivityUnread()..bindClient(client);
          async.flushMicrotasks();
          toBackground();
          final before = client.summaries;
          async.elapse(const Duration(minutes: 5));
          final polled = client.summaries - before;
          unread.dispose();
          async.flushMicrotasks();
          return polled;
        });
      } finally {
        debugDefaultTargetPlatformOverride = null;
        toForeground();
      }
    }

    test('an Android phone out of sight does not poll the unread counts', () {
      expect(polls(TargetPlatform.android), 0);
      expect(polls(TargetPlatform.linux), greaterThan(5));
    });

    testWidgets('a new window gets the edge-to-edge mode again', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final modes = <Object?>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemChrome.setEnabledSystemUIMode') {
            modes.add(call.arguments);
          }
          return null;
        },
      );
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: const RaftSystemBars(child: SizedBox()),
        ),
      );
      expect(modes, hasLength(1));
      toBackground();
      toForeground();
      expect(modes, hasLength(1), reason: 'the same window');
      toBackground();
      lifecycle(const [AppLifecycleState.detached, AppLifecycleState.resumed]);
      expect(modes, ['SystemUiMode.edgeToEdge', 'SystemUiMode.edgeToEdge']);
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      );
      debugDefaultTargetPlatformOverride = null;
    });
  });
}
