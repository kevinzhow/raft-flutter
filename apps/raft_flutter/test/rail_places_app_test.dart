import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/rail_places_store.dart';
import 'package:raft_flutter/features/workspace_rail_places.dart';
import 'package:raft_ui/raft_ui.dart';

import 'support/app_services_fixture.dart';
import 'workspace_source_location_contract_test.dart' show pageFixture;

import 'rail_places_rail_test.dart' show answer, mountRail, settle;

// An installed App's place on the rail (W45-09-07; Web 1.45
// railPlaceActions.ts useOpenRailApp, RailPlaceUnavailable.tsx): it opens
// the App's homepage outside Raft (Web's path off Raft Desktop); before that
// the places are read again unless the last read is recent (15 s), and an
// App that stopped being usable here shows its empty state in the main area
// until the person goes elsewhere.

const notes = 'app:11111111-1111-4111-8111-111111111111';

Future<List<String>> launches(WidgetTester t) async {
  final launched = <String>[];
  const channel = MethodChannel('plugins.flutter.io/url_launcher');
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
    call,
  ) async {
    if (call.method == 'launch') {
      launched.add((call.arguments as Map)['url'] as String);
    }
    return true;
  });
  addTearDown(
    () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      null,
    ),
  );
  return launched;
}

/// The server's answer once Notes stopped being usable: off the list and
/// out of the Apps that may be placed.
Map<String, Object?> withoutNotes() {
  final next = answer(['chat', 'activity', 'tasks']);
  next['placeableApps'] = [
    for (final a in next['placeableApps']! as List)
      if ((a as Map)['name'] != 'Notes') a,
  ];
  return next;
}

void main() {
  testWidgets('W45-09-07: an App\'s place opens its homepage', (t) async {
    final launched = await launches(t);
    await mountRail(t, places: ['chat', 'activity', notes, 'tasks']);
    await t.tap(find.byKey(const ValueKey('rail-$notes')));
    await settle(t);
    expect(launched, ['https://notes.example']);
    expect(find.byKey(const ValueKey('rail-place-unavailable')), findsNothing);
  });

  testWidgets('W45-09-07: an App no longer usable here shows its empty state '
      'in the main area, and Go to Apps opens Apps', (t) async {
    final launched = await launches(t);
    final (w, server) = await mountRail(
      t,
      places: ['chat', 'activity', notes, 'tasks'],
    );
    // The last read is old: opening reads the places again first.
    RailPlacesStore.of(w).debugForgetRead();
    server.current = withoutNotes();
    await t.tap(find.byKey(const ValueKey('rail-$notes')));
    await settle(t);
    expect(launched, isEmpty);
    expect(find.byKey(const ValueKey('rail-place-unavailable')), findsOne);
    expect(find.text("Notes isn't on Alpha anymore"), findsOne);
    expect(find.byKey(ValueKey('rail-$notes')), findsNothing);
    await t.tap(
      find.byKey(const ValueKey('rail-place-unavailable-go-to-apps')),
    );
    await settle(t);
    expect(w.section, 'apps');
    expect(find.byKey(const ValueKey('rail-place-unavailable')), findsNothing);
  });

  testWidgets('W45-09-07: the empty state goes when the person goes '
      'elsewhere', (t) async {
    await launches(t);
    final (w, server) = await mountRail(
      t,
      places: ['chat', 'activity', notes, 'tasks'],
    );
    RailPlacesStore.of(w).debugForgetRead();
    server.current = withoutNotes();
    await t.tap(find.byKey(const ValueKey('rail-$notes')));
    await settle(t);
    expect(find.byKey(const ValueKey('rail-place-unavailable')), findsOne);
    await t.tap(find.byKey(const ValueKey('rail-tasks')));
    await settle(t);
    expect(w.section, 'tasks');
    expect(find.byKey(const ValueKey('rail-place-unavailable')), findsNothing);
  });

  for (final scale in [1.0, 3.1]) {
    testWidgets('W45-09-07: the empty state fits a 360x800 phone at text '
        'scale $scale and scrolls to Go to Apps', (t) async {
      final (w, _) = await pageFixture(t);
      RailPlacesFlag.of(w).debugSetEnabled(true);
      t.view
        ..physicalSize = const Size(360, 800)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      var went = false;
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(dark: false),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: withAppServices(
            RailPlaceUnavailable(w: w, onGoToApps: () => went = true),
          ),
        ),
      );
      RailPlacesStore.of(w).showUnavailable(
        '11111111-1111-4111-8111-111111111111',
        'A notes App with a long name',
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      final go = find.byKey(
        const ValueKey('rail-place-unavailable-go-to-apps'),
      );
      await t.scrollUntilVisible(go, 100);
      await t.tap(go.hitTestable());
      await t.pump();
      expect(went, isTrue);
      expect(
        find.byKey(const ValueKey('rail-place-unavailable')),
        findsNothing,
      );
    });
  }

  testWidgets('R2-B1: with rail_places_v0 turning on after start, an App no '
      'longer usable still shows its empty state', (t) async {
    final launched = await launches(t);
    final (w, server) = await mountRail(
      t,
      places: ['chat', 'activity', notes, 'tasks'],
      flag: false,
    );
    // A read that still lists Notes but no longer as usable here, then the
    // flag's answer: nothing but the rail hears it.
    final next = answer(['chat', 'activity', notes, 'tasks']);
    next['placeableApps'] = [
      for (final a in next['placeableApps']! as List)
        if ((a as Map)['name'] != 'Notes') a,
    ];
    server.current = next;
    await t.runAsync(w.loadSidebar);
    await settle(t);
    RailPlacesFlag.of(w).debugSetEnabled(true);
    await settle(t);
    expect(find.byKey(const ValueKey('rail-$notes')), findsOne);
    expect(RailPlacesStore.of(w).fresh, isTrue);
    await t.tap(find.byKey(const ValueKey('rail-$notes')));
    await settle(t);
    expect(launched, isEmpty);
    expect(RailPlacesStore.of(w).unavailable, isNotNull);
    expect(find.byKey(const ValueKey('rail-place-unavailable')), findsOne);
  });

  group('review #823', () {
    Future<WorkspaceController> unavailableShown(
      WidgetTester t, {
      String? at,
    }) async {
      await launches(t);
      final (w, server) = await mountRail(
        t,
        places: ['chat', 'activity', notes, 'tasks'],
      );
      if (at != null) {
        await t.tap(find.byKey(ValueKey('rail-$at')));
        await settle(t);
      }
      RailPlacesStore.of(w).debugForgetRead();
      server.current = withoutNotes();
      await t.tap(find.byKey(const ValueKey('rail-$notes')));
      await settle(t);
      expect(find.byKey(const ValueKey('rail-place-unavailable')), findsOne);
      return w;
    }

    testWidgets('B6: tapping the place already on screen takes the empty '
        'state away', (t) async {
      final w = await unavailableShown(t, at: 'chat');
      expect(w.section, 'chat');
      await t.tap(find.byKey(const ValueKey('rail-chat')));
      await settle(t);
      expect(
        find.byKey(const ValueKey('rail-place-unavailable')),
        findsNothing,
      );
    });

    testWidgets('B6: rail_places_v0 turning off takes the empty state '
        'away', (t) async {
      final w = await unavailableShown(t);
      RailPlacesFlag.of(w).debugSetEnabled(false);
      await settle(t);
      expect(
        find.byKey(const ValueKey('rail-place-unavailable')),
        findsNothing,
      );
    });

    testWidgets('B6: what the empty state covers takes no focus and reads '
        'nothing out', (t) async {
      await unavailableShown(t);
      final covered = find.byKey(const ValueKey('rail-place-covered'));
      expect(covered, findsOne);
      expect(
        t
            .widget<ExcludeFocus>(
              find
                  .descendant(of: covered, matching: find.byType(ExcludeFocus))
                  .first,
            )
            .excluding,
        isTrue,
      );
      expect(
        t
            .widget<ExcludeSemantics>(
              find
                  .descendant(
                    of: covered,
                    matching: find.byType(ExcludeSemantics),
                  )
                  .first,
            )
            .excluding,
        isTrue,
      );
    });

    testWidgets('B7: an App whose homepage is not http(s) does not open', (
      t,
    ) async {
      final launched = await launches(t);
      final (w, server) = await mountRail(
        t,
        places: ['chat', 'activity', notes],
      );
      for (final url in ['file:///etc/passwd', 'javascript:alert(1)', '']) {
        final next = answer(['chat', 'activity', notes]);
        for (final a in next['placeableApps']! as List) {
          (a as Map)['homepageUrl'] = url;
        }
        for (final p in next['desktopPlaces']! as List) {
          if ((p as Map)['app'] case final Map app) app['homepageUrl'] = url;
        }
        server.current = next;
        RailPlacesStore.of(w).debugForgetRead();
        await t.tap(find.byKey(const ValueKey('rail-$notes')));
        await settle(t);
      }
      expect(launched, isEmpty);
    });

    testWidgets('M5: no Go to Apps for someone who can\'t open Apps', (
      t,
    ) async {
      final (w, _) = await pageFixture(t);
      w.server = RaftRecord({'id': 's1', 'name': 'Alpha', 'role': 'guest'});
      RailPlacesFlag.of(w).debugSetEnabled(true);
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(dark: false),
          home: withAppServices(RailPlaceUnavailable(w: w, onGoToApps: () {})),
        ),
      );
      RailPlacesStore.of(w).showUnavailable('x', 'Notes');
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('rail-place-unavailable')), findsOne);
      expect(
        find.byKey(const ValueKey('rail-place-unavailable-go-to-apps')),
        findsNothing,
      );
    });
  });
}
