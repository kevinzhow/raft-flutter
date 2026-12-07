import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/rail_places.dart';
import 'package:raft_flutter/features/rail_places_store.dart';

import 'rail_places_rail_test.dart' show mountRail;

// The phone's bottom tab bar in the person's own order (W45-09-08): the
// server's phone-and-tablet list (mobilePlaces, Web 1.45 shared
// railPlaces.ts RAIL_MOBILE_PLACE_IDS; servers.ts mobile_places:updated)
// orders the bar's tabs. Web reads no such list; Raft's phone apps do.

const _tabs = {
  'mobile-tab-home': 'chat',
  'mobile-tab-activity': 'activity',
  'mobile-tab-tasks': 'tasks',
  'mobile-tab-search': 'search',
};

/// The bar's tabs left to right.
List<String> barOrder(WidgetTester t) {
  final found = [
    for (final MapEntry(:key, :value) in _tabs.entries)
      if (find.byKey(Key(key)).evaluate().isNotEmpty)
        (t.getTopLeft(find.byKey(Key(key))).dx, value),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  return [for (final (_, id) in found) id];
}

Future<void> mountPhone(
  WidgetTester t, {
  required List<String> mobile,
  bool flag = true,
}) async {
  await mountRail(
    t,
    places: ['chat', 'activity', 'tasks'],
    mobile: mobile,
    flag: flag,
    width: 390,
    height: 844,
    platform: TargetPlatform.android,
  );
}

void main() {
  const mobile = [
    'search',
    'members',
    'tasks',
    'chat',
    'artifacts',
    'activity',
    'computers',
    'apps',
  ];

  testWidgets('W45-09-08: the bar shows its tabs in the person\'s phone '
      'order', (t) async {
    await mountPhone(t, mobile: mobile);
    expect(barOrder(t), ['search', 'tasks', 'chat', 'activity']);
  });

  testWidgets('W45-09-08: with rail_places_v0 off the bar keeps Raft\'s '
      'order', (t) async {
    await mountPhone(t, mobile: mobile, flag: false);
    expect(barOrder(t), ['chat', 'activity', 'tasks', 'search']);
  });

  testWidgets('W45-09-08: a new phone order (written here or pushed from '
      'another device) moves the tabs', (t) async {
    final (w, server) = await mountRail(
      t,
      places: ['chat', 'activity', 'tasks'],
      width: 390,
      height: 844,
      platform: TargetPlatform.android,
    );
    expect(barOrder(t), ['chat', 'activity', 'tasks', 'search']);
    final next = [
      for (final wire in ['activity', 'search', 'chat', 'tasks'])
        RailPlaceKey.parse(wire, RailPlacesList.mobile)!,
    ];
    final saved = await t.runAsync(
      () => RailPlacesStore.of(w).save(RailPlacesList.mobile, next),
    );
    await t.pumpAndSettle();
    expect(saved, RailPlacesSaveResult.saved);
    expect(server.patches.single['mobilePlaces'], [
      'activity',
      'search',
      'chat',
      'tasks',
    ]);
    expect(barOrder(t), ['activity', 'search', 'chat', 'tasks']);
  });
}
