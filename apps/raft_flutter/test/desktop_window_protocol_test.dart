import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart' show RaftApiException;
import 'package:raft_ui/raft_ui.dart' show RaftUserError;
import 'package:raft_flutter/data/user_error.dart' show userErrorText;
import 'package:raft_flutter/platform/desktop_object_windows.dart';
import 'package:raft_flutter/platform/desktop_window_runtime.dart';

import 'app_global_server_selector_test.dart' show RootCache;
import 'desktop_window_broker_test.dart' show owner, beta, chat;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('native facade sends only a route in arguments and credentials only on its paired broker channel', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const windows = MethodChannel('mixin.one/desktop_multi_window');
    const channels = MethodChannel('mixin.one/desktop_multi_window/channels');
    const host = MethodChannel('app.raft/desktop-window');
    var protectedDisplay = false;
    Map<dynamic, dynamic>? created, registration;
    final creating = Completer<void>();
    messenger.setMockMethodCallHandler(windows, (call) async {
      switch (call.method) {
        case 'getWindowDefinition':
          return {'windowId': 'main', 'windowArgument': ''};
        case 'createWindow':
          expect(protectedDisplay, isTrue);
          created = call.arguments;
          creating.complete();
          return 'child-1';
        case 'window_show':
          return null;
        default:
          throw MissingPluginException();
      }
    });
    messenger.setMockMethodCallHandler(channels, (call) async {
      if (call.method == 'registerMethodHandler') registration = call.arguments;
      return null;
    });
    messenger.setMockMethodCallHandler(host, (call) async {
      if (call.method == 'prepareOpen') protectedDisplay = true;
      return null;
    });
    final (client, _) = await owner();
    final runtime = (await initializeDesktopWindows(const []))!;
    runtime.bind(client, null, cache: RootCache());
    final opening = runtime.openServer(beta);
    await creating.future;
    Future<dynamic> invoke(String name, [String method = 'read']) async {
      final result = Completer<ByteData?>();
      await messenger.handlePlatformMessage(
        channels.name,
        channels.codec.encodeMethodCall(
          MethodCall('methodCall', {
            'channel': name,
            'method': method,
            'arguments': null,
          }),
        ),
        result.complete,
      );
      return channels.codec.decodeEnvelope((await result.future)!);
    }

    final accepted = await invoke(registration!['channel']);
    await invoke(registration!['channel'], 'ready');
    await opening;
    final route = jsonDecode(created!['arguments']);
    expect(route.keys.toSet(), {'v', 'binding', 'server', 'slug'});
    expect(route['server'], 'b');
    expect(jsonEncode(created), isNot(contains('accessToken')));
    expect(jsonEncode(created), isNot(contains('refresh-first')));
    expect(registration!['mode'], 'bidirectional');

    expect(accepted['session']['accessToken'], 'first');
    expect(accepted['epoch'], isA<String>());
    runtime.bind(null, null);
    await Future<void>.delayed(Duration.zero);
    await expectLater(
      invoke(registration!['channel']),
      throwsA(isA<PlatformException>()),
    );
    await runtime.dispose();
    await client.dispose();
    messenger.setMockMethodCallHandler(windows, null);
    messenger.setMockMethodCallHandler(channels, null);
    messenger.setMockMethodCallHandler(host, null);
    debugDefaultTargetPlatformOverride = null;
  });

  for (final revoked in [false, true]) {
    test(
      revoked
          ? 'Linux refuses a stale engine open after held display preparation'
          : 'Linux refuses engine creation when shared display protection is unavailable',
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.linux;
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        const windows = MethodChannel('mixin.one/desktop_multi_window');
        const channels = MethodChannel(
          'mixin.one/desktop_multi_window/channels',
        );
        const host = MethodChannel('app.raft/desktop-window');
        final checked = Completer<void>();
        final protection = Completer<void>();
        final creationAttempt = Completer<void>();
        var created = 0;
        messenger.setMockMethodCallHandler(windows, (call) async {
          if (call.method == 'getWindowDefinition') {
            return {'windowId': 'main', 'windowArgument': ''};
          }
          if (call.method == 'createWindow') {
            created++;
            creationAttempt.complete();
            throw PlatformException(code: 'unexpected_engine_creation');
          }
          return null;
        });
        messenger.setMockMethodCallHandler(channels, (_) async => null);
        messenger.setMockMethodCallHandler(host, (call) async {
          if (call.method == 'prepareOpen') {
            checked.complete();
            await protection.future;
          }
          return null;
        });
        final (client, _) = await owner();
        final runtime = (await initializeDesktopWindows(const []))!;
        addTearDown(() async {
          await runtime.dispose();
          await client.dispose();
          for (final channel in [windows, channels, host]) {
            messenger.setMockMethodCallHandler(channel, null);
          }
          debugDefaultTargetPlatformOverride = null;
        });
        runtime.bind(client, null, cache: RootCache());
        final outcome = runtime
            .openServer(beta)
            .then<Object?>((_) => null, onError: (Object error) => error);
        await Future.any([checked.future, creationAttempt.future]);
        expect(created, 0);
        expect(checked.isCompleted, isTrue);
        if (revoked) {
          runtime.bind(null, null);
          protection.complete();
          expect(await outcome, isA<RaftApiException>());
        } else {
          protection.completeError(
            PlatformException(code: 'desktop_display_unavailable'),
          );
          final error = await outcome;
          expect(error, isA<RaftUserError>());
          expect(
            userErrorText(error),
            contains('Select the server in this window instead.'),
          );
        }
        expect(created, 0);
      },
    );
  }

  test('malformed native routes close their own window without exposing input or reading a session', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const windows = MethodChannel('mixin.one/desktop_multi_window');
    const host = MethodChannel('app.raft/desktop-window');
    var closed = 0;
    String arguments = 'bad fixture-credential';
    messenger.setMockMethodCallHandler(
      windows,
      (_) async => {'windowId': 'child', 'windowArgument': arguments},
    );
    messenger.setMockMethodCallHandler(host, (call) async {
      if (call.method == 'forceClose') closed++;
      return null;
    });
    for (final route in [
      'bad fixture-credential',
      jsonEncode({'v': 1, 'token': 'fixture-credential'}),
    ]) {
      arguments = route;
      await expectLater(
        initializeDesktopWindows(const []),
        throwsA(
          predicate(
            (e) =>
                e is FormatException &&
                !e.toString().contains('fixture-credential'),
          ),
        ),
      );
    }
    expect(closed, 2);
    messenger.setMockMethodCallHandler(windows, null);
    messenger.setMockMethodCallHandler(host, null);
    debugDefaultTargetPlatformOverride = null;
  });

  test('window arguments: v1 stays exactly four keys, v2 adds exactly one object inside its own server', () {
    final object = ObjectWindowRoute(
      kind: ObjectWindowKind.thread,
      key: 'c1:m1',
      location: Uri.parse('/s/beta/channel/c1?thread=m1'),
    );
    final v1 = desktopWindowArguments('bind', 'b', 'beta');
    final v2 = desktopWindowArguments('bind', 'b', 'beta', object);
    expect(v1, {'v': 1, 'binding': 'bind', 'server': 'b', 'slug': 'beta'});
    expect(v2.keys.toSet(), {'v', 'binding', 'server', 'slug', 'object'});
    expect(v2['v'], 2);
    expect(v2['object'], {
      'kind': 'thread',
      'key': 'c1:m1',
      'location': '/s/beta/channel/c1?thread=m1',
    });
    final route = parseDesktopWindowRoute(jsonDecode(jsonEncode(v2)));
    expect(route.object!.location, object.location);
    expect(route.object!.kind, ObjectWindowKind.thread);
    expect(parseDesktopWindowRoute(jsonDecode(jsonEncode(v1))).object, isNull);
    Map<String, Object?> with_(
      Map<String, Object?> base,
      Map<String, Object?> change,
    ) => {...base, ...change}..removeWhere((_, value) => value == null);
    final objectJson = object.toJson();
    for (final (reason, value) in [
      ('v1 with an object', with_(v1, {'object': objectJson})),
      ('v2 without an object', with_(v2, {'object': null})),
      ('v2 with a token', with_(v2, {'token': 'fixture-credential'})),
      ('v1 with a token', with_(v1, {'token': 'fixture-credential'})),
      ('unknown version', with_(v2, {'v': 3})),
      (
        'object with a token',
        with_(v2, {
          'object': {...objectJson, 'token': 'x'},
        }),
      ),
      (
        'object missing its key',
        with_(v2, {
          'object': {...objectJson}..remove('key'),
        }),
      ),
      (
        'empty key',
        with_(v2, {
          'object': {...objectJson, 'key': ''},
        }),
      ),
      (
        'unknown kind',
        with_(v2, {
          'object': {...objectJson, 'kind': 'artifact'},
        }),
      ),
      (
        'foreign slug',
        with_(v2, {
          'object': {...objectJson, 'location': '/s/alpha/channel/c1'},
        }),
      ),
      (
        'server root',
        with_(v2, {
          'object': {...objectJson, 'location': '/s/beta'},
        }),
      ),
      (
        'remote',
        with_(v2, {
          'object': {
            ...objectJson,
            'location': 'https://example.invalid/s/beta/channel/c1',
          },
        }),
      ),
      (
        'relative',
        with_(v2, {
          'object': {...objectJson, 'location': 's/beta/channel/c1'},
        }),
      ),
      (
        'dot segment',
        with_(v2, {
          'object': {...objectJson, 'location': '/s/beta/../alpha/channel/c1'},
        }),
      ),
    ]) {
      expect(
        () => parseDesktopWindowRoute(jsonDecode(jsonEncode(value))),
        throwsFormatException,
        reason: reason,
      );
    }
  });

  test(
    'a malformed v2 route closes its own window without reading a session',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const windows = MethodChannel('mixin.one/desktop_multi_window');
      const host = MethodChannel('app.raft/desktop-window');
      var closed = 0;
      String arguments = '';
      messenger.setMockMethodCallHandler(
        windows,
        (_) async => {'windowId': 'child', 'windowArgument': arguments},
      );
      messenger.setMockMethodCallHandler(host, (call) async {
        if (call.method == 'forceClose') closed++;
        return null;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(windows, null);
        messenger.setMockMethodCallHandler(host, null);
        debugDefaultTargetPlatformOverride = null;
      });
      final valid = desktopWindowArguments(
        'bind',
        'b',
        'beta',
        ObjectWindowRoute(
          kind: ObjectWindowKind.chat,
          key: 'c1',
          location: Uri(path: '/s/beta/channel/c1'),
        ),
      );
      for (final route in [
        {...valid, 'slug': 'alpha'},
        {
          ...valid,
          'object': {
            ...(valid['object']! as Map),
            'location': '/s/beta/channel/c1',
            'accessToken': 'fixture-credential',
          },
        },
      ]) {
        arguments = jsonEncode(route);
        await expectLater(
          initializeDesktopWindows(const []),
          throwsA(
            predicate(
              (e) =>
                  e is FormatException &&
                  !e.toString().contains('fixture-credential'),
            ),
          ),
        );
      }
      expect(closed, 2);
    },
  );

  test('an object window opens over the native facade with a v2 route and sends navigateMain and openInMain to the primary', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const windows = MethodChannel('mixin.one/desktop_multi_window');
    const channels = MethodChannel('mixin.one/desktop_multi_window/channels');
    const host = MethodChannel('app.raft/desktop-window');
    final created = Completer<Map<dynamic, dynamic>>();
    final events = <String>[];
    messenger.setMockMethodCallHandler(windows, (call) async {
      switch (call.method) {
        case 'getWindowDefinition':
          return {'windowId': 'main', 'windowArgument': ''};
        case 'createWindow':
          created.complete(call.arguments);
          return 'child-1';
        case 'window_show':
          return null;
        default:
          throw MissingPluginException();
      }
    });
    messenger.setMockMethodCallHandler(host, (call) async {
      if (call.method == 'focus') events.add('focus main');
      return null;
    });
    // One isolate plays both engines: what the primary sends goes to the
    // (unstarted) child and is recorded; what the child sends is delivered
    // to the primary's real paired handler.
    String? paired;
    Future<dynamic> toPrimary(String method, [dynamic arguments]) async {
      final result = Completer<ByteData?>();
      await messenger.handlePlatformMessage(
        channels.name,
        channels.codec.encodeMethodCall(
          MethodCall('methodCall', {
            'channel': paired,
            'method': method,
            'arguments': arguments,
          }),
        ),
        result.complete,
      );
      return channels.codec.decodeEnvelope((await result.future)!);
    }

    messenger.setMockMethodCallHandler(channels, (call) async {
      final args = call.arguments as Map;
      if (call.method == 'registerMethodHandler') paired = args['channel'];
      if (call.method != 'invokeMethod') return null;
      if (const {
        'focus',
        'session',
        'close',
        'prepareClose',
        'cancelClose',
      }.contains(args['method'])) {
        events.add('to child ${args['method']}');
        return null;
      }
      return toPrimary(args['method'], args['arguments']);
    });
    final (client, _) = await owner();
    final runtime = (await initializeDesktopWindows(const []))!;
    addTearDown(() async {
      await runtime.dispose();
      await client.dispose();
      for (final channel in [windows, channels, host]) {
        messenger.setMockMethodCallHandler(channel, null);
      }
      debugDefaultTargetPlatformOverride = null;
    });
    runtime.bind(client, 'a', cache: RootCache());
    final primary = runtime as DesktopObjectWindowHost;
    final opening = primary.openObject(chat('c1', server: beta));
    final native = await created.future;
    await toPrimary('ready');
    expect(await opening, ObjectWindowOpenResult.opened);
    final route = jsonDecode(native['arguments']) as Map;
    expect(route.keys.toSet(), {'v', 'binding', 'server', 'slug', 'object'});
    expect(route['v'], 2);
    expect(route['server'], 'b');
    expect(route['object'], {
      'kind': 'chat',
      'key': 'c1',
      'location': '/s/beta/channel/c1',
    });
    expect(jsonEncode(native), isNot(contains('accessToken')));
    expect(jsonEncode(native), isNot(contains('refresh-first')));

    final child = debugDesktopChildWindows(native['arguments']);
    final object = child as DesktopObjectWindow;
    expect(child.initialLocation, Uri(path: '/s/beta/channel/c1'));
    expect(child.startupServerId, 'b');
    var save = true;
    child.bind(
      null,
      'b',
      prepareClose: () async {
        events.add('save');
        return save;
      },
      cancelClose: () => events.add('cancel close'),
    );
    await Future<void>.delayed(Duration.zero);
    // It never switches servers.
    await expectLater(
      child.selectServer('a'),
      throwsA(isA<RaftApiException>()),
    );

    final navigated = <Uri>[];
    primary.bindNavigation((location) async {
      navigated.add(location);
      events.add('navigate $location');
    });
    events.clear();
    await object.navigateMain(Uri(path: '/s/alpha/channel/c2'));
    expect(events, ['navigate /s/alpha/channel/c2', 'focus main']);
    // Only local workspace locations, checked on both sides.
    await expectLater(
      object.navigateMain(Uri.parse('https://example.invalid/s/alpha')),
      throwsFormatException,
    );
    await expectLater(
      toPrimary('navigateMain', 'https://example.invalid/s/alpha'),
      throwsA(isA<PlatformException>()),
    );
    expect(navigated, hasLength(1));

    // A refused save keeps the window and asks nothing of the primary.
    events.clear();
    save = false;
    expect(await object.openInMain(Uri(path: '/s/beta/channel/c1')), isFalse);
    expect(events, ['save']);
    // A primary that cannot navigate main gives the window back.
    save = true;
    primary.bindNavigation(null);
    events.clear();
    await expectLater(
      object.openInMain(Uri(path: '/s/beta/channel/c1')),
      throwsA(anything),
    );
    expect(events, ['save', 'cancel close']);

    primary.bindNavigation(
      (location) async => events.add('navigate $location'),
    );
    events.clear();
    expect(await object.openInMain(Uri(path: '/s/beta/channel/c1')), isTrue);
    await Future<void>.delayed(Duration.zero);
    expect(events, [
      'save',
      'navigate /s/beta/channel/c1',
      'focus main',
      'to child session',
      'to child close',
    ]);
    // Closed: the same object opens a new window.
    await expectLater(toPrimary('read'), throwsA(isA<PlatformException>()));
    await child.dispose();
  });

  test(
    'a closed object window does not save or ask the primary to open in main',
    () async {
      final child = debugDesktopChildWindows(
        jsonEncode(
          desktopWindowArguments(
            'closed-binding',
            'b',
            'beta',
            ObjectWindowRoute(
              kind: ObjectWindowKind.chat,
              key: 'c1',
              location: Uri(path: '/s/beta/channel/c1'),
            ),
          ),
        ),
      );
      var saves = 0;
      child.bind(
        null,
        null,
        prepareClose: () async {
          saves++;
          return true;
        },
      );
      await child.dispose();
      expect(
        await (child as DesktopObjectWindow).openInMain(
          Uri(path: '/s/beta/channel/c1'),
        ),
        isFalse,
      );
      expect(saves, 0);
    },
  );
}
