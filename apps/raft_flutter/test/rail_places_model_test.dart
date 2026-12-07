import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/rail_places.dart';

// The places model (Web 1.45 shared/railPlaces.ts, store/railPlacesStore.ts
// parse, components/layout/railPlaceList.ts), through its public functions.

const notesId = '0b8f5e1c-2a4d-4c3e-9f10-1234567890ab';
const boardId = 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee';

Map<String, Object?> app(String id, String name) => {
  'kind': 'app',
  'key': 'app:$id',
  'app': {
    'clientId': id,
    'name': name,
    'iconUrl': null,
    'homepageUrl': 'https://$name.example',
  },
};

Map<String, Object?> builtIn(String key) => {'kind': 'built_in', 'key': key};

RailPlaceKey k(String wire) =>
    RailPlaceKey.parse(wire, RailPlacesList.desktop) ??
    RailPlaceKey.parse(wire, RailPlacesList.mobile)!;

List<String> wires(Iterable<RailPlaceKey>? keys) => [
  for (final key in keys ?? const <RailPlaceKey>[]) key.wire,
];

void main() {
  group('keys', () {
    test('an App key is canonical: its id lowercased; a bad id is no key', () {
      expect(
        RailPlaceKey.parse(
          'app:${notesId.toUpperCase()}',
          RailPlacesList.desktop,
        )?.wire,
        'app:$notesId',
      );
      expect(RailPlaceKey.parse('app:notes', RailPlacesList.desktop), isNull);
      expect(RailPlaceKey.parse('code', RailPlacesList.desktop), isNull);
    });

    test('Search is a place only on the phone list, the assistant only on '
        'the desktop list', () {
      expect(RailPlaceKey.parse('search', RailPlacesList.desktop), isNull);
      expect(RailPlaceKey.parse('search', RailPlacesList.mobile), isNotNull);
      expect(RailPlaceKey.parse('assistant', RailPlacesList.mobile), isNull);
      expect(
        RailPlaceKey.parse('assistant', RailPlacesList.desktop),
        isNotNull,
      );
    });
  });

  group('reading an answer', () {
    test('desktopPlaces in order; repeats, unknown keys and an App whose '
        'key and id disagree are dropped', () {
      final snapshot = RailPlacesSnapshot.parse('s1', RailPlacesList.desktop, {
        'desktopPlaces': [
          builtIn('tasks'),
          app(notesId, 'Notes'),
          builtIn('chat'),
          builtIn('tasks'),
          builtIn('search'),
          {'kind': 'built_in', 'key': 'code'},
          {
            'kind': 'app',
            'key': 'app:$boardId',
            'app': (app(notesId, 'Notes')['app']),
          },
          builtIn('activity'),
        ],
        'places': [builtIn('tasks')],
        'placesVersion': 4,
        'placeableApps': [
          app(notesId, 'Notes')['app'],
          {'clientId': 1},
        ],
      })!;
      expect(wires(snapshot.keys), [
        'tasks',
        'app:$notesId',
        'chat',
        'activity',
      ]);
      expect(snapshot.version, 4);
      expect(snapshot.placeableApps.single.name, 'Notes');
    });

    test('an older server sends only `places`: Chat and Activity go first', () {
      final snapshot = RailPlacesSnapshot.parse('s1', RailPlacesList.desktop, {
        'places': [builtIn('members'), builtIn('activity')],
        'placesVersion': 0,
      })!;
      expect(wires(snapshot.keys), ['chat', 'members', 'activity']);
    });

    test('an answer without a version, or without places, changes nothing', () {
      expect(
        RailPlacesSnapshot.parse('s1', RailPlacesList.desktop, {'pinned': []}),
        isNull,
      );
      expect(
        RailPlacesSnapshot.parse('s1', RailPlacesList.desktop, {
          'desktopPlaces': [],
        }),
        isNull,
      );
    });

    test('the phone list reads mobilePlaces as sent, Search a place on it, '
        'no Chat/Activity rule', () {
      final snapshot = RailPlacesSnapshot.parse('s1', RailPlacesList.mobile, {
        'desktopPlaces': [builtIn('members')],
        'placesVersion': 9,
        'mobilePlaces': [builtIn('search'), builtIn('tasks')],
        'mobilePlacesVersion': 2,
      })!;
      expect(wires(snapshot.keys), ['search', 'tasks']);
      expect(snapshot.version, 2);
    });
  });

  test('never saved: Chat and Activity, then the account order of the '
      'others, every built-in place there', () {
    final places = railPlacesFromAccountOrder([
      'members',
      'search',
      'tasks',
      'chat',
      'bogus',
    ]);
    expect(wires(places.map((p) => p.key)), [
      'chat',
      'activity',
      'members',
      'tasks',
      'artifacts',
      'computers',
      'apps',
      'assistant',
    ]);
  });

  group('edits', () {
    final keys = [
      k('chat'),
      k('activity'),
      k('tasks'),
      k('members'),
      k('apps'),
    ];

    test('Move swaps with the visible neighbour, so a hidden place keeps its '
        'spot', () {
      final visible = [k('chat'), k('activity'), k('tasks'), k('apps')];
      expect(wires(movePlace(keys, visible, k('apps'), -1)), [
        'chat',
        'activity',
        'apps',
        'tasks',
        'members',
      ]);
      expect(movePlace(keys, visible, k('chat'), -1), isNull);
      expect(movePlace(keys, visible, k('apps'), 1), isNull);
    });

    test('a drop puts the place where its target was', () {
      expect(wires(movePlaceTo(keys, k('apps'), k('activity'))), [
        'chat',
        'apps',
        'activity',
        'tasks',
        'members',
      ]);
      expect(wires(movePlaceTo(keys, k('chat'), k('members'))), [
        'activity',
        'tasks',
        'members',
        'chat',
        'apps',
      ]);
      expect(movePlaceTo(keys, k('chat'), k('chat')), isNull);
    });

    test('a place from More stands next to its target; one already on the '
        'list moves rather than shows twice', () {
      expect(wires(placeNextTo(keys, k('computers'), k('chat'), after: true)), [
        'chat',
        'computers',
        'activity',
        'tasks',
        'members',
        'apps',
      ]);
      expect(wires(placeNextTo(keys, k('apps'), k('chat'), after: false)), [
        'apps',
        'chat',
        'activity',
        'tasks',
        'members',
      ]);
    });

    test('Chat and Activity are never removed from the desktop list; the '
        'phone list, read always complete, is only reordered', () {
      expect(removePlace(keys, k('chat')), isNull);
      expect(wires(removePlace(keys, k('tasks'))), [
        'chat',
        'activity',
        'members',
        'apps',
      ]);
      expect(
        removePlace(keys, k('tasks'), list: RailPlacesList.mobile),
        isNull,
      );
    });

    test('Add appends once', () {
      expect(wires(addPlace(keys, k('artifacts'))).last, 'artifacts');
      expect(addPlace(keys, k('tasks')), isNull);
    });

    test('not on the list: built-ins the viewer can see, in default order, '
        'and placeable Apps', () {
      expect(builtInsNotOnList(keys, (id) => id != RailBuiltIn.assistant), [
        RailBuiltIn.artifacts,
        RailBuiltIn.computers,
      ]);
      const notes = RailPlaceApp(
        clientId: notesId,
        name: 'Notes',
        homepageUrl: 'https://notes.example',
      );
      const board = RailPlaceApp(
        clientId: boardId,
        name: 'Board',
        homepageUrl: 'https://board.example',
      );
      expect(appsNotOnList([...keys, notes.key], [board, notes]), [board]);
    });
  });

  test('placesFor draws Apps from the list, then placeableApps; an App '
      'known nowhere is left out', () {
    final snapshot = RailPlacesSnapshot.parse('s1', RailPlacesList.desktop, {
      'desktopPlaces': [builtIn('chat'), builtIn('activity')],
      'placesVersion': 1,
      'placeableApps': [app(boardId, 'Board')['app']],
    })!;
    final drawn = snapshot.placesFor([
      k('chat'),
      k('app:$boardId'),
      k('app:$notesId'),
    ]);
    expect(wires(drawn.map((p) => p.key)), ['chat', 'app:$boardId']);
    expect((drawn[1] as AppRailPlace).app.name, 'Board');
  });

  test('W45-09-08: the phone bar\'s tabs follow the phone list\'s order; a tab '
      'not on it keeps its place after them', () {
    const bar = ['chat', 'activity', 'tasks', 'search'];
    final mobile = [
      k('search'),
      k('members'),
      k('tasks'),
      k('app:$notesId'),
      k('chat'),
      k('activity'),
    ];
    expect(inMobilePlacesOrder(bar, mobile), [
      'search',
      'tasks',
      'chat',
      'activity',
    ]);
    // A partial list (an older phone app wrote it): what it lacks follows.
    expect(inMobilePlacesOrder(bar, [k('tasks')]), [
      'tasks',
      'chat',
      'activity',
      'search',
    ]);
    expect(inMobilePlacesOrder([...bar, 'settings'], mobile).last, 'settings');
  });
}
