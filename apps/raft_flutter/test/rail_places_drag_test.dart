import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/rail_places.dart';
import 'package:raft_flutter/data/rail_side_preference.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/rail_place_drag.dart';
import 'package:raft_flutter/features/rail_places_store.dart';
import 'package:raft_ui/raft_ui.dart';

import 'package:raft_flutter/features/workspace_view.dart';

import 'rail_places_rail_test.dart'
    show RailServer, answer, b, mountRail, railOrder;
import 'support/app_services_fixture.dart';
import 'workspace_source_location_contract_test.dart' show pageFixture;

// Dragging the person's places on the desktop rail (Web 1.45 RailPlacesNav,
// railPlaceDrag.ts, RailMore): reorder by mouse, finger and keyboard, into and
// out of More, the refusals, and that each drop is one store write.

const wiki = 'app:33333333-3333-4333-8333-333333333333';

Finder rail(String id) => find.byKey(ValueKey('rail-$id'));
final lift = find.byKey(const ValueKey('rail-drag-lift'));
final refusal = find.byKey(const ValueKey('rail-drag-refusal'));
final moreMenu = find.byKey(const ValueKey('rail-more-menu'));

/// What the app announced to a screen reader.
List<String> listenAnnouncements(WidgetTester t) {
  final said = <String>[];
  t.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<dynamic>(
    SystemChannels.accessibility,
    (message) async {
      if (message is Map && message['type'] == 'announce') {
        said.add((message['data'] as Map)['message'] as String);
      }
      return null;
    },
  );
  addTearDown(
    () =>
        t.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<dynamic>(
          SystemChannels.accessibility,
          null,
        ),
  );
  return said;
}

/// A point in the upper (or lower) part of [id]'s item.
Offset part(WidgetTester t, String id, {required bool lower}) {
  final r = t.getRect(rail(id));
  return Offset(r.center.dx, lower ? r.bottom - 4 : r.top + 4);
}

/// Lets the write go out and its answer in, and the drop's click guard pass.
Future<void> landed(WidgetTester t) async {
  await t.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 30)),
  );
  await t.pump(const Duration(milliseconds: 100));
  await t.pumpAndSettle();
}

/// Whether [item] is drawn at 40% (raft-ui drag-and-drop: a drag's origin).
bool dimmed(Finder item) => find
    .ancestor(
      of: item,
      matching: find.byWidgetPredicate((w) => w is Opacity && w.opacity == .4),
    )
    .evaluate()
    .isNotEmpty;

/// The rail with Search on it: a window without the global top bar (the Raft
/// pack with `shell.browserTopBar: hidden`, not a native desktop window).
Future<(WorkspaceController, RailServer)> mountRailWithSearch(
  WidgetTester t, {
  required List<String> places,
  RailSideStore? railSide,
}) async {
  final (w, api) = await pageFixture(t);
  api.routes['POST /feature-flags/evaluate'] = (_) => {
    'evaluations': [
      {'key': 'rail_places_v0', 'enabled': true},
    ],
  };
  final server = RailServer(api, places);
  await t.runAsync(w.loadSidebar);
  RailPlacesFlag.of(w).debugSetEnabled(true);
  final pack = RaftThemePack.parse(
    jsonEncode({
      'format': 'raft-theme/1',
      'id': 'user:rail-search',
      'name': 'Rail search',
      'version': '1.0.0',
      'extends': 'raft',
      'modes': {
        'light': {
          'options': {'shell.browserTopBar': 'hidden'},
        },
        'dark': <String, Object?>{},
      },
    }),
  );
  t.view.physicalSize = const Size(1280, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      theme: raftTheme(pack: pack),
      builder: (context, child) => RaftToastHost(child: child!),
      home: withAppServices(
        WorkspaceView(
          controller: w,
          appearance: RaftAppearance(),
          onAppearance: (_) async {},
          onLogout: () async {},
          railSide: railSide,
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  return (w, server);
}

Future<TestGesture> mouseDown(WidgetTester t, Offset at) =>
    t.startGesture(at, kind: PointerDeviceKind.mouse);

void focusPlace(WidgetTester t, String id) {
  final inside = find
      .descendant(of: rail(id), matching: find.byType(CustomPaint))
      .first;
  Focus.of(t.element(inside)).requestFocus();
}

bool focusOn(WidgetTester t, String id) {
  final focused = FocusManager.instance.primaryFocus?.context;
  if (focused == null) return false;
  var inside = false;
  focused.visitAncestorElements((e) {
    if (e.widget.key == ValueKey('rail-$id')) inside = true;
    return !inside;
  });
  return inside || focused.widget.key == ValueKey('rail-$id');
}

Future<void> key(WidgetTester t, LogicalKeyboardKey k) async {
  await t.sendKeyEvent(k);
  await t.pump();
}

void main() {
  testWidgets('W45-09-04: a mouse drags a place to a new spot; the rail makes '
      'room as it moves and the drop is one write at the list\'s version', (
    t,
  ) async {
    final said = listenAnnouncements(t);
    final (w, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks', 'members'],
    );
    final section = w.section;
    final g = await mouseDown(t, t.getCenter(rail('tasks')));
    // Under 6px it is still a click to be.
    await g.moveBy(const Offset(0, 4));
    await t.pump();
    expect(lift, findsNothing);
    await g.moveTo(part(t, 'members', lower: true));
    await t.pump();
    expect(lift, findsOneWidget);
    expect(said, contains('Picked up Tasks.'));
    // The rail draws the list with Tasks where it stands, the origin dimmed.
    expect(railOrder(t).take(4), ['chat', 'activity', 'members', 'tasks']);
    expect(dimmed(rail('tasks')), isTrue);
    expect(server.patches, isEmpty);
    await g.up();
    await landed(t);
    expect(server.patches.single, {
      'places': ['chat', 'activity', 'members', 'tasks'],
      'placesVersion': 1,
    });
    expect(railOrder(t).take(4), ['chat', 'activity', 'members', 'tasks']);
    expect(said.last, 'Tasks dropped after Members.');
    // Letting go clicked nothing.
    expect(w.section, section);
    expect(lift, findsNothing);
    expect(dimmed(rail('tasks')), isFalse);

    // The next drag writes at the version the first one's answer carried.
    final again = await mouseDown(t, t.getCenter(rail('chat')));
    await again.moveTo(part(t, 'activity', lower: true));
    await t.pump();
    await again.up();
    await landed(t);
    expect(server.patches.last, {
      'places': ['activity', 'chat', 'members', 'tasks'],
      'placesVersion': 2,
    });
  });

  testWidgets('W45-09-04: a click that wiggles under 6px still opens the '
      'place, and writes nothing', (t) async {
    final (w, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks', 'members'],
    );
    final g = await mouseDown(t, t.getCenter(rail('tasks')));
    await g.moveBy(const Offset(0, 3));
    await t.pump();
    await g.up();
    await landed(t);
    expect(w.section, 'tasks');
    expect(server.patches, isEmpty);
  });

  testWidgets('W45-09-04: a finger drags after a still hold, and its place '
      'menu waits for the finger to lift; a tap still opens', (t) async {
    final (w, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks', 'members'],
    );
    await t.tap(rail('members'));
    await landed(t);
    expect(w.section, 'members');

    // Held still and lifted: the place's menu.
    final hold = await t.startGesture(t.getCenter(rail('activity')));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const ValueKey('rail-place-menu')), findsNothing);
    await hold.up();
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('rail-place-menu')), findsOneWidget);
    await t.tapAt(const Offset(900, 600));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('rail-place-menu')), findsNothing);

    // Held still, then moved: a drag, and no menu.
    final g = await t.startGesture(t.getCenter(rail('tasks')));
    await t.pump(const Duration(milliseconds: 600));
    await g.moveTo(part(t, 'chat', lower: false));
    await t.pumpAndSettle();
    expect(lift, findsOneWidget);
    expect(railOrder(t).take(4), ['tasks', 'chat', 'activity', 'members']);
    await g.up();
    await landed(t);
    expect(server.patches.single['places'], [
      'tasks',
      'chat',
      'activity',
      'members',
    ]);
    expect(w.section, 'members');
    expect(find.byKey(const ValueKey('rail-place-menu')), findsNothing);
  });

  testWidgets('W45-09-04: a finger that moves before its hold drags nothing', (
    t,
  ) async {
    final (_, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks', 'members'],
    );
    final g = await t.startGesture(t.getCenter(rail('tasks')));
    await g.moveTo(part(t, 'chat', lower: false));
    await t.pump(const Duration(milliseconds: 600));
    await g.moveBy(const Offset(0, -2));
    await t.pump();
    expect(lift, findsNothing);
    await g.up();
    await landed(t);
    expect(server.patches, isEmpty);
  });

  testWidgets('W45-09-04: a drop on Search is refused: "Search stays first", '
      'nothing makes room and nothing is written', (t) async {
    final said = listenAnnouncements(t);
    final (_, server) = await mountRailWithSearch(
      t,
      places: ['chat', 'activity', 'tasks'],
    );
    expect(railOrder(t).first, 'search');
    final g = await mouseDown(t, t.getCenter(rail('tasks')));
    await g.moveTo(t.getCenter(rail('search')));
    await t.pump();
    expect(refusal, findsOneWidget);
    expect(
      find.descendant(of: refusal, matching: find.text('Search stays first')),
      findsOneWidget,
    );
    expect(said, contains('Search stays first'));
    expect(railOrder(t).take(4), ['search', 'chat', 'activity', 'tasks']);
    await g.up();
    await landed(t);
    expect(server.patches, isEmpty);
    expect(said.last, 'Moving Tasks cancelled.');
    expect(refusal, findsNothing);
  });

  testWidgets('W45-09-04: Chat on More is refused and More doesn\'t open', (
    t,
  ) async {
    final said = listenAnnouncements(t);
    final (_, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks'],
    );
    final g = await mouseDown(t, t.getCenter(rail('chat')));
    await g.moveTo(t.getCenter(rail('more-button')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 700));
    expect(moreMenu, findsNothing);
    expect(
      find.descendant(
        of: refusal,
        matching: find.text('Chat and Activity stay on the rail'),
      ),
      findsOneWidget,
    );
    expect(said, contains('Chat and Activity stay on the rail'));
    await g.up();
    await landed(t);
    expect(server.patches, isEmpty);
    expect(said.last, 'Moving Chat cancelled.');
  });

  testWidgets('W45-09-04: a place let go on More before it opens moves to '
      'the rail\'s last spot', (t) async {
    final (_, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks', 'members', 'computers'],
    );
    final g = await mouseDown(t, t.getCenter(rail('tasks')));
    await g.moveTo(t.getCenter(rail('more-button')));
    await t.pump(const Duration(milliseconds: 100));
    expect(moreMenu, findsNothing);
    await g.up();
    await landed(t);
    expect(server.patches.single['places'], [
      'chat',
      'activity',
      'members',
      'computers',
      'tasks',
    ]);
  });

  testWidgets('W45-09-04: held on More, More opens; let go on its menu and '
      'the place is removed with Undo, and the menu closes with the drag', (
    t,
  ) async {
    final said = listenAnnouncements(t);
    final (_, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks', 'members'],
    );
    final g = await mouseDown(t, t.getCenter(rail('tasks')));
    await g.moveTo(t.getCenter(rail('more-button')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    await t.pump();
    expect(moreMenu, findsOneWidget);
    // The copy stays over the menu.
    expect(lift, findsOneWidget);
    await g.moveTo(t.getCenter(moreMenu));
    await t.pump();
    await g.up();
    await landed(t);
    expect(server.patches.single, {
      'places': ['chat', 'activity', 'members'],
      'placesVersion': 1,
    });
    expect(said.last, 'Removed Tasks from your navigation bar');
    expect(moreMenu, findsNothing);
    await t.tap(find.text('Undo'));
    await landed(t);
    expect(server.patches.last['places'], [
      'chat',
      'activity',
      'tasks',
      'members',
    ]);
  });

  testWidgets('W45-09-04: a place in More dragged onto the rail is added '
      'where the rail made room; the menu the person opened stays', (t) async {
    final said = listenAnnouncements(t);
    final (_, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks'],
    );
    await t.tap(rail('more-button'));
    await t.pumpAndSettle();
    final row = find.descendant(of: moreMenu, matching: find.text('Wiki'));
    final g = await mouseDown(t, t.getCenter(row));
    await g.moveTo(part(t, 'activity', lower: false));
    await t.pump();
    expect(railOrder(t).take(4), ['chat', wiki, 'activity', 'tasks']);
    // The menu doesn't change during the drag; the row stays, dimmed.
    expect(row, findsOneWidget);
    expect(dimmed(row), isTrue);
    await g.up();
    await landed(t);
    expect(server.patches.single, {
      'places': ['chat', wiki, 'activity', 'tasks'],
      'placesVersion': 1,
    });
    expect(said.last, 'Added Wiki to your navigation bar, after Chat.');
    expect(moreMenu, findsOneWidget);
  });

  testWidgets('W45-09-04: a place that only didn\'t fit, dragged out of More, '
      'moves; let go back on the menu or off the rail, nothing changes', (
    t,
  ) async {
    const list = [
      'chat',
      'activity',
      'tasks',
      'members',
      'computers',
      'app:11111111-1111-4111-8111-111111111111',
      'app:22222222-2222-4222-8222-222222222222',
    ];
    final (_, server) = await mountRail(t, places: list, height: 480);
    final shown = railOrder(t)..remove('more-button');
    final hidden = list.sublist(shown.length);
    expect(hidden, isNotEmpty);
    await t.tap(rail('more-button'));
    await t.pumpAndSettle();
    const name = {
      'app:22222222-2222-4222-8222-222222222222': 'Board',
      'app:11111111-1111-4111-8111-111111111111': 'Notes',
    };
    final row = find.descendant(
      of: moreMenu,
      matching: find.text(name[hidden.last]!),
    );
    // Out onto the rail and back on the menu: put back.
    var g = await mouseDown(t, t.getCenter(row));
    await g.moveTo(part(t, 'chat', lower: false));
    await t.pump();
    expect(railOrder(t).first, hidden.last);
    await g.moveTo(t.getCenter(row));
    await t.pump();
    await g.up();
    await landed(t);
    expect(server.patches, isEmpty);
    // Off the rail and the menu: put back.
    g = await mouseDown(t, t.getCenter(row));
    await g.moveTo(const Offset(700, 400));
    await t.pump();
    await g.up();
    await landed(t);
    expect(server.patches, isEmpty);
    // On the rail: moved, not added twice; on a full rail the last shown
    // place goes into More.
    g = await mouseDown(t, t.getCenter(row));
    await g.moveTo(part(t, 'chat', lower: false));
    await t.pump();
    await g.up();
    await landed(t);
    expect(server.patches.single['places'], [
      hidden.last,
      ...list.where((k) => k != hidden.last),
    ]);
  });

  testWidgets('W45-09-04: the keyboard picks a place up with Space, moves it '
      'with the arrows and drops it with Space; the focus stays on it', (
    t,
  ) async {
    final said = listenAnnouncements(t);
    final (_, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks', 'members'],
    );
    focusPlace(t, 'tasks');
    await t.pump();
    await key(t, LogicalKeyboardKey.space);
    expect(said.last, 'Picked up Tasks.');
    expect(lift, findsOneWidget);
    await key(t, LogicalKeyboardKey.arrowDown);
    expect(said.last, 'Tasks is over Members.');
    expect(railOrder(t).take(4), ['chat', 'activity', 'members', 'tasks']);
    // Enter doesn't open a held place.
    await key(t, LogicalKeyboardKey.enter);
    await key(t, LogicalKeyboardKey.space);
    await landed(t);
    expect(server.patches.single, {
      'places': ['chat', 'activity', 'members', 'tasks'],
      'placesVersion': 1,
    });
    expect(said.last, 'Tasks dropped at the position of Members.');
    expect(focusOn(t, 'tasks'), isTrue);
  });

  testWidgets('W45-09-04: Escape puts a held place back; Enter still opens a '
      'place', (t) async {
    final said = listenAnnouncements(t);
    final (w, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks', 'members'],
    );
    focusPlace(t, 'tasks');
    await t.pump();
    await key(t, LogicalKeyboardKey.space);
    await key(t, LogicalKeyboardKey.arrowUp);
    expect(railOrder(t).take(4), ['chat', 'tasks', 'activity', 'members']);
    await key(t, LogicalKeyboardKey.escape);
    await landed(t);
    expect(said.last, 'Moving Tasks cancelled.');
    expect(railOrder(t).take(4), ['chat', 'activity', 'tasks', 'members']);
    expect(server.patches, isEmpty);
    await key(t, LogicalKeyboardKey.enter);
    await landed(t);
    expect(w.section, 'tasks');
  });

  testWidgets('W45-09-04: the keyboard over Search is refused, and a drop '
      'there changes nothing', (t) async {
    final said = listenAnnouncements(t);
    final (_, server) = await mountRailWithSearch(
      t,
      places: ['chat', 'activity', 'tasks'],
    );
    focusPlace(t, 'chat');
    await t.pump();
    await key(t, LogicalKeyboardKey.space);
    await key(t, LogicalKeyboardKey.arrowUp);
    expect(said.last, 'Search stays first');
    expect(refusal, findsOneWidget);
    await key(t, LogicalKeyboardKey.space);
    await landed(t);
    expect(server.patches, isEmpty);
    expect(said.last, 'Moving Chat cancelled.');
  });

  testWidgets('W45-09-04: a drag\'s write that meets a newer list shows the '
      'server\'s list (the store\'s 409)', (t) async {
    final (w, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks', 'members'],
    );
    server.api.routes['PATCH /servers/s1/sidebar-order'] = (o) => (
      409,
      {
        'error': 'Your places changed on another client',
        'code': 'RAIL_PLACES_VERSION_CONFLICT',
        'placesVersion': 7,
        'places': [b('members')],
        'desktopPlaces': [b('members'), b('chat'), b('activity')],
      },
    );
    final g = await mouseDown(t, t.getCenter(rail('tasks')));
    await g.moveTo(part(t, 'chat', lower: false));
    await t.pump();
    await g.up();
    await landed(t);
    expect(RailPlacesStore.of(w).snapshot(RailPlacesList.desktop)!.version, 7);
    expect(railOrder(t).take(3), ['members', 'chat', 'activity']);
    expect(
      find.text(
        'Your navigation bar was just changed on another device. The latest is shown.',
      ),
      findsOneWidget,
    );
  });

  for (final size in const [Size(856, 944), Size(944, 856)]) {
    testWidgets('W45-09-04: on a foldable (${size.width.toInt()}x'
        '${size.height.toInt()}, Android) a finger drags a place', (t) async {
      final (_, server) = await mountRail(
        t,
        places: ['chat', 'activity', 'tasks', 'members'],
        width: size.width,
        height: size.height,
      );
      final g = await t.startGesture(t.getCenter(rail('members')));
      await t.pump(const Duration(milliseconds: 600));
      await g.moveTo(part(t, 'activity', lower: false));
      await t.pump();
      expect(lift, findsOneWidget);
      await g.up();
      await landed(t);
      expect(server.patches.single['places'], [
        'chat',
        'members',
        'activity',
        'tasks',
      ]);
    });
  }

  testWidgets('W45-09-04: a narrow desktop window (390x844, Linux) has the '
      'phone\'s bar, where nothing drags', (t) async {
    final (w, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks', 'members'],
      width: 390,
      height: 844,
      platform: TargetPlatform.linux,
    );
    expect(find.byKey(const ValueKey('rail-more-button')), findsNothing);
    final tab = find.text('Activity').first;
    final g = await mouseDown(t, t.getCenter(tab));
    await g.moveBy(const Offset(40, 0));
    await t.pump();
    expect(lift, findsNothing);
    expect(RailPlaceDrag.of(w).dragging, isFalse);
    await g.up();
    await landed(t);
    expect(server.patches, isEmpty);
  });

  test('railSlotAt: halves, gaps, edges and the held place', () {
    const places = [
      (key: 'a', top: 0.0, bottom: 40.0),
      (key: 'b', top: 48.0, bottom: 88.0),
      (key: 'c', top: 96.0, bottom: 136.0),
    ];
    expect(railSlotAt(places, 'x', 10), (target: 'a', after: false));
    expect(railSlotAt(places, 'x', 30), (target: 'a', after: true));
    expect(railSlotAt(places, 'x', 44), (target: 'b', after: false));
    expect(railSlotAt(places, 'x', 200), (target: 'c', after: true));
    expect(railSlotAt(places, 'b', 60), isNull);
    expect(railSlotAt(places, 'a', 44), isNull);
    expect(railSlotAt(places, 'c', 200), isNull);
  });

  testWidgets('W45-09-04: with the places off nothing on the rail drags', (
    t,
  ) async {
    final (WorkspaceController w, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks'],
      flag: false,
    );
    final g = await mouseDown(t, t.getCenter(rail('tasks')));
    await g.moveBy(const Offset(0, -60));
    await t.pump();
    expect(lift, findsNothing);
    expect(RailPlaceDrag.of(w).dragging, isFalse);
    await g.up();
    await landed(t);
    expect(server.patches, isEmpty);
  });

  // Review #825 (Martin, /mnt/data/tmp/martin/rev-rf-825/REPORT.md).

  testWidgets('review #825 B1: places turned off during a keyboard drag end '
      'it; on again, nothing is held and the rail opens places', (t) async {
    final (w, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks', 'members'],
    );
    final drag = RailPlaceDrag.of(w);
    focusPlace(t, 'tasks');
    await t.pump();
    await key(t, LogicalKeyboardKey.space);
    await key(t, LogicalKeyboardKey.arrowDown);
    expect(drag.dragging, isTrue);
    RailPlacesFlag.of(w).debugSetEnabled(false);
    await t.pumpAndSettle();
    expect(drag.dragging, isFalse);
    expect(drag.swallowsClick, isFalse);
    RailPlacesFlag.of(w).debugSetEnabled(true);
    await t.pumpAndSettle();
    expect(lift, findsNothing);
    expect(drag.dragging, isFalse);
    await t.tap(rail('members'));
    await landed(t);
    expect(w.section, 'members');
    await key(t, LogicalKeyboardKey.escape);
    expect(t.takeException(), isNull);
    expect(server.patches, isEmpty);
  });

  testWidgets('review #825 B1: places turned off during a pointer drag; the '
      'release writes nothing and nothing throws', (t) async {
    final (w, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks', 'members'],
    );
    final g = await mouseDown(t, t.getCenter(rail('tasks')));
    await g.moveTo(part(t, 'chat', lower: false));
    await t.pump();
    expect(lift, findsOneWidget);
    RailPlacesFlag.of(w).debugSetEnabled(false);
    await t.pumpAndSettle();
    await g.up();
    await landed(t);
    expect(t.takeException(), isNull);
    expect(RailPlaceDrag.of(w).dragging, isFalse);
    expect(server.patches, isEmpty);
  });

  testWidgets('review #825 B1: a window made compact during a pointer drag '
      'ends it', (t) async {
    final (w, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks', 'members'],
    );
    final g = await mouseDown(t, t.getCenter(rail('tasks')));
    await g.moveTo(part(t, 'chat', lower: false));
    await t.pump();
    expect(lift, findsOneWidget);
    t.view.physicalSize = const Size(390, 844);
    await t.pumpAndSettle();
    await g.up();
    await landed(t);
    expect(t.takeException(), isNull);
    expect(RailPlaceDrag.of(w).dragging, isFalse);
    expect(server.patches, isEmpty);
  });

  testWidgets('review #825 B1: the workspace taken off screen during a '
      'keyboard drag ends it; Escape is the next screen\'s again', (t) async {
    final (w, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks', 'members'],
    );
    focusPlace(t, 'tasks');
    await t.pump();
    await key(t, LogicalKeyboardKey.space);
    expect(RailPlaceDrag.of(w).dragging, isTrue);
    var escapes = 0;
    await t.pumpWidget(
      MaterialApp(
        home: Focus(
          autofocus: true,
          onKeyEvent: (_, e) {
            if (e is KeyDownEvent &&
                e.logicalKey == LogicalKeyboardKey.escape) {
              escapes++;
            }
            return KeyEventResult.handled;
          },
          child: const SizedBox.expand(),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(RailPlaceDrag.of(w).dragging, isFalse);
    await key(t, LogicalKeyboardKey.escape);
    expect(t.takeException(), isNull);
    expect(escapes, 1);
    expect(server.patches, isEmpty);
  });

  testWidgets('review #825 B1: the session ended during a drag held on '
      'More: the release and More\'s timer do nothing', (t) async {
    final (w, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks', 'members'],
    );
    final g = await mouseDown(t, t.getCenter(rail('tasks')));
    await g.moveTo(t.getCenter(rail('more-button')));
    await t.pump();
    expect(lift, findsOneWidget);
    await t.pumpWidget(const SizedBox());
    w.dispose();
    await t.pump(const Duration(milliseconds: 600));
    await g.up();
    await t.pump(const Duration(milliseconds: 100));
    expect(t.takeException(), isNull);
    expect(RailPlaceDrag.of(w).dragging, isFalse);
    expect(server.patches, isEmpty);
  });

  testWidgets('review #825 B2: a finger\'s wobble within 10px after its hold '
      'is not a drag: the place\'s menu opens when it lifts', (t) async {
    final (_, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks', 'members'],
    );
    final g = await t.startGesture(t.getCenter(rail('members')));
    await t.pump(const Duration(milliseconds: 600));
    // Web railPlaces.behavior.test.tsx: (20, 90) -> (22, 94).
    await g.moveBy(const Offset(2, 4));
    await t.pump();
    expect(lift, findsNothing);
    await g.up();
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('rail-place-menu')), findsOneWidget);
    expect(server.patches, isEmpty);
  });

  testWidgets('review #825 B3: a drop after another client changed the list '
      'writes at the version the drag was made on and meets the 409', (
    t,
  ) async {
    final (w, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks', 'members'],
    );
    server.api.routes['PATCH /servers/s1/sidebar-order'] = (o) {
      final body = Map<String, dynamic>.from(
        o.data is String ? jsonDecode(o.data as String) : o.data as Map,
      );
      server.patches.add(body);
      return (
        409,
        {
          'error': 'Your places changed on another client',
          'code': 'RAIL_PLACES_VERSION_CONFLICT',
          ...server.current,
        },
      );
    };
    final g = await mouseDown(t, t.getCenter(rail('tasks')));
    await g.moveTo(part(t, 'chat', lower: false));
    await t.pump();
    expect(railOrder(t).take(4), ['tasks', 'chat', 'activity', 'members']);
    // Another client: Members out, Wiki in, at version 2.
    server.current = answer(['chat', 'activity', 'tasks', wiki], version: 2);
    await t.runAsync(w.loadSidebar);
    await t.pump();
    expect(RailPlacesStore.of(w).snapshot(RailPlacesList.desktop)!.version, 2);
    await g.up();
    await landed(t);
    expect(server.patches.single, {
      'places': ['tasks', 'chat', 'activity', 'members'],
      'placesVersion': 1,
    });
    expect(
      [
        for (final k in RailPlacesStore.of(
          w,
        ).snapshot(RailPlacesList.desktop)!.keys)
          k.wire,
      ],
      ['chat', 'activity', 'tasks', wiki],
    );
  });

  testWidgets('review #825 B4: a place dragged out of More and let go before '
      'the rail drew it there is still added', (t) async {
    final (_, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks'],
    );
    await t.tap(rail('more-button'));
    await t.pumpAndSettle();
    final row = find.descendant(of: moreMenu, matching: find.text('Wiki'));
    final g = await mouseDown(t, t.getCenter(row));
    await g.moveBy(const Offset(-20, 0));
    await g.moveTo(part(t, 'activity', lower: false));
    // No frame between the last move and the release.
    await g.up();
    await landed(t);
    expect(server.patches.single, {
      'places': ['chat', wiki, 'activity', 'tasks'],
      'placesVersion': 1,
    });
  });

  testWidgets('review #825 B5: a finger held on one server and lifted on '
      'another opens no menu', (t) async {
    final (w, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks', 'members'],
    );
    final g = await t.startGesture(t.getCenter(rail('tasks')));
    await t.pump(const Duration(milliseconds: 600));
    w.server = RaftRecord({'id': 's2', 'name': 'Beta', 'role': 'owner'});
    w.notifyListeners();
    await t.pump();
    await g.up();
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('rail-place-menu')), findsNothing);
    expect(server.patches, isEmpty);
  });

  testWidgets('review #825 M1: a mouse drag of a More row let go 8px away '
      'leaves More open and opens nothing', (t) async {
    final (w, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks'],
    );
    final section = w.section;
    await t.tap(rail('more-button'));
    await t.pumpAndSettle();
    final row = find.descendant(of: moreMenu, matching: find.text('Wiki'));
    final g = await mouseDown(t, t.getCenter(row));
    await g.moveBy(const Offset(8, 0));
    await t.pump();
    expect(lift, findsOneWidget);
    await g.up();
    await landed(t);
    expect(moreMenu, findsOneWidget);
    expect(w.section, section);
    expect(server.patches, isEmpty);
  });

  testWidgets('review #825 M2: with the rail on the right, the keyboard\'s '
      'refusal shows inside the window', (t) async {
    final side = RailSideStore()..update(RaftRailSide.end);
    addTearDown(side.dispose);
    final (_, server) = await mountRailWithSearch(
      t,
      places: ['chat', 'activity', 'tasks'],
      railSide: side,
    );
    focusPlace(t, 'chat');
    await t.pump();
    await key(t, LogicalKeyboardKey.space);
    await key(t, LogicalKeyboardKey.arrowUp);
    expect(refusal, findsOneWidget);
    final chip = t.getRect(refusal), slot = t.getRect(rail('chat'));
    expect(chip.right, lessThanOrEqualTo(slot.left));
    expect(chip.left, greaterThanOrEqualTo(0));
    await key(t, LogicalKeyboardKey.escape);
    await landed(t);
    expect(server.patches, isEmpty);
  });

  testWidgets('review #825 M3: Back during a drag puts the place back and '
      'leaves More open (Web RailPlacesNav onOpenChange)', (t) async {
    final (w, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks'],
    );
    await t.tap(rail('more-button'));
    await t.pumpAndSettle();
    final row = find.descendant(of: moreMenu, matching: find.text('Wiki'));
    final g = await mouseDown(t, t.getCenter(row));
    await g.moveTo(part(t, 'activity', lower: false));
    await t.pump();
    expect(lift, findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(RailPlaceDrag.of(w).dragging, isFalse);
    expect(lift, findsNothing);
    expect(moreMenu, findsOneWidget);
    await g.up();
    await landed(t);
    expect(server.patches, isEmpty);
    expect(railOrder(t).take(3), ['chat', 'activity', 'tasks']);
  });

  testWidgets('review #825 M3: a finger\'s hold that can now drag is felt '
      '(the sidebar\'s hold-to-drag click)', (t) async {
    final felt = <String>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method.startsWith('HapticFeedback')) {
          felt.add('${call.method} ${call.arguments}');
        }
        return null;
      },
    );
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await mountRail(t, places: ['chat', 'activity', 'tasks', 'members']);
    final g = await t.startGesture(t.getCenter(rail('tasks')));
    await t.pump(const Duration(milliseconds: 400));
    expect(felt, isEmpty);
    await t.pump(const Duration(milliseconds: 200));
    expect(felt, ['HapticFeedback.vibrate HapticFeedbackType.selectionClick']);
    await g.up();
    await t.pumpAndSettle();
  });
}
