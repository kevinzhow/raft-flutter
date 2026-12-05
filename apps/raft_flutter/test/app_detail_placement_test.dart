// Web 1.45 appDetailHost.ts and ConnectedAppDetail.tsx: on the Apps page an
// App's details are a column beside the list from 768px while the page's
// region holds the list's 360 and the details' 360, else they cover the list
// with Back; Settings › Applications has no host, so they are a centred
// dialog.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/apps_route.dart';
import 'package:raft_flutter/features/integrations_views.dart';
import 'package:raft_ui/raft_ui.dart';

import 'parity/cases/screens/screen_fixture.dart';

final _github = {
  'id': 'github',
  'clientId': 'github-client',
  'serverId': 'elsewhere',
  'appType': 'third_party_global',
  'name': 'GitHub Issues',
  'description': 'Issues for agents',
  'publisherName': 'Octo Labs',
  'privateShared': false,
  'publishStatus': 'published',
  'installedAt': '2026-11-01T00:00:00Z',
};
final _notion = {
  ..._github,
  'id': 'notion',
  'clientId': 'notion-client',
  'name': 'Notion Sync',
};

Future<void> mountAppsPage(
  WidgetTester tester, {
  required Size size,
  bool page = true,
}) async {
  final client = ScreenFixtureClient(
    (method, route, query) => switch (route) {
      '/integrations/marketplace' => [_github, _notion],
      '/mcp/apps' => {'apps': <Object?>[]},
      '/integrations/marketplace/listings' => {'items': [], 'total': 0},
      _ => const <Object?>[],
    },
    user: const {'id': 'ada'},
    server: 'workspace',
  );
  final workspace = WorkspaceController(client)
    ..server = RaftRecord({
      'id': 'workspace',
      'slug': 'garden',
      'name': 'Garden',
      'role': 'owner',
    });
  addTearDown(workspace.dispose);
  addTearDown(client.dispose);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: raftTheme().copyWith(platform: TargetPlatform.linux),
      home: Scaffold(
        body: page
            ? AppsRoute(workspace: workspace)
            : IntegrationsView(controller: workspace),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _card(String id) => find.byKey(ValueKey('connected-app-item-$id'));
bool _selected(WidgetTester tester, String id) =>
    tester.widget<RaftAppCard>(_card(id)).selected;
final _detail = find.byKey(const ValueKey('connected-app-installed-detail'));
final _panel = find.byKey(const ValueKey('app-detail-panel'));

Future<void> openAppDetail(WidgetTester tester, String id) async {
  await tester.tap(_card(id), warnIfMissed: false);
  await tester.pumpAndSettle();
}

void main() {
  test('where the details stand: beside, over the list, or a dialog', () {
    expect(
      raftAppDetailPlacement(hosted: true, window: 1280, region: 1000),
      RaftAppDetailPlacement.beside,
    );
    // The page's region can't hold 360 + 360.
    expect(
      raftAppDetailPlacement(hosted: true, window: 1280, region: 700),
      RaftAppDetailPlacement.cover,
    );
    // Under the desktop breakpoint, whatever the region.
    expect(
      raftAppDetailPlacement(hosted: true, window: 760, region: 760),
      RaftAppDetailPlacement.cover,
    );
    expect(
      raftAppDetailPlacement(hosted: false, window: 1280, region: 1000),
      RaftAppDetailPlacement.dialog,
    );
  });

  testWidgets('a wide Apps page shows the details beside the list', (
    tester,
  ) async {
    await mountAppsPage(tester, size: const Size(1280, 900));
    await openAppDetail(tester, 'github');
    expect(_panel, findsOneWidget);
    expect(find.ancestor(of: _panel, matching: _detail), findsOneWidget);
    expect(find.byType(RaftDialog), findsNothing);
    // The list stays in reach, its open card selected.
    expect(_card('notion').hitTestable(), findsOneWidget);
    expect(_selected(tester, 'github'), isTrue);
    expect(_selected(tester, 'notion'), isFalse);
    final list = tester.getRect(_card('notion'));
    final column = tester.getRect(_panel);
    expect(column.left, greaterThanOrEqualTo(list.right));

    // Another card replaces it: one App's details at a time.
    await openAppDetail(tester, 'notion');
    expect(_panel, findsOneWidget);
    expect(_selected(tester, 'notion'), isTrue);
    expect(_selected(tester, 'github'), isFalse);

    await tester.tap(find.byKey(const ValueKey('app-detail-panel-close')));
    await tester.pumpAndSettle();
    expect(_panel, findsNothing);
    expect(_selected(tester, 'notion'), isFalse);
  });

  testWidgets('a narrow Apps page covers the list, with Back', (tester) async {
    await mountAppsPage(tester, size: const Size(390, 844));
    await openAppDetail(tester, 'github');
    expect(_panel, findsOneWidget);
    expect(find.byType(RaftDialog), findsNothing);
    expect(_card('notion').hitTestable(), findsNothing);
    expect(find.byKey(const ValueKey('app-detail-panel-close')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('app-detail-panel-back')));
    await tester.pumpAndSettle();
    expect(_panel, findsNothing);
    expect(_card('notion').hitTestable(), findsOneWidget);
  });

  testWidgets('Escape closes the details beside the list', (tester) async {
    await mountAppsPage(tester, size: const Size(1280, 900));
    await openAppDetail(tester, 'github');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(_panel, findsNothing);
  });

  testWidgets('Settings › Applications keeps the centred dialog', (
    tester,
  ) async {
    await mountAppsPage(tester, size: const Size(1280, 900), page: false);
    await openAppDetail(tester, 'github');
    expect(_panel, findsNothing);
    expect(
      find.ancestor(of: find.byType(RaftDialog), matching: _detail),
      findsOneWidget,
    );
  });
}
