import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/rail_places.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/edit_navigation_bar_dialog.dart';
import 'package:raft_flutter/features/rail_places_store.dart';

// The person's places on the server on screen (Web 1.45 railPlacesStore.ts):
// read from the sidebar-order answer, written whole at the version read,
// one write after another; 409 shows the server's list, other failures put
// the list back; rail_places:updated / mobile_places:updated apply; an App
// change reads the sidebar order again.

Map<String, Object?> b(String key) => {'kind': 'built_in', 'key': key};

Map<String, Object?> order(
  List<String> desktop, {
  int version = 1,
  List<String>? mobile,
  int mobileVersion = 0,
}) => {
  'pinned': [],
  'desktopPlaces': [for (final k in desktop) b(k)],
  'places': [
    for (final k in desktop)
      if (k != 'chat' && k != 'activity') b(k),
  ],
  'placesVersion': version,
  'placeableApps': [],
  'mobilePlaces': [
    for (final k
        in mobile ??
            const [
              'chat',
              'activity',
              'tasks',
              'search',
              'artifacts',
              'members',
              'computers',
              'apps',
            ])
      b(k),
  ],
  'mobilePlacesVersion': mobileVersion,
};

class _Client extends RaftClient {
  _Client()
    : super(
        origin: 'https://example.invalid',
        sessionStore: MemorySessionStore(),
      ) {
    user = RaftRecord({'id': 'alice'});
    selectServer('s1');
  }
  final ingress = StreamController<RaftEvent>.broadcast(sync: true);
  final gets = <String>[];
  Object? Function(String path) answer = (_) => {};
  final patches = <Map<String, dynamic>>[];
  final paths = <String>[];
  final patchQueue = <Completer<dynamic>>[];

  @override
  Stream<RaftEvent> get events => ingress.stream;

  @override
  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async {
    gets.add(path);
    return answer(path);
  }

  @override
  Future<dynamic> post(String path, {dynamic data}) async => {
    'evaluations': [],
  };

  @override
  Future<dynamic> request(
    String method,
    String path, {
    dynamic data,
    Map<String, dynamic>? query,
    bool authorized = true,
    bool retried = false,
    UploadCancellation? cancellation,
    void Function(int, int)? onSendProgress,
    Map<String, dynamic>? headers,
    bool acceptServerExit = false,
    Duration? receiveTimeout,
  }) {
    expect(method, 'PATCH');
    paths.add(path);
    patches.add(Map<String, dynamic>.from(data as Map));
    final pending = Completer<dynamic>();
    patchQueue.add(pending);
    return pending.future;
  }
}

List<String> shown(
  RailPlacesStore store, [
  RailPlacesList list = RailPlacesList.desktop,
]) => [
  for (final key in store.snapshot(list)?.keys ?? const <RailPlaceKey>[])
    key.wire,
];

RailPlaceKey k(String wire) =>
    RailPlaceKey.parse(wire, RailPlacesList.desktop)!;

Future<(WorkspaceController, _Client, RailPlacesStore)> loaded(
  Map<String, Object?> answer,
) async {
  final client = _Client()..answer = (_) => answer;
  final w = WorkspaceController(client)
    ..server = RaftRecord({'id': 's1', 'role': 'member'});
  addTearDown(() async {
    w.dispose();
    await client.ingress.close();
  });
  final store = RailPlacesStore.of(w);
  await w.loadSidebar();
  return (w, client, store);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'the sidebar-order answer is the list; before it there is none',
    () async {
      final client = _Client()
        ..answer = (_) => order(['tasks', 'chat', 'activity']);
      final w = WorkspaceController(client)
        ..server = RaftRecord({'id': 's1', 'role': 'member'});
      addTearDown(w.dispose);
      final store = RailPlacesStore.of(w);
      expect(store.snapshot(RailPlacesList.desktop), isNull);
      await w.loadSidebar();
      expect(shown(store), ['tasks', 'chat', 'activity']);
      expect(shown(store, RailPlacesList.mobile).take(4), [
        'chat',
        'activity',
        'tasks',
        'search',
      ]);
    },
  );

  test('a write sends the whole list at the version read, shows it at once '
      'and takes the answer', () async {
    final (_, client, store) = await loaded(
      order(['chat', 'activity', 'tasks']),
    );
    final saving = store.save(RailPlacesList.desktop, [
      k('tasks'),
      k('chat'),
      k('activity'),
    ]);
    expect(shown(store), ['tasks', 'chat', 'activity']);
    await pumpEventQueue();
    expect(client.patches.single, {
      'places': ['tasks', 'chat', 'activity'],
      'placesVersion': 1,
    });
    await pumpEventQueue();
    client.patchQueue.single.complete(
      order(['tasks', 'chat', 'activity', 'members'], version: 2),
    );
    expect(await saving, RailPlacesSaveResult.saved);
    expect(shown(store), ['tasks', 'chat', 'activity', 'members']);
    expect(store.snapshot(RailPlacesList.desktop)!.version, 2);
  });

  test('writes run one after another, each at the version the one before '
      'it left', () async {
    final (_, client, store) = await loaded(
      order(['chat', 'activity', 'tasks']),
    );
    final first = store.save(RailPlacesList.desktop, [
      k('chat'),
      k('activity'),
    ]);
    final second = store.save(RailPlacesList.desktop, [
      k('activity'),
      k('chat'),
    ]);
    await pumpEventQueue();
    expect(client.patches, hasLength(1));
    client.patchQueue[0].complete(order(['chat', 'activity'], version: 2));
    expect(await first, RailPlacesSaveResult.saved);
    await pumpEventQueue();
    expect(client.patches[1], {
      'places': ['activity', 'chat'],
      'placesVersion': 2,
    });
    client.patchQueue[1].complete(order(['activity', 'chat'], version: 3));
    expect(await second, RailPlacesSaveResult.saved);
    expect(shown(store), ['activity', 'chat']);
  });

  test('a 409 shows the list the server has and says conflict', () async {
    final (_, client, store) = await loaded(
      order(['chat', 'activity', 'tasks']),
    );
    final saving = store.save(RailPlacesList.desktop, [
      k('chat'),
      k('activity'),
    ]);
    await pumpEventQueue();
    client.patchQueue.single.completeError(
      RaftApiException.response(
        'Your places changed on another client',
        status: 409,
        body: {
          'error': 'Your places changed on another client',
          'code': 'RAIL_PLACES_VERSION_CONFLICT',
          'placesVersion': 5,
          'places': [b('members')],
          'desktopPlaces': [b('members'), b('chat'), b('activity')],
        },
      ),
    );
    expect(await saving, RailPlacesSaveResult.conflict);
    expect(shown(store), ['members', 'chat', 'activity']);
    expect(store.snapshot(RailPlacesList.desktop)!.version, 5);
  });

  test('any other failure puts the list back', () async {
    final (_, client, store) = await loaded(
      order(['chat', 'activity', 'tasks']),
    );
    final saving = store.save(RailPlacesList.desktop, [
      k('chat'),
      k('activity'),
    ]);
    expect(shown(store), ['chat', 'activity']);
    await pumpEventQueue();
    client.patchQueue.single.completeError(
      RaftApiException.response('nope', status: 500, body: {'error': 'nope'}),
    );
    expect(await saving, RailPlacesSaveResult.failed);
    expect(shown(store), ['chat', 'activity', 'tasks']);
  });

  test('a write whose server went away is dropped, not applied', () async {
    final (w, client, store) = await loaded(
      order(['chat', 'activity', 'tasks']),
    );
    final saving = store.save(RailPlacesList.desktop, [
      k('chat'),
      k('activity'),
    ]);
    await pumpEventQueue();
    w.server = RaftRecord({'id': 's2', 'role': 'member'});
    client.patchQueue.single.complete(order(['chat', 'activity'], version: 2));
    expect(await saving, RailPlacesSaveResult.skipped);
    expect(store.snapshot(RailPlacesList.desktop), isNull);
    // A write queued behind it for the old server is never sent.
    w.server = RaftRecord({'id': 's1', 'role': 'member'});
    await w.loadSidebar();
    final queued = store.save(RailPlacesList.desktop, [
      k('chat'),
      k('activity'),
    ]);
    w.server = RaftRecord({'id': 's2', 'role': 'member'});
    expect(await queued, RailPlacesSaveResult.skipped);
    expect(client.patches, hasLength(1));
  });

  test('rail_places:updated applies the list another client saved; an older '
      'one, or another server\'s, is ignored', () async {
    final (_, client, store) = await loaded(
      order(['chat', 'activity', 'tasks'], version: 3),
    );
    client.ingress.add(
      RaftEvent('rail_places:updated', {
        'serverId': 's1',
        'places': [b('members')],
        'desktopPlaces': [b('activity'), b('members'), b('chat')],
        'placesVersion': 4,
      }),
    );
    expect(shown(store), ['activity', 'members', 'chat']);
    client.ingress
      ..add(
        RaftEvent('rail_places:updated', {
          'serverId': 's1',
          'desktopPlaces': [b('chat'), b('activity')],
          'placesVersion': 2,
        }),
      )
      ..add(
        RaftEvent('rail_places:updated', {
          'serverId': 's9',
          'desktopPlaces': [b('chat'), b('activity')],
          'placesVersion': 9,
        }),
      );
    expect(shown(store), ['activity', 'members', 'chat']);
  });

  test('mobile_places:updated changes only the phone list', () async {
    final (_, client, store) = await loaded(order(['chat', 'activity']));
    client.ingress.add(
      RaftEvent('mobile_places:updated', {
        'serverId': 's1',
        'mobilePlaces': [b('search'), b('chat')],
        'mobilePlacesVersion': 1,
      }),
    );
    expect(shown(store, RailPlacesList.mobile), ['search', 'chat']);
    expect(shown(store), ['chat', 'activity']);
  });

  test('the phone list writes mobilePlaces at mobilePlacesVersion', () async {
    final (_, client, store) = await loaded(
      order(['chat', 'activity'], mobileVersion: 3),
    );
    final saving = store.save(RailPlacesList.mobile, [
      RailPlaceKey.parse('search', RailPlacesList.mobile)!,
    ]);
    await pumpEventQueue();
    expect(client.patches.single, {
      'mobilePlaces': ['search'],
      'mobilePlacesVersion': 3,
    });
    await pumpEventQueue();
    client.patchQueue.single.complete(
      order(['chat', 'activity'], mobile: ['search', 'chat'], mobileVersion: 4),
    );
    expect(await saving, RailPlacesSaveResult.saved);
    expect(shown(store, RailPlacesList.mobile), ['search', 'chat']);
  });

  test('an App installed or removed here reads the places again', () async {
    final (w, client, store) = await loaded(order(['chat', 'activity']));
    RailPlacesFlag.of(w).debugSetEnabled(true);
    client.answer = (_) => order(['chat', 'activity', 'apps'], version: 2);
    final before = client.gets.length;
    client.ingress.add(
      RaftEvent('permission-updates:changed', {'serverId': 's1'}),
    );
    await pumpEventQueue();
    expect(client.gets.skip(before), ['/servers/s1/sidebar-order']);
    expect(shown(store), ['chat', 'activity', 'apps']);
  });

  test('an older read landing after a newer write does not undo it', () async {
    final (w, client, store) = await loaded(
      order(['chat', 'activity', 'tasks']),
    );
    final saving = store.save(RailPlacesList.desktop, [
      k('activity'),
      k('chat'),
    ]);
    await pumpEventQueue();
    client.patchQueue.single.complete(order(['activity', 'chat'], version: 2));
    await saving;
    client.answer = (_) => order(['chat', 'activity', 'tasks']);
    await w.loadSidebar();
    expect(shown(store), ['activity', 'chat']);
  });

  group('review #823 races', () {
    RaftApiException conflict(List<String> desktop, int version) =>
        RaftApiException.response(
          'Your places changed on another client',
          status: 409,
          body: {
            'error': 'Your places changed on another client',
            'code': 'RAIL_PLACES_VERSION_CONFLICT',
            'placesVersion': version,
            'places': [
              for (final k in desktop)
                if (k != 'chat' && k != 'activity') b(k),
            ],
            'desktopPlaces': [for (final k in desktop) b(k)],
          },
        );
    final serverError = RaftApiException.response(
      'nope',
      status: 500,
      body: {'error': 'nope'},
    );
    void push(_Client client, List<String> desktop, int version) =>
        client.ingress.add(
          RaftEvent('rail_places:updated', {
            'serverId': 's1',
            'desktopPlaces': [for (final k in desktop) b(k)],
            'placesVersion': version,
          }),
        );

    test('B3: a write queued behind one that met a 409 is not sent over the '
        'list the 409 carried', () async {
      final (_, client, store) = await loaded(
        order(['chat', 'activity', 'tasks']),
      );
      final first = store.save(RailPlacesList.desktop, [
        k('chat'),
        k('activity'),
      ]);
      final second = store.save(RailPlacesList.desktop, [
        k('activity'),
        k('chat'),
      ]);
      await pumpEventQueue();
      client.patchQueue.single.completeError(
        conflict(['chat', 'activity', 'computers', 'apps'], 5),
      );
      expect(await first, RailPlacesSaveResult.conflict);
      expect(await second, RailPlacesSaveResult.conflict);
      expect(client.patches, hasLength(1));
      expect(shown(store), ['chat', 'activity', 'computers', 'apps']);
      expect(store.snapshot(RailPlacesList.desktop)!.version, 5);
    });

    test('B3: a failed write puts back the newest list the server sent, not '
        'the one shown when it started', () async {
      final (_, client, store) = await loaded(
        order(['chat', 'activity', 'tasks']),
      );
      final saving = store.save(RailPlacesList.desktop, [
        k('tasks'),
        k('chat'),
        k('activity'),
      ]);
      await pumpEventQueue();
      push(client, ['chat', 'activity', 'members'], 2);
      client.patchQueue.single.completeError(serverError);
      expect(await saving, RailPlacesSaveResult.failed);
      expect(shown(store), ['chat', 'activity', 'members']);
      expect(store.snapshot(RailPlacesList.desktop)!.version, 2);
    });

    test('B3: two writes that fail put back the server\'s list, and the '
        'second is not sent over a refused first', () async {
      final (_, client, store) = await loaded(
        order(['chat', 'activity', 'tasks', 'members']),
      );
      final first = store.save(RailPlacesList.desktop, [
        k('chat'),
        k('activity'),
        k('tasks'),
      ]);
      final second = store.save(RailPlacesList.desktop, [
        k('chat'),
        k('activity'),
      ]);
      await pumpEventQueue();
      client.patchQueue.single.completeError(serverError);
      expect(await first, RailPlacesSaveResult.failed);
      expect(await second, RailPlacesSaveResult.failed);
      expect(client.patches, hasLength(1));
      expect(shown(store), ['chat', 'activity', 'tasks', 'members']);
    });

    test('B3: the first write\'s answer does not take back a newer write '
        'still out', () async {
      final (_, client, store) = await loaded(
        order(['chat', 'activity', 'tasks']),
      );
      unawaited(store.save(RailPlacesList.desktop, [k('chat'), k('activity')]));
      final second = store.save(RailPlacesList.desktop, [
        k('activity'),
        k('chat'),
      ]);
      await pumpEventQueue();
      client.patchQueue[0].complete(order(['chat', 'activity'], version: 2));
      await pumpEventQueue();
      expect(shown(store), ['activity', 'chat']);
      expect(client.patches[1]['placesVersion'], 2);
      client.patchQueue[1].complete(order(['activity', 'chat'], version: 3));
      expect(await second, RailPlacesSaveResult.saved);
      expect(shown(store), ['activity', 'chat']);
    });

    test('B3: a 409 older than a list pushed meanwhile does not take the '
        'version back', () async {
      final (_, client, store) = await loaded(
        order(['chat', 'activity', 'tasks']),
      );
      final saving = store.save(RailPlacesList.desktop, [
        k('chat'),
        k('activity'),
      ]);
      await pumpEventQueue();
      push(client, ['members', 'chat', 'activity'], 6);
      client.patchQueue.single.completeError(
        conflict(['computers', 'chat', 'activity'], 5),
      );
      expect(await saving, RailPlacesSaveResult.conflict);
      expect(store.snapshot(RailPlacesList.desktop)!.version, 6);
      expect(shown(store), ['members', 'chat', 'activity']);
    });

    test('B3: a push at the version shown does not take back a write still '
        'out', () async {
      final (_, client, store) = await loaded(
        order(['chat', 'activity', 'tasks']),
      );
      unawaited(
        store.save(RailPlacesList.desktop, [
          k('tasks'),
          k('chat'),
          k('activity'),
        ]),
      );
      await pumpEventQueue();
      push(client, ['chat', 'activity', 'tasks'], 1);
      expect(shown(store), ['tasks', 'chat', 'activity']);
    });

    test('B1: Edit navigation bar saves at the version it was opened at, so a '
        'list changed meanwhile meets a 409', () async {
      final (w, client, store) = await loaded(
        order(['chat', 'activity', 'tasks']),
      );
      final draft = EditNavigationBarDraft(
        w,
        RailPlacesList.desktop,
        canSee: (_) => true,
      );
      addTearDown(draft.dispose);
      push(client, ['members', 'chat', 'activity'], 2);
      draft.move(k('tasks'), -1);
      final saving = draft.save();
      await pumpEventQueue();
      expect(client.patches.single['placesVersion'], 1);
      client.patchQueue.single.completeError(
        conflict(['members', 'chat', 'activity'], 2),
      );
      expect(await saving, RailPlacesSaveResult.conflict);
      expect(draft.conflict, isTrue);
      expect(
        [for (final k in draft.keys) k.wire],
        ['members', 'chat', 'activity'],
      );
      // Saved again, it is at the version the 409 showed.
      unawaited(draft.save());
      await pumpEventQueue();
      expect(client.patches[1]['placesVersion'], 2);
      expect(store.snapshot(RailPlacesList.desktop)!.version, 2);
    });

    test('B2: a draft closed while its save is out takes the answer '
        'quietly', () async {
      final (w, client, _) = await loaded(order(['chat', 'activity', 'tasks']));
      final draft = EditNavigationBarDraft(
        w,
        RailPlacesList.desktop,
        canSee: (_) => true,
      );
      final saving = draft.save();
      await pumpEventQueue();
      draft.dispose();
      client.patchQueue.single.complete(
        order(['chat', 'activity', 'tasks'], version: 2),
      );
      await saving;
    });

    test('B4: with rail_places_v0 off an App change reads nothing', () async {
      final (_, client, store) = await loaded(order(['chat', 'activity']));
      expect(store.on, isFalse);
      final before = client.gets.length;
      client.ingress.add(
        RaftEvent('permission-updates:changed', {'serverId': 's1'}),
      );
      await pumpEventQueue();
      expect(client.gets.skip(before), isEmpty);
    });

    test(
      'M2: a saved list is the workspace\'s sidebar order too, and a '
      'write left hanging on one server does not hold up another\'s',
      () async {
        final (w, client, store) = await loaded(
          order(['chat', 'activity', 'tasks']),
        );
        final saving = store.save(RailPlacesList.desktop, [
          k('tasks'),
          k('chat'),
          k('activity'),
        ]);
        await pumpEventQueue();
        client.patchQueue.single.complete(
          order(['tasks', 'chat', 'activity'], version: 2),
        );
        await saving;
        expect(w.sidebarOrder['placesVersion'], 2);
        expect(
          [for (final p in w.sidebarOrder['desktopPlaces'] as List) p['key']],
          ['tasks', 'chat', 'activity'],
        );
        // s1 left hanging; s2's write goes out.
        unawaited(
          store.save(RailPlacesList.desktop, [k('chat'), k('activity')]),
        );
        await pumpEventQueue();
        expect(client.paths, hasLength(2));
        client.answer = (_) => order(['chat', 'activity', 'members']);
        w.server = RaftRecord({'id': 's2', 'role': 'member'});
        client.selectServer('s2');
        await w.loadSidebar();
        unawaited(
          store.save(RailPlacesList.desktop, [k('activity'), k('chat')]),
        );
        await pumpEventQueue();
        expect(client.paths.last, '/servers/s2/sidebar-order');
      },
    );
  });
}
