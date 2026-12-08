import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart' show FocusNode;
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/platform/desktop_object_windows.dart';
import 'package:raft_flutter/platform/desktop_windows.dart';

import 'app_global_server_selector_test.dart' show RootCache;

import 'message_presentation_test.dart' show MessageAdapter;

final alpha = RaftRecord({'id': 'a', 'slug': 'alpha'});
final beta = RaftRecord({'id': 'b', 'slug': 'beta'});

class Peer implements DesktopWindowPeer, SharedSessionAuthority {
  Peer(this.broker, this.id);
  final DesktopSessionBroker broker;
  @override
  final String id;
  int focuses = 0, closes = 0;
  @override
  Future<bool> prepareClose() async => true;
  @override
  Future<void> cancelClose() async {}
  Completer<void>? readGate;
  bool dead = false;
  final stream = StreamController<SharedSessionSnapshot?>.broadcast();
  @override
  Future<void> focus() async {
    if (dead) throw StateError('closed');
    focuses++;
  }

  @override
  Future<void> close() async {
    closes++;
  }

  int detaches = 0;
  @override
  Future<void> detach() async {
    detaches++;
  }

  @override
  Future<void> publish(SharedSessionSnapshot? snapshot) async {
    stream.add(snapshot);
  }

  @override
  Stream<SharedSessionSnapshot?> get changes => stream.stream;
  @override
  Future<SharedSessionSnapshot?> read() async {
    await readGate?.future;
    return broker.snapshot(id);
  }

  @override
  Future<SharedSessionSnapshot> refresh(int revision) =>
      broker.refresh(id, revision);
  @override
  Future<void> end(SessionEndReason reason) => broker.end(id, reason);
  @override
  Future<SharedSessionSnapshot> synchronizeUser() => broker.synchronizeUser(id);
}

class NoWrites extends MemorySessionStore {
  int writes = 0;
  @override
  Future<void> write(String origin, Session? session) async {
    writes++;
  }
}

/// An object request on [server] (alpha or beta) for chat [key].
ObjectWindowRequest chat(
  String key, {
  RaftRecord? server,
  FocusNode? opener,
  ObjectWindowKind kind = ObjectWindowKind.chat,
}) {
  final s = server ?? alpha;
  return ObjectWindowRequest(
    serverId: s.id,
    slug: s.string('slug'),
    kind: kind,
    key: key,
    location: Uri(path: '/s/${s.string('slug')}/channel/$key'),
    opener: opener,
  );
}

/// A broker whose windows are [Peer]s in [peers], keyed by binding.
DesktopSessionBroker peerBroker(
  List<Peer> peers, {
  Future<Peer> Function(String binding)? create,
  Future<void> Function()? focusPrimary,
}) {
  late DesktopSessionBroker broker;
  broker = DesktopSessionBroker(
    createWindow: (binding, server, _) async {
      final peer =
          await (create?.call(binding) ?? Future.value(Peer(broker, binding)));
      peers.add(peer);
      return peer;
    },
    focusPrimary: focusPrimary ?? () async {},
  );
  return broker;
}

/// A peer whose next focus waits for [gate], then fails if [dead].
class GatedPeer extends Peer {
  GatedPeer(super.broker, super.id);
  Completer<void>? gate;
  @override
  Future<void> focus() async {
    await gate?.future;
    return super.focus();
  }
}

class CountingPeer extends Peer {
  CountingPeer(super.broker, super.id);
  int prepares = 0;
  @override
  Future<bool> prepareClose() async {
    prepares++;
    return true;
  }
}

/// A signed-in client whose socket events are [live]'s, when given.
class _LiveClient extends RaftClient {
  _LiveClient(MessageAdapter api, this.live)
    : super(
        origin: 'https://coordinator.invalid',
        sessionStore: MemorySessionStore(),
        transport: Dio()..httpClientAdapter = api,
        recoveryBackoff: const [],
      );
  final StreamController<RaftEvent> live;
  @override
  Stream<RaftEvent> get events => live.stream;
}

Future<(RaftClient, MessageAdapter)> owner({
  StreamController<RaftEvent>? live,
}) async {
  final api = MessageAdapter();
  api.routes['POST /auth/login'] = (_) => {
    'accessToken': 'first',
    'refreshToken': 'refresh-first',
    'user': {'id': 'human'},
  };
  api.routes['GET /auth/me'] = (_) => {'id': 'human'};
  api.routes['GET /servers'] = (_) => [alpha.json, beta.json];
  api.routes['POST /auth/logout'] = (_) => {'ok': true};
  final client = live != null
      ? _LiveClient(api, live)
      : RaftClient(
          origin: 'https://coordinator.invalid',
          sessionStore: MemorySessionStore(),
          transport: Dio()..httpClientAdapter = api,
          recoveryBackoff: const [],
        );
  await client.login('fixture', 'fixture');
  return (client, api);
}

void main() {
  test('deduplicates a live matching window, keeps primary selection and revalidates membership', () async {
    final (client, api) = await owner();
    client.selectServer('a');
    final peers = <Peer>[];
    late DesktopSessionBroker broker;
    broker = DesktopSessionBroker(
      createWindow: (binding, server, _) async {
        final peer = Peer(broker, binding);
        peers.add(peer);
        return peer;
      },
      focusPrimary: () async {},
    );
    broker.bind(client, 'a', cache: RootCache());
    await Future.wait([broker.openServer(beta), broker.openServer(beta)]);
    expect(peers, hasLength(1));
    await broker.openServer(beta);
    expect(peers.single.focuses, 2);
    expect(client.serverId, 'a');
    api.routes['GET /servers'] = (_) => [alpha.json];
    await expectLater(
      broker.openServer(beta),
      throwsA(isA<RaftApiException>()),
    );
    expect(peers.single.focuses, 2);
    await broker.dispose();
    await client.dispose();
  });

  test(
    'binding follows child server changes, closed peers are recreated',
    () async {
      final (client, _) = await owner();
      final peers = <Peer>[];
      late DesktopSessionBroker broker;
      broker = DesktopSessionBroker(
        createWindow: (id, server, _) async {
          final peer = Peer(broker, id);
          peers.add(peer);
          return peer;
        },
        focusPrimary: () async {},
      );
      broker.bind(client, null, cache: RootCache());
      await broker.openServer(beta);
      await broker.bindServer(peers.single.id, 'a');
      await broker.openServer(alpha);
      expect(peers, hasLength(1));
      peers.single.dead = true;
      await broker.openServer(alpha);
      expect(peers, hasLength(2));
      await broker.dispose();
      await client.dispose();
    },
  );

  test(
    'logout retires pending creates and rejects late membership responses',
    () async {
      final (client, api) = await owner();
      final held = Completer<Peer>();
      final entered = Completer<void>();
      late DesktopSessionBroker broker;
      broker = DesktopSessionBroker(
        createWindow: (id, server, _) {
          entered.complete();
          return held.future;
        },
        focusPrimary: () async {},
      );
      broker.bind(client, null, cache: RootCache());
      final opening = broker.openServer(beta);
      final rejected = expectLater(opening, throwsA(isA<RaftApiException>()));
      await entered.future;
      broker.bind(null, null);
      final peer = Peer(broker, 'late');
      held.complete(peer);
      await rejected;
      expect(peer.closes, 1);
      expect(peer.focuses, 0);
      broker.bind(client, null, cache: RootCache());
      final membership = Completer<dynamic>();
      api.routes['GET /servers'] = (_) => membership.future;
      final other = expectLater(
        broker.openServer(beta),
        throwsA(isA<RaftApiException>()),
      );
      broker.bind(null, null);
      membership.complete([beta.json]);
      await other;
      await broker.dispose();
      await client.dispose();
    },
  );

  test(
    'two normal clients share one rotation owner and no child persistence',
    () async {
      final (primary, api) = await owner();
      int rotations = 0, logouts = 0;
      final gate = Completer<void>();
      api.routes['POST /auth/refresh'] = (_) async {
        rotations++;
        await gate.future;
        return {'accessToken': 'second', 'refreshToken': 'refresh-second'};
      };
      api.routes['POST /auth/logout'] = (_) {
        logouts++;
        return {'ok': true};
      };
      final peers = <Peer>[];
      late DesktopSessionBroker broker;
      broker = DesktopSessionBroker(
        createWindow: (id, server, _) async {
          final peer = Peer(broker, id);
          peers.add(peer);
          return peer;
        },
        focusPrimary: () async {},
      );
      broker.bind(primary, null, cache: RootCache());
      await broker.openServer(alpha);
      await broker.openServer(beta);
      final stores = [NoWrites(), NoWrites()];
      final children = [
        for (var i = 0; i < 2; i++)
          RaftClient(
            origin: primary.origin,
            sessionStore: stores[i],
            sharedSessionAuthority: peers[i],
            transport: Dio()..httpClientAdapter = api,
            recoveryBackoff: const [],
          ),
      ];
      for (var i = 0; i < 2; i++) {
        expect(await children[i].restore(cachedFirst: true), isTrue);
        await children[i].sessionValidated;
        children[i].selectServer(i == 0 ? 'a' : 'b');
      }
      final refreshing = Future.wait(children.map((c) => c.refresh()));
      await Future<void>.delayed(Duration.zero);
      gate.complete();
      await refreshing;
      expect(rotations, 1);
      expect(stores.map((s) => s.writes), [0, 0]);
      expect(children.map((c) => c.sessionForSharing!.accessToken), [
        'second',
        'second',
      ]);
      expect(children.map((c) => c.serverId), ['a', 'b']);
      await children.first.logout();
      await Future<void>.delayed(Duration.zero);
      expect(logouts, 1);
      expect(primary.signedIn, isFalse);
      expect(children.every((c) => !c.signedIn), isTrue);
      await broker.dispose();
      for (final child in children) {
        await child.dispose();
      }
      for (final peer in peers) {
        await peer.stream.close();
      }
      await primary.dispose();
    },
  );

  test(
    'a child cannot accept a late credential snapshot after revocation',
    () async {
      final (primary, api) = await owner();
      late Peer peer;
      final broker = DesktopSessionBroker(
        createWindow: (id, server, broker) async {
          peer = Peer(broker, id);
          return peer;
        },
        focusPrimary: () async {},
      );
      broker.bind(primary, null, cache: RootCache());
      await broker.openServer(beta);
      final child = RaftClient(
        origin: primary.origin,
        sessionStore: NoWrites(),
        sharedSessionAuthority: peer,
        transport: Dio()..httpClientAdapter = api,
        recoveryBackoff: const [],
      );
      await child.restore(cachedFirst: true);
      await child.sessionValidated;
      final snapshot = broker.snapshot(peer.id);
      await peer.publish(null);
      await Future<void>.delayed(Duration.zero);
      await peer.publish(snapshot);
      await Future<void>.delayed(Duration.zero);
      expect(child.signedIn, isFalse);
      await child.dispose();
      await broker.dispose();
      await primary.dispose();
      await peer.stream.close();
    },
  );

  test('authenticated requests retain their window scope while checking broker ownership', () async {
    final (primary, api) = await owner();
    late Peer peer;
    final broker = DesktopSessionBroker(
      createWindow: (id, server, broker) async {
        peer = Peer(broker, id);
        return peer;
      },
      focusPrimary: () async {},
    );
    broker.bind(primary, null, cache: RootCache());
    await broker.openServer(beta);
    final child = RaftClient(
      origin: primary.origin,
      sessionStore: NoWrites(),
      sharedSessionAuthority: peer,
      transport: Dio()..httpClientAdapter = api,
      recoveryBackoff: const [],
    );
    await child.restore(cachedFirst: true);
    await child.sessionValidated;
    child.selectServer('b');
    peer.readGate = Completer<void>();
    final before = api.calls.length;
    final pending = expectLater(
      child.get('/channels'),
      throwsA(isA<RaftApiException>()),
    );
    child.selectServer('a');
    peer.readGate!.complete();
    await pending;
    expect(api.calls.length, before);
    peer.readGate = null;
    await primary.logout();
    await expectLater(child.get('/channels'), throwsA(isA<RaftApiException>()));
    expect(api.calls.where((r) => r.path == '/channels'), isEmpty);
    await child.dispose();
    await broker.dispose();
    await primary.dispose();
    await peer.stream.close();
  });

  test(
    'the same primary object cannot open under a newer authentication epoch',
    () async {
      final (primary, _) = await owner();
      var creates = 0;
      final broker = DesktopSessionBroker(
        createWindow: (id, server, broker) async {
          creates++;
          return Peer(broker, id);
        },
        focusPrimary: () async {},
      );
      broker.bind(primary, null, cache: RootCache());
      await primary.login('fixture', 'fixture');
      await expectLater(
        broker.openServer(beta),
        throwsA(isA<RaftApiException>()),
      );
      expect(creates, 0);
      await broker.dispose();
      await primary.dispose();
    },
  );

  test(
    'definitive rejection from a child retires all windows without logout POST',
    () async {
      final (primary, api) = await owner();
      late Peer peer;
      final broker = DesktopSessionBroker(
        createWindow: (id, server, broker) async {
          peer = Peer(broker, id);
          return peer;
        },
        focusPrimary: () async {},
      );
      broker.bind(primary, null, cache: RootCache());
      await broker.openServer(beta);
      await broker.end(peer.id, SessionEndReason.accountRejected);
      expect(primary.signedIn, isFalse);
      expect(api.calls.where((r) => r.path == '/auth/logout'), isEmpty);
      await broker.dispose();
      await primary.dispose();
      await peer.stream.close();
    },
  );

  test(
    'closing the requesting window fences its pending native open',
    () async {
      final (client, _) = await owner();
      final created = <Peer>[];
      final entered = Completer<void>(), held = Completer<Peer>();
      late DesktopSessionBroker broker;
      broker = DesktopSessionBroker(
        createWindow: (id, server, _) async {
          final peer = Peer(broker, id);
          created.add(peer);
          if (created.length == 1) return peer;
          entered.complete();
          return held.future;
        },
        focusPrimary: () async {},
      );
      broker.bind(client, null, cache: RootCache());
      await broker.openServer(alpha);
      final pending = expectLater(
        broker.openFromWindow(created.first.id, beta),
        throwsA(isA<RaftApiException>()),
      );
      await entered.future;
      broker.remove(created.first.id);
      held.complete(created.last);
      await pending;
      expect(created.last.focuses, 0);
      expect(created.last.closes, 1);
      await broker.dispose();
      await client.dispose();
      for (final peer in created) {
        await peer.stream.close();
      }
    },
  );

  test('object windows: the same key raises even at 8, distinct keys open, the ninth is refused, server windows are not counted', () async {
    final (client, _) = await owner();
    final peers = <Peer>[];
    final broker = peerBroker(peers);
    broker.bind(client, 'a', cache: RootCache());
    await broker.openServer(beta);
    final server = peers.single;
    for (var i = 0; i < maxObjectWindows; i++) {
      expect(
        await broker.openObject(chat('c$i', server: i.isEven ? alpha : beta)),
        ObjectWindowOpenResult.opened,
      );
    }
    expect(peers, hasLength(1 + maxObjectWindows));
    expect(await broker.openObject(chat('c8')), ObjectWindowOpenResult.limit);
    expect(
      await broker.openObject(chat('c3', kind: ObjectWindowKind.thread)),
      ObjectWindowOpenResult.limit,
      reason: 'the same key of another kind is another object',
    );
    expect(peers, hasLength(1 + maxObjectWindows));
    final third = peers[1 + 3];
    expect(third.focuses, 1);
    expect(
      await broker.openObject(chat('c3', server: beta)),
      ObjectWindowOpenResult.raised,
    );
    expect(third.focuses, 2);
    expect(peers, hasLength(1 + maxObjectWindows));
    // The server window keeps its own rule beside beta's object windows.
    await broker.openServer(beta);
    expect(server.focuses, 2);
    expect(peers, hasLength(1 + maxObjectWindows));
    await broker.dispose();
    await client.dispose();
  });

  test('object windows are exempt from the one-window-per-server rule and never switch servers', () async {
    final (client, _) = await owner();
    final peers = <Peer>[];
    final broker = peerBroker(peers);
    broker.bind(client, 'a', cache: RootCache());
    await broker.openObject(chat('c1', server: beta));
    final object = peers.single;
    // A server window for beta is still created, not the object focused.
    await broker.openServer(beta);
    expect(peers, hasLength(2));
    expect(object.focuses, 1);
    // Another server window may bind to beta's object's server... until a
    // real server window holds it (the existing rule).
    final server = peers.last;
    await broker.bindServer(server.id, 'b');
    // An object window stays on its server.
    await broker.bindServer(object.id, 'b');
    await broker.bindServer(object.id, null);
    await expectLater(
      broker.bindServer(object.id, 'a'),
      throwsA(isA<RaftApiException>()),
    );
    // The primary's own server still focuses the primary, objects aside.
    await broker.openObject(chat('c2'));
    var primaryFocus = 0;
    final second = peerBroker([], focusPrimary: () async => primaryFocus++);
    second.bind(client, 'a', cache: RootCache());
    await second.openObject(chat('c3'));
    await second.openServer(alpha);
    expect(primaryFocus, 1);
    await second.dispose();
    await broker.dispose();
    await client.dispose();
  });

  test(
    'an object open in flight is joined, distinct keys open separately',
    () async {
      final (client, _) = await owner();
      final peers = <Peer>[];
      final held = Completer<void>();
      var creates = 0;
      late DesktopSessionBroker broker;
      broker = peerBroker(
        peers,
        create: (binding) async {
          creates++;
          await held.future;
          return Peer(broker, binding);
        },
      );
      broker.bind(client, 'a', cache: RootCache());
      final first = broker.openObject(chat('c1'));
      final joined = broker.openObject(chat('c1'));
      final other = broker.openObject(chat('c2'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(creates, 2);
      held.complete();
      expect(await Future.wait([first, joined, other]), [
        ObjectWindowOpenResult.opened,
        ObjectWindowOpenResult.opened,
        ObjectWindowOpenResult.opened,
      ]);
      expect(peers, hasLength(2));
      expect(peers.first.focuses, 1);
      // Done: the same key now raises its window.
      expect(
        await broker.openObject(chat('c1')),
        ObjectWindowOpenResult.raised,
      );
      await broker.dispose();
      await client.dispose();
    },
  );

  test('object windows: sign-out closes them, exit prepares them, closed ones are reconciled', () async {
    final (client, _) = await owner();
    final peers = <Peer>[];
    late DesktopSessionBroker broker;
    broker = peerBroker(
      peers,
      create: (binding) async => CountingPeer(broker, binding),
    );
    var mainPrepared = 0;
    void bind() => broker.bind(
      client,
      'a',
      cache: RootCache(),
      prepareClose: () async {
        mainPrepared++;
        return true;
      },
    );
    bind();
    await broker.openServer(beta);
    await broker.openObject(chat('c1'));
    await broker.openObject(chat('c2', server: beta));
    expect(await broker.prepareExit(), isTrue);
    expect(peers.map((p) => (p as CountingPeer).prepares), [1, 1, 1]);
    expect(mainPrepared, 1);
    // During an accepted exit no object window opens.
    expect(
      await broker.openObject(chat('c3')),
      ObjectWindowOpenResult.disabled,
    );
    broker.cancelClose();
    await Future<void>.delayed(Duration.zero);
    // The native window of c1 is gone: its key opens a new window.
    broker.removeClosed({peers[0].id, peers[2].id});
    expect(await broker.openObject(chat('c1')), ObjectWindowOpenResult.opened);
    expect(peers, hasLength(4));
    expect(
      await broker.openObject(chat('c2', server: beta)),
      ObjectWindowOpenResult.raised,
    );
    // Sign-out closes the server and every object window.
    broker.bind(null, null);
    await Future<void>.delayed(Duration.zero);
    expect(peers.map((p) => p.closes), [1, 0, 1, 1]);
    expect(
      await broker.openObject(chat('c1')),
      ObjectWindowOpenResult.disabled,
    );
    await broker.dispose();
    await client.dispose();
  });

  test('a foreign, bare or remote location or a stale slug never opens an object window', () async {
    final (client, _) = await owner();
    final peers = <Peer>[];
    final broker = peerBroker(peers);
    broker.bind(client, 'a', cache: RootCache());
    for (final location in [
      Uri(path: '/s/beta/channel/c1'),
      Uri(path: '/s/alpha'),
      Uri.parse('https://example.invalid/s/alpha/channel/c1'),
      Uri.parse('/s/alpha/channel/c1#x'),
      Uri(path: '/s/alpha/../beta/channel/c1'),
    ]) {
      final request = ObjectWindowRequest(
        serverId: 'a',
        slug: 'alpha',
        kind: ObjectWindowKind.chat,
        key: 'c1',
        location: location,
      );
      expect(
        await broker.openObject(request),
        ObjectWindowOpenResult.failed,
        reason: '$location',
      );
    }
    // A slug the account's server no longer has is refused before creation.
    expect(
      await broker.openObject(
        ObjectWindowRequest(
          serverId: 'a',
          slug: 'renamed',
          kind: ObjectWindowKind.chat,
          key: 'c1',
          location: Uri(path: '/s/renamed/channel/c1'),
        ),
      ),
      ObjectWindowOpenResult.failed,
    );
    expect(peers, isEmpty);
    await broker.dispose();
    await client.dispose();
  });

  test('an object window navigates main through the bound hook, and opening in main closes it after', () async {
    final (client, _) = await owner();
    final peers = <Peer>[];
    final events = <String>[];
    final broker = peerBroker(
      peers,
      focusPrimary: () async => events.add('focus main'),
    );
    broker.bind(client, 'a', cache: RootCache());
    await broker.openServer(beta);
    await broker.openObject(chat('c1'));
    final (server, object) = (peers.first, peers.last);
    final target = Uri(path: '/s/beta/channel/c9');
    // No hook bound: refused, the window stays.
    await expectLater(
      broker.navigateMain(object.id, target, close: true),
      throwsA(isA<StateError>()),
    );
    broker.bindNavigation((location) async => events.add('navigate $location'));
    await broker.navigateMain(object.id, target);
    expect(events, ['navigate /s/beta/channel/c9', 'focus main']);
    expect(object.closes, 0);
    await broker.navigateMain(object.id, target, close: true);
    await Future<void>.delayed(Duration.zero);
    expect(events.skip(2), ['navigate /s/beta/channel/c9', 'focus main']);
    expect(object.closes, 1);
    expect(await broker.openObject(chat('c1')), ObjectWindowOpenResult.opened);
    // Only object windows, only local workspace locations.
    await expectLater(
      broker.navigateMain(server.id, target),
      throwsA(isA<FormatException>()),
    );
    await expectLater(
      broker.navigateMain(
        peers.last.id,
        Uri.parse('https://example.invalid/s/beta'),
      ),
      throwsA(isA<FormatException>()),
    );
    expect(events, hasLength(4));
    await broker.dispose();
    await client.dispose();
  });

  // Review #829 B2: a raise whose window died while it waited finds the
  // object's replacement instead of opening a duplicate or reporting limit.
  for (final full in [false, true]) {
    test(
      'a failed raise raises the replacement opened meanwhile (8 open: $full)',
      () async {
        final (client, _) = await owner();
        final peers = <Peer>[];
        late DesktopSessionBroker broker;
        broker = peerBroker(
          peers,
          create: (binding) async => GatedPeer(broker, binding),
        );
        broker.bind(client, 'a', cache: RootCache());
        await broker.openObject(chat('c1'));
        final stale = peers.single as GatedPeer..gate = Completer<void>();
        final raising = broker.openObject(chat('c1'));
        await Future<void>.delayed(Duration.zero);
        // Its native window closes; the object opens again in a new one.
        broker.removeClosed({});
        expect(
          await broker.openObject(chat('c1')),
          ObjectWindowOpenResult.opened,
        );
        final replacement = peers.last;
        if (full) {
          for (var i = 2; i <= maxObjectWindows; i++) {
            await broker.openObject(chat('c$i'));
          }
        }
        stale
          ..dead = true
          ..gate!.complete();
        expect(await raising, ObjectWindowOpenResult.raised);
        expect(replacement.focuses, 2);
        final live = peers.where((p) => p.closes == 0 && !identical(p, stale));
        expect(live, hasLength(full ? maxObjectWindows : 1));
        if (!full) {
          // Seven more fit, and no more: the limit counts windows, not keys.
          for (var i = 2; i <= maxObjectWindows; i++) {
            expect(
              await broker.openObject(chat('c$i')),
              ObjectWindowOpenResult.opened,
            );
          }
        }
        expect(
          await broker.openObject(chat('c9')),
          ObjectWindowOpenResult.limit,
        );
        await broker.dispose();
        await client.dispose();
      },
    );
  }

  test('a window closed natively releases its paired channel', () async {
    final (client, _) = await owner();
    final peers = <Peer>[];
    final broker = peerBroker(peers);
    broker.bind(client, 'a', cache: RootCache());
    await broker.openServer(beta);
    await broker.openObject(chat('c1'));
    broker.removeClosed({});
    await Future<void>.delayed(Duration.zero);
    expect(peers.map((p) => p.detaches), [1, 1]);
    await broker.dispose();
    await client.dispose();
  });

  test('an exit in progress refuses main navigation and fences an object window still being created', () async {
    final (client, api) = await owner();
    final peers = <Peer>[];
    final broker = peerBroker(peers);
    final navigated = <Uri>[];
    broker.bind(
      client,
      'a',
      cache: RootCache(),
      prepareClose: () async => true,
    );
    broker.bindNavigation((location) async => navigated.add(location));
    await broker.openObject(chat('c1'));
    expect(await broker.prepareExit(), isTrue);
    await expectLater(
      broker.navigateMain(peers.single.id, Uri(path: '/s/alpha/channel/c1')),
      throwsA(isA<RaftApiException>()),
    );
    expect(navigated, isEmpty);
    broker.cancelClose();
    await Future<void>.delayed(Duration.zero);
    // The membership re-check after native creation is held while an exit
    // starts and is accepted: the new window is closed, not kept.
    final held = Completer<void>(), reached = Completer<void>();
    var directory = 0;
    api.routes['GET /servers'] = (_) async {
      if (++directory == 2) {
        reached.complete();
        await held.future;
      }
      return [alpha.json, beta.json];
    };
    final opening = broker.openObject(chat('c2'));
    await reached.future;
    expect(await broker.prepareExit(), isTrue);
    held.complete();
    expect(await opening, ObjectWindowOpenResult.failed);
    expect(peers.last.closes, 1);
    expect(peers.last.focuses, 0);
    broker.cancelClose();
    await broker.dispose();
    await client.dispose();
  });
}
