// Object windows (Web 1.45 objectWindowFocusWiring.ts restoreOpenerFocus,
// chatObjectWindowFlag.ts): focus return to the opener in the primary window
// and the chat_object_window_v0 gate.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart' show RaftClient, RaftEvent;
import 'package:raft_flutter/data/device_preferences.dart';
import 'package:raft_flutter/features/chat_object_window_flag.dart';
import 'package:raft_flutter/platform/app_services.dart';
import 'package:raft_flutter/platform/desktop_object_windows.dart';
import 'package:raft_flutter/platform/desktop_windows.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_global_server_selector_test.dart' show RootCache;
import 'desktop_server_windows_test.dart' show WindowsFixture;
import 'desktop_window_broker_test.dart'
    show Peer, beta, chat, owner, peerBroker;
import 'message_presentation_test.dart' show fixture;

void main() {
  // FocusManager parks a window's focus while it is inactive only on desktop.
  final desktop = TargetPlatformVariant.only(TargetPlatform.linux);
  group('focus returns to the opener', () {
    late FocusNode opener, other, later;
    late RaftClient client;
    late DesktopSessionBroker broker;
    late List<Peer> peers;
    var mainRaised = 0;

    Future<void> mount(WidgetTester t, {bool withOpener = true}) =>
        t.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Column(
              children: [
                if (withOpener)
                  Focus(focusNode: opener, child: const SizedBox(height: 10)),
                Focus(focusNode: other, child: const SizedBox(height: 10)),
                Focus(focusNode: later, child: const SizedBox(height: 10)),
              ],
            ),
          ),
        );

    Future<void> open(WidgetTester t, String key, FocusNode? from) async {
      final result = await t.runAsync(
        () => broker.openObject(chat(key, opener: from)),
      );
      expect(result, isNot(ObjectWindowOpenResult.failed));
    }

    /// Every native window except [live] is gone (broker.removeClosed).
    Future<void> closeAllBut(WidgetTester t, Set<Peer> live) async {
      broker.removeClosed({for (final peer in live) peer.id});
      await t.pump();
    }

    setUp(() {
      opener = FocusNode(debugLabel: 'opener');
      other = FocusNode(debugLabel: 'other');
      later = FocusNode(debugLabel: 'later opener');
      peers = [];
      mainRaised = 0;
    });
    tearDown(() {
      opener.dispose();
      other.dispose();
      later.dispose();
    });

    Future<void> start(WidgetTester t) async {
      await mount(t);
      (client, _) = (await t.runAsync(owner))!;
      broker = peerBroker(peers, focusPrimary: () async => mainRaised++);
      broker.bind(client, 'a', cache: RootCache());
      addTearDown(() async {
        await t.runAsync(() async {
          await broker.dispose();
          await client.dispose();
        });
      });
    }

    testWidgets(
      'only when focus in the main window was lost, and never raises it',
      (t) async {
        await start(t);
        await open(t, 'c1', opener);
        await open(t, 'c2', opener);
        other.requestFocus();
        await t.pump();
        await closeAllBut(t, {peers[1]});
        expect(other.hasPrimaryFocus, isTrue, reason: 'focus was not lost');
        expect(opener.hasFocus, isFalse);
        other.unfocus();
        await t.pump();
        expect(FocusManager.instance.primaryFocus, isNot(other));
        await closeAllBut(t, {});
        expect(opener.hasPrimaryFocus, isTrue);
        expect(mainRaised, 0);
      },
      variant: desktop,
    );

    testWidgets('a raise hands the return to the newer opener', (t) async {
      await start(t);
      await open(t, 'c1', opener);
      expect(
        await t.runAsync(() => broker.openObject(chat('c1', opener: later))),
        ObjectWindowOpenResult.raised,
      );
      // A raise without an opener keeps the last one.
      await t.runAsync(() => broker.openObject(chat('c1')));
      await closeAllBut(t, {});
      expect(later.hasPrimaryFocus, isTrue);
      expect(opener.hasFocus, isFalse);
    }, variant: desktop);

    testWidgets('an opener no longer in the tree is skipped', (t) async {
      await start(t);
      await open(t, 'c1', opener);
      await mount(t, withOpener: false);
      await closeAllBut(t, {});
      expect(t.takeException(), isNull);
      expect(opener.hasFocus, isFalse);
      expect(FocusManager.instance.primaryFocus?.context, isNull);
    }, variant: desktop);

    for (final focusedBefore in [true, false]) {
      testWidgets(
        'while the main window is inactive it waits for its own focus to come back first (focused before: $focusedBefore)',
        (t) async {
          await start(t);
          await open(t, 'c1', opener);
          if (focusedBefore) other.requestFocus();
          await t.pump();
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
          await t.pump();
          await closeAllBut(t, {});
          expect(opener.hasFocus, isFalse, reason: 'nothing moves while away');
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
          await t.pump();
          expect(other.hasPrimaryFocus, focusedBefore);
          expect(opener.hasPrimaryFocus, !focusedBefore);
          expect(mainRaised, 0);
        },
        variant: desktop,
      );
    }

    // Review #829 B1: focus goes back only after the person (or the system)
    // closed the window: never on dispose, sign-out or Open in main window.
    for (final (how, pending) in [
      ('dispose', false),
      ('dispose', true),
      ('sign-out', false),
      ('sign-out', true),
    ]) {
      testWidgets(
        '$how returns no focus, now or on resume (a closed window pending: $pending)',
        (t) async {
          await start(t);
          await open(t, 'c1', opener);
          await open(t, 'c2', opener);
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
          await t.pump();
          if (pending) await closeAllBut(t, {peers[1]});
          if (how == 'dispose') {
            await t.runAsync(broker.dispose);
          } else {
            broker.bind(null, null);
          }
          await t.pump();
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
          await t.pump();
          expect(opener.hasFocus, isFalse);
          expect(FocusManager.instance.primaryFocus?.context, isNull);
        },
        variant: desktop,
      );
    }

    for (final inactive in [true, false]) {
      testWidgets(
        'Open in main window does not hand focus back to the opener (inactive: $inactive)',
        (t) async {
          await start(t);
          broker.bindNavigation((_) async {});
          await open(t, 'c1', opener);
          if (inactive) {
            t.binding.handleAppLifecycleStateChanged(
              AppLifecycleState.inactive,
            );
            await t.pump();
          }
          await t.runAsync(
            () => broker.navigateMain(
              peers.single.id,
              Uri(path: '/s/alpha/channel/c9'),
              close: true,
            ),
          );
          await t.pump();
          if (inactive) {
            t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
            await t.pump();
          }
          expect(peers.single.closes, 1);
          expect(opener.hasFocus, isFalse);
        },
        variant: desktop,
      );
    }

    testWidgets(
      'a close right after resume leaves the main window its own parked focus',
      (t) async {
        await start(t);
        await open(t, 'c1', opener);
        other.requestFocus();
        await t.pump();
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        await t.pump();
        // Synchronously after resume, before FocusManager applied its restore.
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        broker.removeClosed({});
        await t.pump();
        expect(other.hasPrimaryFocus, isTrue);
        expect(opener.hasFocus, isFalse);
      },
      variant: desktop,
    );

    testWidgets(
      'several windows closed while inactive: the last one closed gives focus back',
      (t) async {
        await start(t);
        await open(t, 'c1', opener);
        await open(t, 'c2', later);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        await t.pump();
        await closeAllBut(t, {peers[1]});
        await closeAllBut(t, {});
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await t.pump();
        expect(later.hasPrimaryFocus, isTrue);
        expect(opener.hasFocus, isFalse);
      },
      variant: desktop,
    );
  });

  testWidgets(
    'AppServicesHost binds its onNavigate hook to the primary window\'s object windows',
    (t) async {
      final (client, _) = (await t.runAsync(owner))!;
      final peers = <Peer>[];
      final broker = peerBroker(peers);
      addTearDown(() async {
        await t.runAsync(() async {
          await broker.dispose();
          await client.dispose();
        });
      });
      final navigated = <Uri>[];
      Future<void> host(Future<void> Function(Uri)? onNavigate) => t.pumpWidget(
        AppServicesHost(
          services: AppServices.updatesDisabledForTestOrPreview(
            desktopWindows: broker,
          ),
          session: (client, null),
          cache: RootCache(),
          onNavigate: onNavigate,
          child: const SizedBox(),
        ),
      );
      await host((location) async => navigated.add(location));
      await t.runAsync(() => broker.openObject(chat('c1')));
      final target = Uri(path: '/s/alpha/channel/c2');
      await t.runAsync(() => broker.navigateMain(peers.single.id, target));
      expect(navigated, [target]);
      // Without a hook the main window refuses, and the object window stays.
      await host(null);
      await t.runAsync(
        () => expectLater(
          broker.navigateMain(peers.single.id, target, close: true),
          throwsA(isA<StateError>()),
        ),
      );
      expect(navigated, hasLength(1));
      expect(peers.single.closes, 0);
      await t.pumpWidget(const SizedBox());
    },
  );

  // Review #829 B3: an unmounted host no longer receives navigation, and a
  // host replaced in the same frame does not take its successor's hook away.
  testWidgets(
    'an unmounted AppServicesHost unbinds its onNavigate hook, not its successor\'s',
    (t) async {
      final (client, _) = (await t.runAsync(owner))!;
      final peers = <Peer>[];
      final broker = peerBroker(peers);
      addTearDown(() async {
        await t.runAsync(() async {
          await broker.dispose();
          await client.dispose();
        });
      });
      final navigated = <String>[];
      Widget host(String name) => AppServicesHost(
        key: ValueKey(name),
        services: AppServices.updatesDisabledForTestOrPreview(
          desktopWindows: broker,
        ),
        session: (client, null),
        cache: RootCache(),
        onNavigate: (location) async => navigated.add('$name $location'),
        child: const SizedBox(),
      );
      final target = Uri(path: '/s/alpha/channel/c2');
      await t.pumpWidget(host('first'));
      await t.runAsync(() => broker.openObject(chat('c1')));
      await t.pumpWidget(host('second'));
      await t.runAsync(() => broker.navigateMain(peers.single.id, target));
      expect(navigated, ['second /s/alpha/channel/c2']);
      await t.pumpWidget(const SizedBox());
      await t.runAsync(
        () => expectLater(
          broker.navigateMain(peers.single.id, target),
          throwsA(isA<StateError>()),
        ),
      );
      expect(navigated, hasLength(1));
    },
  );

  group('chat_object_window_v0', () {
    setUp(() async {
      DevicePreferences.reset();
      SharedPreferences.setMockInitialValues({});
      DevicePreferences.adopt(await SharedPreferences.getInstance());
    });
    tearDown(DevicePreferences.reset);

    test('is off by default and object windows are available only from the primary desktop window with it on', () async {
      final (w, api) = await fixture('owner');
      addTearDown(w.dispose);
      final answer = Completer<dynamic>();
      final asked = <Object?>[];
      api.routes['POST /feature-flags/evaluate'] = (o) {
        asked.add(o.data);
        return answer.future;
      };
      // No desktop windows, or windows that are not the primary broker (a
      // child engine's): never available, and the flag is never asked.
      expect(chatObjectWindowsAvailable(null, w), isFalse);
      expect(chatObjectWindowsAvailable(WindowsFixture(), w), isFalse);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(asked, isEmpty);
      final broker = DesktopSessionBroker(
        createWindow: (_, _, _) => throw UnimplementedError(),
        focusPrimary: () async {},
      );
      addTearDown(broker.dispose);
      // Off while the server has not answered.
      expect(chatObjectWindowsAvailable(broker, w), isFalse);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(asked, hasLength(1));
      expect((asked.single as Map)['keys'], ['chat_object_window_v0']);
      answer.complete({
        'evaluations': [
          {'key': 'chat_object_window_v0', 'enabled': true},
        ],
      });
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(ChatObjectWindowFlag.of(w).enabled, isTrue);
      expect(chatObjectWindowsAvailable(broker, w), isTrue);
      expect(chatObjectWindowsAvailable(WindowsFixture(), w), isFalse);
      ChatObjectWindowFlag.of(w).debugSetEnabled(false);
      expect(chatObjectWindowsAvailable(broker, w), isFalse);
    });
  });

  // The windows of a server this account was removed from close (their
  // engines would otherwise move to another server or onboarding). The
  // server takes socket access first, so the removal often arrives as the
  // reconnect's refusal, not as `server:membership-removed` (Web 1.45
  // socketBridge.ts connectRejected).
  group('a server this account is no longer in (review #836 M4)', () {
    for (final (name, payload, closes) in [
      ('server:membership-removed', {'serverId': 'a'}, true),
      ('connection:error', {'notServerMember': true}, true),
      ('connection:error', {'notServerMember': false}, false),
    ]) {
      test('$name $payload ${closes ? 'closes' : 'keeps'} its object windows; '
          "another server's stay", () async {
        final live = StreamController<RaftEvent>.broadcast(sync: true);
        final (client, _) = await owner(live: live);
        client.selectServer('a');
        final peers = <Peer>[];
        final broker = peerBroker(peers);
        broker.bind(client, 'a', cache: RootCache());
        await broker.openObject(chat('c1'));
        await broker.openObject(chat('cb', server: beta));
        expect(peers, hasLength(2));
        live.add(RaftEvent(name, payload));
        await Future<void>.delayed(Duration.zero);
        expect(peers.first.closes, closes ? 1 : 0);
        expect(peers.last.closes, 0);
        await broker.dispose();
        await client.dispose();
        await live.close();
      });
    }
  });
}
