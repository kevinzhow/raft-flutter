// Web 1.45 appCardSource.ts and yoursApps.ts `appMakerNames`: a Yours card
// for an App built here says "Built in-house · by {name}", from the Server's
// people the page already has. Driven over a fake HTTP transport, so the name
// comes from the member list as the server reads it.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/integrations_views.dart';
import 'package:raft_ui/raft_ui.dart';

import 'support/integ_fixture.dart';

/// An App built on this Server, by [maker] (null: by nobody known).
Map<String, dynamic> _built({
  String? maker = 'u1',
  String name = 'Built Here',
}) => {
  'id': 'built',
  'clientId': 'built-client',
  'serverId': 's1',
  'appType': 'server_local',
  'name': name,
  'description': 'Ours',
  'publishStatus': 'private',
  'createdByUserId': ?maker,
};

Map<String, dynamic> _member({String displayName = 'Grace'}) => {
  'userId': 'u1',
  'name': 'grace',
  'displayName': displayName,
  'role': 'member',
};

final _card = find.byKey(const ValueKey('connected-app-item-built'));

String? _source(WidgetTester t) => t.widget<RaftAppCard>(_card).source;

/// The Apps page with [app] built here; [members] answers the Server's
/// people. [preload] reads them before the page mounts, as a real session
/// does on server selection. [listed] also offers it under Discover.
Future<WorkspaceController> _mount(
  WidgetTester t, {
  Map<String, dynamic>? app,
  List<Map<String, dynamic>> members = const [],
  bool preload = true,
  bool listed = false,
  Size size = const Size(1280, 2400),
  double textScale = 1,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final (w, a) = (await t.runAsync(() => integFixture('owner')))!;
  addTearDown(w.dispose);
  a.routes['GET /integrations/clients'] = (_) => [app ?? _built()];
  a.routes['GET /integrations/marketplace'] = (_) => <dynamic>[];
  a.routes['GET /integrations/overview'] = (_) => <dynamic>[];
  a.routes['GET /servers/s1/members'] = (_) => members;
  if (listed) {
    a.routes['GET /integrations/marketplace/listings'] = (_) => {
      'items': [
        {'kind': 'app', 'id': 'app:built', 'app': app ?? _built()},
      ],
      'total': 1,
    };
  }
  if (preload) await t.runAsync(() => w.entityDirectory.preload());
  await t.pumpWidget(
    MaterialApp(
      theme: raftTheme(),
      builder: (context, page) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: page!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(child: IntegrationsView(controller: w)),
      ),
    ),
  );
  await t.pumpAndSettle();
  expect(_card, findsOne);
  return w;
}

void main() {
  testWidgets('a card for an App built here names who made it', (t) async {
    await _mount(t, members: [_member()]);
    expect(_source(t), 'Built in-house · by Grace');
  });

  testWidgets('the name they go by, else the one they signed up with', (
    t,
  ) async {
    await _mount(t, members: [_member(displayName: '')]);
    expect(_source(t), 'Built in-house · by grace');
  });

  testWidgets('a maker who left the Server names no one', (t) async {
    await _mount(t, members: const []);
    expect(_source(t), 'Built in-house');
  });

  testWidgets('an App built here with no maker on record names no one', (
    t,
  ) async {
    await _mount(t, app: _built(maker: null), members: [_member()]);
    expect(_source(t), 'Built in-house');
  });

  testWidgets('the name shows as soon as the people land, without the page '
      'reading them itself', (t) async {
    final w = await _mount(t, members: [_member()], preload: false);
    // The page asks for no member list of its own (Web reads the one the
    // page already has), so until the directory has them the card says only
    // where the App came from.
    expect(_source(t), 'Built in-house');
    await t.runAsync(() => w.entityDirectory.preload());
    await t.pumpAndSettle();
    expect(_source(t), 'Built in-house · by Grace');
  });

  testWidgets('a Discover card says where the App came from and names no '
      'one', (t) async {
    // Web's DiscoverAppsList passes no maker name: Discover is about the App
    // on offer, not about who here made it.
    await _mount(t, members: [_member()], listed: true);
    await t.tap(find.byKey(const ValueKey('connected-apps-tab-discover')));
    await t.pumpAndSettle();
    final offered = find.byKey(
      const ValueKey('apps-marketplace-row-app:built'),
    );
    expect(offered, findsOne);
    expect(t.widget<RaftAppCard>(offered).source, 'Built in-house');
  });

  for (final scale in [1.0, 3.1]) {
    testWidgets('a long maker name fits a phone at text scale $scale', (
      t,
    ) async {
      await _mount(
        t,
        app: _built(name: 'A tool with a rather long name of its own'),
        members: [
          _member(displayName: 'Grace Alexandra Hopper-Montgomery III'),
        ],
        size: const Size(360, 800),
        textScale: scale,
      );
      expect(
        _source(t),
        'Built in-house · by Grace Alexandra Hopper-Montgomery III',
      );
      expect(t.takeException(), isNull, reason: 'nothing overflows');
    });
  }
}
