import 'dart:async';
import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/rail_places.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/edit_navigation_bar_dialog.dart';
import 'package:raft_flutter/features/rail_places_store.dart';
import 'package:raft_ui/raft_ui.dart';

import 'message_presentation_test.dart' show MessageAdapter;
import 'support/app_services_fixture.dart';
import 'workspace_source_location_contract_test.dart'
    show mountPage, pageFixture;

// The desktop rail with the person's places on (Web 1.45 RailPlacesNav,
// RailMore, RailPlaceMenu, EditNavigationBarDialog), driven through the
// sidebar-order HTTP answer and its PATCH.

/// Installed Apps this viewer may put on the rail: id to name.
const apps = {
  '11111111-1111-4111-8111-111111111111': 'Notes',
  '22222222-2222-4222-8222-222222222222': 'Board',
  '33333333-3333-4333-8333-333333333333': 'Wiki',
};

Map<String, Object?> app(String id) => {
  'clientId': id,
  'name': apps[id],
  'iconUrl': null,
  'homepageUrl': 'https://${apps[id]!.toLowerCase()}.example',
};

Map<String, Object?> b(String key) => key.startsWith('app:')
    ? {'kind': 'app', 'key': key, 'app': app(key.substring(4))}
    : {'kind': 'built_in', 'key': key};

const defaultMobile = [
  'chat',
  'activity',
  'tasks',
  'search',
  'artifacts',
  'members',
  'computers',
  'apps',
];

Map<String, Object?> answer(
  List<String> keys, {
  int version = 1,
  List<String> mobile = defaultMobile,
  int mobileVersion = 0,
}) => {
  'pinned': [],
  'customSections': [],
  'sectionPlacements': [],
  'desktopPlaces': [for (final k in keys) b(k)],
  'places': [
    for (final k in keys)
      if (k != 'chat' && k != 'activity') b(k),
  ],
  'placesVersion': version,
  'placeableApps': [for (final id in apps.keys) app(id)],
  'mobilePlaces': [for (final k in mobile) b(k)],
  'mobilePlacesVersion': mobileVersion,
};

class RailServer {
  RailServer(this.api, List<String> keys, {List<String> mobile = defaultMobile})
    : current = answer(keys, mobile: mobile) {
    api.routes['GET /servers/s1/sidebar-order'] = (_) => current;
    api.routes['PATCH /servers/s1/sidebar-order'] = (o) {
      final body = Map<String, dynamic>.from(
        o.data is String ? jsonDecode(o.data as String) : o.data as Map,
      );
      patches.add(body);
      final desktop = body['places'] as List?;
      final mobile = body['mobilePlaces'] as List?;
      final was = current;
      current = answer(
        desktop == null
            ? [
                for (final p in was['desktopPlaces']! as List)
                  (p as Map)['key'] as String,
              ]
            : [for (final k in desktop) k as String],
        version: desktop == null
            ? was['placesVersion']! as int
            : (body['placesVersion'] as int) + 1,
        mobile: mobile == null
            ? [
                for (final p in was['mobilePlaces']! as List)
                  (p as Map)['key'] as String,
              ]
            : [for (final k in mobile) k as String],
        mobileVersion: mobile == null
            ? was['mobilePlacesVersion']! as int
            : (body['mobilePlacesVersion'] as int) + 1,
      );
      return current;
    };
  }
  final MessageAdapter api;
  Map<String, Object?> current;
  final patches = <Map<String, dynamic>>[];
}

Future<(WorkspaceController, RailServer)> mountRail(
  WidgetTester t, {
  required List<String> places,
  List<String> mobile = defaultMobile,
  bool flag = true,
  double width = 1280,
  double height = 900,
  TargetPlatform? platform,
}) async {
  final (w, api) = await pageFixture(t);
  api.routes['POST /feature-flags/evaluate'] = (_) => {
    'evaluations': [
      {'key': 'rail_places_v0', 'enabled': flag},
    ],
  };
  final server = RailServer(api, places, mobile: mobile);
  await t.runAsync(w.loadSidebar);
  RailPlacesFlag.of(w).debugSetEnabled(flag);
  await mountPage(
    t,
    w,
    false,
    width: width,
    height: height,
    platform: platform,
    builder: (context, child) => RaftToastHost(child: child!),
  );
  return (w, server);
}

/// The rail's destinations top to bottom, More included.
List<String> railOrder(WidgetTester t) {
  final items =
      find
          .byWidgetPredicate(
            (widget) =>
                widget is RaftWorkspaceRailAction &&
                (widget.key is ValueKey<String>) &&
                ((widget.key! as ValueKey<String>).value.startsWith('rail-')),
            skipOffstage: false,
          )
          .evaluate()
          .toList()
        ..sort(
          (a, b) => (a.renderObject! as RenderBox)
              .localToGlobal(Offset.zero)
              .dy
              .compareTo(
                (b.renderObject! as RenderBox).localToGlobal(Offset.zero).dy,
              ),
        );
  // The places and More; the global top bar has Search, the footer its own.
  const places = {
    'search', 'chat', 'activity', 'tasks', 'artifacts', 'members', //
    'computers', 'apps', 'more-button',
  };
  return [
    for (final e in items)
      if (((e.widget.key! as ValueKey<String>).value).replaceFirst('rail-', '')
          case final id when places.contains(id) || id.startsWith('app:'))
        id,
  ];
}

Future<void> settle(WidgetTester t) async {
  await t.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 30)),
  );
  await t.pumpAndSettle();
}

void main() {
  testWidgets('W45-09-03: the rail shows the person\'s places in their '
      'order, then More (Search is the top bar\'s here)', (t) async {
    await mountRail(t, places: ['tasks', 'members', 'chat', 'activity']);
    expect(railOrder(t), [
      'tasks',
      'members',
      'chat',
      'activity',
      'more-button',
    ]);
  });

  testWidgets('W45-09-03: with rail_places_v0 off the rail keeps Raft\'s own '
      'order and has no More', (t) async {
    await mountRail(t, places: ['tasks', 'chat', 'activity'], flag: false);
    expect(railOrder(t).take(3), ['chat', 'activity', 'tasks']);
    expect(find.byKey(const ValueKey('rail-more-button')), findsNothing);
  });

  testWidgets('W45-09-05: places that don\'t fit go into More, in order, '
      'above More places and Edit navigation bar', (t) async {
    const list = [
      'chat',
      'activity',
      'tasks',
      'members',
      'computers',
      'app:11111111-1111-4111-8111-111111111111',
      'app:22222222-2222-4222-8222-222222222222',
    ];
    final (w, _) = await mountRail(t, places: list, height: 480);
    final order = railOrder(t);
    expect(order.last, 'more-button');
    final shown = order.sublist(0, order.length - 1);
    expect(shown, list.sublist(0, shown.length));
    expect(shown.length, lessThan(list.length));
    // Every item, More included, stays inside the rail's item area.
    final area = t.getRect(find.byType(SingleChildScrollView).first);
    expect(
      t.getRect(find.byKey(const ValueKey('rail-more-button'))).bottom,
      lessThanOrEqualTo(area.bottom),
    );
    await t.tap(find.byKey(const ValueKey('rail-more-button')));
    await t.pumpAndSettle();
    final menu = find.byKey(const ValueKey('rail-more-menu'));
    expect(menu, findsOneWidget);
    String label(String key) => key.startsWith('app:')
        ? apps[key.substring(4)]!
        : key[0].toUpperCase() + key.substring(1);
    for (final key in list.sublist(shown.length)) {
      expect(
        find.descendant(of: menu, matching: find.text(label(key))),
        findsOneWidget,
      );
    }
    // More places: Raft's own and installed Apps that aren't on the list.
    expect(
      find.descendant(of: menu, matching: find.text('More places')),
      findsOneWidget,
    );
    for (final name in ['Apps', 'Wiki']) {
      expect(
        find.descendant(of: menu, matching: find.text(name)),
        findsOneWidget,
      );
    }
    expect(
      find.descendant(of: menu, matching: find.text('Edit navigation bar')),
      findsOneWidget,
    );
    await t.tap(find.descendant(of: menu, matching: find.text('Apps')));
    await settle(t);
    expect(w.section, 'apps');
  });

  testWidgets('W45-09-05: Remove from a place\'s menu saves the list without '
      'it, and Undo puts it back where it was', (t) async {
    final (_, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks', 'members'],
    );
    final gesture = await t.startGesture(
      t.getCenter(find.byKey(const ValueKey('rail-tasks'))),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await gesture.up();
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('rail-place-menu')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('rail-place-menu-remove')));
    await settle(t);
    expect(server.patches.single, {
      'places': ['chat', 'activity', 'members'],
      'placesVersion': 1,
    });
    expect(railOrder(t), ['chat', 'activity', 'members', 'more-button']);
    await t.tap(find.text('Undo'));
    await settle(t);
    expect(server.patches.last, {
      'places': ['chat', 'activity', 'tasks', 'members'],
      'placesVersion': 2,
    });
    expect(railOrder(t).take(4), ['chat', 'activity', 'tasks', 'members']);
  });

  testWidgets('W45-09-05: Chat\'s menu has no Remove; Move down moves it '
      'past its visible neighbour', (t) async {
    final (_, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks'],
    );
    final gesture = await t.startGesture(
      t.getCenter(find.byKey(const ValueKey('rail-chat'))),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await gesture.up();
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('rail-place-menu-remove')), findsNothing);
    await t.tap(find.byKey(const ValueKey('rail-place-menu-move-down')));
    await settle(t);
    expect(server.patches.single['places'], ['activity', 'chat', 'tasks']);
  });

  testWidgets('W45-09-05: a place\'s menu closes when another server is on '
      'screen, and writes nothing there', (t) async {
    final (w, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks', 'members'],
    );
    final gesture = await t.startGesture(
      t.getCenter(find.byKey(const ValueKey('rail-tasks'))),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await gesture.up();
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('rail-place-menu')), findsOneWidget);
    w.server = RaftRecord({'id': 's2', 'name': 'Beta', 'role': 'owner'});
    w.notifyListeners();
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('rail-place-menu')), findsNothing);
    expect(server.patches, isEmpty);
  });

  testWidgets('W45-09-06: Edit navigation bar moves, removes and adds, and '
      'writes only on Save', (t) async {
    final (_, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks', 'members'],
    );
    await t.tap(find.byKey(const ValueKey('rail-more-button')));
    await t.pumpAndSettle();
    await t.tap(find.text('Edit navigation bar'));
    await t.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('edit-navigation-bar-dialog')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('edit-nav-remove-chat')), findsNothing);
    await t.tap(find.byKey(const ValueKey('edit-nav-up-tasks')));
    await t.tap(find.byKey(const ValueKey('edit-nav-remove-members')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('edit-nav-add-computers')));
    await t.pump();
    expect(server.patches, isEmpty);
    await t.tap(find.byKey(const ValueKey('edit-navigation-bar-save')));
    await settle(t);
    expect(server.patches.single, {
      'places': ['chat', 'tasks', 'activity', 'computers'],
      'placesVersion': 1,
    });
    expect(
      find.byKey(const ValueKey('edit-navigation-bar-dialog')),
      findsNothing,
    );
    expect(railOrder(t).take(4), ['chat', 'tasks', 'activity', 'computers']);
    expect(
      find.byKey(const ValueKey('rail-chat')).hitTestable(),
      findsOneWidget,
    );
  });

  testWidgets('W45-09-06: a list changed on another device meanwhile is '
      'shown in the dialog with a note, and nothing closes', (t) async {
    final (w, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks'],
    );
    server.api.routes['PATCH /servers/s1/sidebar-order'] = (_) => (
      409,
      {
        'error': 'Your places changed on another client',
        'code': 'RAIL_PLACES_VERSION_CONFLICT',
        'placesVersion': 7,
        'places': [b('members')],
        'desktopPlaces': [b('members'), b('chat'), b('activity')],
      },
    );
    await t.tap(find.byKey(const ValueKey('rail-more-button')));
    await t.pumpAndSettle();
    await t.tap(find.text('Edit navigation bar'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('edit-nav-up-tasks')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('edit-navigation-bar-save')));
    await settle(t);
    expect(
      find.byKey(const ValueKey('edit-navigation-bar-conflict')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('edit-nav-place-members')),
      findsOneWidget,
    );
    expect(RailPlacesStore.of(w).snapshot(RailPlacesList.desktop)!.version, 7);
  });

  testWidgets('B5: a save after a 409 that then fails says so', (t) async {
    final (_, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks'],
    );
    server.api.routes['PATCH /servers/s1/sidebar-order'] = (_) => (
      409,
      {
        'error': 'Your places changed on another client',
        'code': 'RAIL_PLACES_VERSION_CONFLICT',
        'placesVersion': 7,
        'places': [b('tasks')],
        'desktopPlaces': [b('tasks'), b('chat'), b('activity')],
      },
    );
    await t.tap(find.byKey(const ValueKey('rail-more-button')));
    await t.pumpAndSettle();
    await t.tap(find.text('Edit navigation bar'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('edit-navigation-bar-save')));
    await settle(t);
    expect(
      find.byKey(const ValueKey('edit-navigation-bar-conflict')),
      findsOneWidget,
    );
    server.api.routes['PATCH /servers/s1/sidebar-order'] = (_) =>
        (500, {'error': 'nope'});
    await t.tap(find.byKey(const ValueKey('edit-navigation-bar-save')));
    await settle(t);
    expect(
      find.text("Couldn't save your navigation bar. Try again."),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('edit-navigation-bar-dialog')),
      findsOneWidget,
    );
  });

  testWidgets('R2-B2: a second Save in the same frame does not close the '
      'dialog while the first is out', (t) async {
    final (_, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks'],
    );
    final answer = Completer<Object?>();
    server.api.routes['PATCH /servers/s1/sidebar-order'] = (_) => answer.future;
    await t.tap(find.byKey(const ValueKey('rail-more-button')));
    await t.pumpAndSettle();
    await t.tap(find.text('Edit navigation bar'));
    await t.pumpAndSettle();
    final save = find.byKey(const ValueKey('edit-navigation-bar-save'));
    await t.tap(save);
    await t.tap(save, warnIfMissed: false);
    await t.pump();
    await t.pump();
    expect(
      find.byKey(const ValueKey('edit-navigation-bar-dialog')),
      findsOneWidget,
    );
    answer.complete(answer2(['chat', 'activity', 'tasks'], 2));
    await settle(t);
    expect(
      find.byKey(const ValueKey('edit-navigation-bar-dialog')),
      findsNothing,
    );
  });

  testWidgets('B2: the dialog closed by another server while its save is out '
      'takes the late answer quietly', (t) async {
    final (w, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks'],
    );
    final answer = Completer<Object?>();
    server.api.routes['PATCH /servers/s1/sidebar-order'] = (_) => answer.future;
    await t.tap(find.byKey(const ValueKey('rail-more-button')));
    await t.pumpAndSettle();
    await t.tap(find.text('Edit navigation bar'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('edit-nav-up-tasks')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('edit-navigation-bar-save')));
    await t.pump();
    w.server = RaftRecord({'id': 's2', 'name': 'Beta', 'role': 'owner'});
    w.notifyListeners();
    await t.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('edit-navigation-bar-dialog')),
      findsNothing,
    );
    answer.complete(answer2(['chat', 'tasks', 'activity'], 2));
    await settle(t);
    expect(t.takeException(), isNull);
  });

  testWidgets('W45-09-06: the dialog closes when another server is on '
      'screen', (t) async {
    final (w, _) = await mountRail(t, places: ['chat', 'activity', 'tasks']);
    await t.tap(find.byKey(const ValueKey('rail-more-button')));
    await t.pumpAndSettle();
    await t.tap(find.text('Edit navigation bar'));
    await t.pumpAndSettle();
    w.server = RaftRecord({'id': 's2', 'name': 'Beta', 'role': 'owner'});
    w.notifyListeners();
    await t.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('edit-navigation-bar-dialog')),
      findsNothing,
    );
  });

  for (final scale in [1.0, 3.1]) {
    testWidgets('W45-09-06: the dialog fits a 360x800 phone at text scale '
        '$scale', (t) async {
      final (w, api) = await pageFixture(t);
      RailServer(api, ['chat', 'activity', 'tasks', 'members', 'computers']);
      await t.runAsync(w.loadSidebar);
      t.view
        ..physicalSize = const Size(360, 800)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final look = (label: 'Place', icon: const RaftIcon(RaftGlyph.users));
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(dark: false),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: withAppServices(
            Builder(
              builder: (context) => Center(
                child: RaftButton(
                  key: const ValueKey('open'),
                  label: 'Open',
                  onPressed: () => showEditNavigationBarDialog(
                    context,
                    w,
                    fixed: [look],
                    builtIns: {
                      for (final id in RailBuiltIn.values)
                        if (id != RailBuiltIn.search) id: look,
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.byKey(const ValueKey('open')));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(
        find.byKey(const ValueKey('edit-navigation-bar-dialog')),
        findsOneWidget,
      );
      await t.scrollUntilVisible(
        find.byKey(const ValueKey('edit-nav-add-apps')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(
        find.byKey(const ValueKey('edit-navigation-bar-save')).hitTestable(),
        findsOneWidget,
      );
    });
  }
}

Map<String, Object?> answer2(List<String> keys, int version) =>
    answer(keys, version: version);
