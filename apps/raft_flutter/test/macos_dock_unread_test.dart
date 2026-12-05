import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/platform/macos_dock_unread.dart';

import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:dio/dio.dart';

class _Client extends RaftClient {
  _Client()
    : super(
        origin: 'https://fixture.invalid',
        sessionStore: MemorySessionStore(),
      ) {
    user = RaftRecord({'id': 'alice'});
    selectServer('s1');
  }
  @override
  Future<dynamic> accountUnreadSummary() => get('/servers/unread-summary');
  @override
  bool get signedIn => user != null;
  final ingress = StreamController<RaftEvent>.broadcast(sync: true);
  @override
  Stream<RaftEvent> get events => ingress.stream;
  @override
  Future<void> dispose() async {
    await ingress.close();
    await super.dispose();
  }

  List<RaftRecord> Function()? memberRead;
  @override
  Future<List<RaftRecord>> accountServers() async =>
      memberRead?.call() ??
      [
        RaftRecord({'id': 's1'}),
      ];
  int? inboxTotal;
  FutureOr<dynamic> Function() summaryRead = () => [];
  @override
  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async =>
      path == '/servers/unread-summary'
      ? await summaryRead()
      : {'items': [], if (inboxTotal != null) 'totalUnreadCount': inboxTotal};
}

(WorkspaceController, _Client) fixture() {
  final client = _Client();
  final w = WorkspaceController(client)
    ..server = RaftRecord({'id': 's1', 'role': 'owner'});
  client.memberRead = () => w.servers.isEmpty ? [w.server!] : w.servers;
  w.activityUnread;
  addTearDown(w.dispose);
  return (w, client);
}

Map<String, Object> summary(String id, int count) => {
  'serverId': id,
  'unreadCount': 1000,
  'activityUnreadCount': count,
};

Future<void> run(Future<void> Function() action) => action();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Windows tray sums the member servers\' summary and clears on logout',
    () async {
      final (w, api) = fixture();
      w.servers = [
        w.server!,
        RaftRecord({'id': 's2', 'role': 'member'}),
      ];
      api.summaryRead = () => [
        summary('s1', 10),
        summary('s2', 3),
        summary('revoked', 90),
      ];
      final writes = <int>[];
      final badge = MacOSDockUnread(
        platform: TargetPlatform.windows,
        write: (count) async => writes.add(count),
      );
      addTearDown(badge.dispose);
      expect(badge.supported, isTrue);
      badge.bind(w);
      await badge.refresh();
      await badge.settled;
      expect(writes.last, 13);
      w.activityUnread.acceptWindow({
        'items': [],
        'totalUnreadCount': 2,
      }, scope: w.activityUnread.scope);
      await badge.settled;
      expect(writes.last, 13, reason: 'the open server\'s window is in-app');
      w.servers.removeWhere((server) => server.id == 's2');
      w.notifyListeners();
      await badge.settled;
      expect(writes.last, 10);
      api.user = null;
      w.notifyListeners();
      await badge.settled;
      expect(writes.last, 0);
    },
  );
  test('the icon badge counts what the server counted, not a live system '
      'line the reader caused', () async {
    final (w, api) = fixture();
    api.summaryRead = () => [summary('s1', 0)];
    final writes = <int>[];
    final badge = MacOSDockUnread(
      platform: TargetPlatform.macOS,
      write: (count) async => writes.add(count),
    );
    addTearDown(badge.dispose);
    final store = w.activityUnread..start();
    addTearDown(store.dispose);
    await run(() async {
      badge.bind(w);
      await badge.refresh();
      await badge.settled;
    });
    // Away from the app: the Activity re-read that would bring the server's
    // count back is owed, not sent (InboxBackgroundRefresh waits while
    // hidden), so whatever the badge paints now is what the reader comes back
    // to.
    final binding = TestWidgetsFlutterBinding.instance;
    binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    addTearDown(
      () => binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed),
    );
    store.acceptWindow(
      {
        'items': [
          {
            'kind': 'channel',
            'channelId': 'c1',
            'lastMessageId': 'm6',
            'latestActivitySeq': '6',
            'unreadCount': 0,
            'hasMention': false,
          },
        ],
        'hasMore': false,
        'totalUnreadCount': 0,
      },
      scope: store.scope,
      firstPage: true,
    );
    await badge.settled;
    expect(writes.last, 0);

    // "alice joined the channel": a system line whose causal actor is the
    // reader. The server never counts it for her (THE unread rule,
    // packages/server/src/services/inboxUnreadEligibility.ts), so no local
    // patch may count it either, and the number the icon shows stays the
    // served one. Web reaches the same badge from the other side: it is the
    // server's activityUnreadCount and nothing else
    // (packages/web/src/notifications/badge.ts computeNotificationBadge).
    api.ingress.add(
      const RaftEvent('message:new', {
        'id': 'm7',
        'channelId': 'c1',
        'seq': 7,
        'senderId': 'system',
        'senderType': 'user',
        'messageType': 'system',
        'causalActorType': 'user',
        'causalActorId': 'alice',
        'systemSubtype': 'channel.member_joined',
        'content': 'alice joined the channel',
        'mentions': <Map<String, String>>[],
      }),
    );
    await badge.settled;
    expect(
      writes,
      isNot(contains(1)),
      reason:
          'a system line the server does not count leaves the Activity '
          'total alone, so the badge stays on the served number',
    );
    expect(writes.last, 0);
  });
  test('away from the app, a dozen-plus system and old messages patched '
      'into Activity never reach the icon badge: it shows the server '
      'summary only', () async {
    final (w, api) = fixture();
    var served = 2;
    api.summaryRead = () => [summary('s1', served)];
    final writes = <int>[];
    final badge = MacOSDockUnread(
      platform: TargetPlatform.macOS,
      write: (count) async => writes.add(count),
    );
    addTearDown(badge.dispose);
    final store = w.activityUnread..start();
    addTearDown(store.dispose);
    badge.bind(w);
    await badge.refresh();
    await badge.settled;
    expect(writes.last, 2);
    final binding = TestWidgetsFlutterBinding.instance;
    binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    addTearDown(
      () => binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed),
    );
    store.acceptWindow(
      {
        'items': [
          {
            'kind': 'channel',
            'channelId': 'c1',
            'lastMessageId': 'm10',
            'latestActivitySeq': '10',
            'unreadCount': 2,
            'hasMention': false,
          },
        ],
        'hasMore': false,
        'totalUnreadCount': 2,
      },
      scope: store.scope,
      firstPage: true,
    );
    await badge.settled;
    // While the reader is away, thirteen lines arrive live: join and leave
    // notices and older messages replayed into the room. The client cannot
    // tell which of them the server counts; the Activity page patches its
    // row as Web's does.
    for (var seq = 11; seq <= 23; seq++) {
      api.ingress.add(
        RaftEvent('message:new', {
          'id': 'm$seq',
          'channelId': 'c1',
          'seq': seq,
          'senderId': 'bob',
          'senderType': 'user',
          'content': 'line $seq',
          'mentions': <Map<String, String>>[],
        }),
      );
    }
    await badge.settled;
    expect(
      store.totalUnreadCount,
      greaterThan(2),
      reason: 'the in-app Activity count keeps its live deltas',
    );
    // Web's badge is the server's activityUnreadCount and nothing else
    // (packages/web/src/notifications/badge.ts computeNotificationBadge,
    // written only by loadServerUnreadSummary).
    expect(writes, everyElement(lessThanOrEqualTo(2)));
    served = 0;
    await badge.refresh();
    await badge.settled;
    expect(writes.last, 0, reason: 'a summary re-read is what moves it');
  });
  test('a read saved on another device re-reads the summary the badge '
      'shows', () async {
    final (w, api) = fixture();
    var served = 14;
    api.summaryRead = () => [summary('s1', served)];
    final writes = <int>[];
    final badge = MacOSDockUnread(
      platform: TargetPlatform.macOS,
      write: (count) async => writes.add(count),
    );
    addTearDown(badge.dispose);
    badge.bind(w);
    await badge.refresh();
    await badge.settled;
    expect(writes.last, 14);
    // Web serverUnreadSummaryRefresh: a read frame (single or bulk) reads
    // the summary again 300 ms later.
    served = 9;
    api.ingress.add(
      const RaftEvent('read_state:updated', {
        'serverId': 's1',
        'scopeId': 'c1',
        'readStateVersion': 3,
      }),
    );
    await Future<void>.delayed(const Duration(milliseconds: 400));
    await badge.settled;
    expect(writes.last, 9);
    served = 0;
    api.ingress.add(const RaftEvent('read_state:updated_bulk', {}));
    await Future<void>.delayed(const Duration(milliseconds: 400));
    await badge.settled;
    expect(writes.last, 0);
  });
  test(
    'Dock totals known servers once; reads, foreground and revocation',
    () async {
      final (w, api) = fixture();
      w.servers = [
        w.server!,
        RaftRecord({'id': 's2', 'role': 'member'}),
      ];
      api.summaryRead = () => [
        summary('s1', 10),
        summary('s2', 3),
        summary('not-a-member', 90),
      ];
      final writes = <int>[];
      final badge = MacOSDockUnread(
        platform: TargetPlatform.macOS,
        write: (count) async => writes.add(count),
      );
      addTearDown(badge.dispose);
      await run(() async {
        badge.bind(w);
        await badge.refresh();
        await badge.settled;
      });
      expect(writes.last, 13);
      // Neither Chat counts nor the open server's Activity window reach the
      // app badge: it is the server's summary only.
      w.conversationReads.unread['c1'] = 999;
      w.activityUnread.acceptWindow({
        'items': [],
        'totalUnreadCount': 2,
      }, scope: w.activityUnread.scope);
      await badge.settled;
      expect(writes.last, 13);
      w.setForeground(false);
      w.setForeground(true);
      w.notifyListeners();
      await badge.settled;
      expect(writes.last, 13, reason: 'activation is not a read receipt');
      api.summaryRead = () => [summary('s1', 0), summary('s2', 3)];
      await badge.refresh();
      await badge.settled;
      expect(writes.last, 3);
      w.servers.removeWhere((server) => server.id == 's2');
      w.notifyListeners();
      await badge.settled;
      expect(
        writes.last,
        0,
        reason: 'revoked membership cannot retain an app badge',
      );
    },
  );

  test(
    'Dock ignores late account/role receipts and clears on retirement',
    () async {
      final (w, api) = fixture();
      final old = Completer<dynamic>();
      api.summaryRead = () => old.future;
      final writes = <int>[];
      final badge = MacOSDockUnread(
        platform: TargetPlatform.macOS,
        write: (count) async => writes.add(count),
      );
      addTearDown(badge.dispose);
      badge.bind(w);
      late Future<void> pending;
      await run(() async {
        pending = badge.refresh();
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      badge.bind(null);
      await run(() async {
        old.complete([summary('s1', 78)]);
        await pending;
        await badge.settled;
      });
      expect(writes.last, 0);
      expect(writes, isNot(contains(78)));
      api.summaryRead = () => [summary('s1', 4)];
      await run(() async {
        badge.bind(w);
        await badge.refresh();
        await badge.settled;
      });
      expect(writes.last, 4);
      w.client.user = null;
      w.notifyListeners();
      await badge.settled;
      expect(writes.last, 0);
    },
  );

  test(
    'Dock preserves accepted unread on refresh error; permission independent',
    () async {
      final (w, api) = fixture();
      api.summaryRead = () => [summary('s1', 6)];
      final writes = <int>[];
      final badge = MacOSDockUnread(
        platform: TargetPlatform.macOS,
        write: (count) async => writes.add(count),
      );
      addTearDown(badge.dispose);
      await run(() async {
        badge.bind(w);
        await badge.refresh();
        await badge.settled;
      });
      api.summaryRead = () => throw StateError('offline');
      await run(() async {
        await badge.refresh();
        await badge.settled;
      });
      expect(writes.last, 6);
      await badge.dispose();
      expect(writes.last, 0);
    },
  );

  test(
    'Queued native writes cannot restore retired unread; failed writes retry',
    () async {
      final (w, api) = fixture();
      api.summaryRead = () => [summary('s1', 7)];
      final held = Completer<void>(), writes = <int>[];
      var block = true;
      final badge = MacOSDockUnread(
        platform: TargetPlatform.macOS,
        write: (count) async {
          if (block && count == 7) {
            await held.future;
          }
          writes.add(count);
        },
      );
      addTearDown(badge.dispose);
      await run(() async {
        badge.bind(w);
        await badge.refresh();
        await Future<void>.delayed(Duration.zero);
      });
      badge.bind(null);
      await run(() async {
        block = false;
        held.complete();
        await badge.settled;
      });
      expect(writes.last, 0);
      var fail = true;
      final retried = <int>[];
      final retry = MacOSDockUnread(
        platform: TargetPlatform.macOS,
        write: (count) async {
          if (fail) throw PlatformException(code: 'temporary');
          retried.add(count);
        },
      );
      addTearDown(retry.dispose);
      await run(() async {
        retry.bind(w);
        await retry.refresh();
        await retry.settled;
      });
      fail = false;
      await run(() async {
        retry.bind(w);
        await retry.settled;
      });
      expect(retried.last, 7);
    },
  );

  test(
    'Socket arrival and persisted read refresh cross-server totals',
    () async {
      final (w, client) = fixture();
      w.servers = [
        w.server!,
        RaftRecord({'id': 's2'}),
      ];
      var other = 1;
      client.summaryRead = () => [summary('s1', 0), summary('s2', other)];
      final writes = <int>[];
      final badge = MacOSDockUnread(
        platform: TargetPlatform.macOS,
        write: (count) async => writes.add(count),
      );
      addTearDown(badge.dispose);
      badge.bind(w);
      await badge.refresh();
      await badge.settled;
      expect(writes.last, 1);
      other = 4;
      client.ingress.add(
        RaftEvent('message:new', {'serverId': 's2', 'channelId': 'c2'}),
      );
      await Future<void>.delayed(const Duration(milliseconds: 190));
      await badge.settled;
      expect(writes.last, 4);
      other = 0;
      final response = Response<dynamic>(
        requestOptions: RequestOptions(
          path: '/channels/c2/read-all',
          method: 'POST',
        ),
        data: {},
      );
      for (final interceptor in List<Interceptor>.of(
        client.http.interceptors,
      )) {
        interceptor.onResponse(response, ResponseInterceptorHandler());
      }
      await Future<void>.delayed(const Duration(milliseconds: 190));
      await badge.settled;
      expect(writes.last, 0);
    },
  );

  test('Role change rejects late summary; periodic reconciliation stops on dispose', () async {
    final (w, client) = fixture();
    final old = Completer<dynamic>();
    client.summaryRead = () => old.future;
    final writes = <int>[];
    final badge = MacOSDockUnread(
      platform: TargetPlatform.macOS,
      write: (count) async => writes.add(count),
      refreshInterval: const Duration(milliseconds: 30),
    );
    addTearDown(badge.dispose);
    badge.bind(w);
    final pending = badge.refresh();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    var reads = 0;
    client.summaryRead = () {
      reads++;
      return [summary('s1', 2)];
    };
    client.inboxTotal = 2;
    w.server = RaftRecord({'id': 's1', 'role': 'member'});
    w.notifyListeners();
    old.complete([summary('s1', 87)]);
    await pending;
    await Future<void>.delayed(const Duration(milliseconds: 75));
    await badge.settled;
    expect(writes.last, 2);
    expect(writes, isNot(contains(87)));
    expect(reads, greaterThanOrEqualTo(2));
    await badge.dispose();
    final retired = reads;
    await Future<void>.delayed(const Duration(milliseconds: 70));
    expect(reads, retired);
    expect(writes.last, 0);
  });

  test('macOS method channel receives zero and positive counts; hosts without an icon badge untouched', () async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('app_badge_plus'), (
          call,
        ) async {
          calls.add(call);
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('app_badge_plus'),
            null,
          ),
    );
    final (w, api) = fixture();
    api.summaryRead = () => [summary('s1', 105)];
    final mac = MacOSDockUnread(platform: TargetPlatform.macOS);
    addTearDown(mac.dispose);
    await run(() async {
      mac.bind(null);
      await mac.settled;
      mac.bind(w);
      await mac.refresh();
      await mac.settled;
    });
    expect(calls.first.arguments, {'count': 0});
    expect(calls.last.method, 'updateBadge');
    expect(calls.last.arguments, {'count': 105});
    // Android launchers count notifications; Windows/Linux have no icon badge.
    final other = MacOSDockUnread(platform: TargetPlatform.android);
    final length = calls.length;
    other.bind(w);
    await other.dispose();
    expect(calls.length, length);
  });
}
