// Web 1.45 IntegrationsSection, YoursAppsList and DiscoverAppsList: the Apps
// page in two scopes. Yours holds every App this Server has, those that need
// someone first; Discover lists the Marketplace for the people who add Apps.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/app_view.dart';
import 'package:raft_flutter/features/connected_app_editor.dart';
import 'package:raft_flutter/features/discover_apps.dart';
import 'package:raft_flutter/features/integrations_views.dart';
import 'package:raft_ui/raft_ui.dart';

import 'parity/cases/screens/screen_fixture.dart';

const _listings = '/integrations/marketplace/listings';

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
final _waiting = {
  ..._github,
  'id': 'waiting',
  'clientId': 'waiting-client',
  'name': 'Waiting App',
  'permissionApprovalRequired': true,
};
final _built = {
  'id': 'built',
  'clientId': 'built-client',
  'serverId': 'workspace',
  'appType': 'server_local',
  'name': 'Built Here',
  'publishStatus': 'private',
};
final _own = {
  'id': 'own',
  'clientId': 'own-client',
  'serverId': 'workspace',
  'appType': 'server_local',
  'name': 'Own Tool',
  'publishStatus': 'private',
  'installationId': 'own-install',
};
final _service = {
  'id': 'notion-app',
  'name': 'Notion',
  'description': 'Docs',
  'source': {
    'kind': 'template',
    'templateKey': 'notion',
    'maintainedByRaft': true,
  },
  'status': {'defaultConnectionStatus': 'connected'},
};
final _linearListing = {
  'kind': 'mcp',
  'id': 'mcp:linear',
  'templateKey': 'linear',
  'name': 'Linear',
  'description': 'Issues and projects',
  'homepageUrl': 'https://linear.app',
  'category': 'Productivity & Collaboration',
  'installed': false,
};

class _Page {
  _Page(this.client, this.workspace);
  final ScreenFixtureClient client;
  final WorkspaceController workspace;
  final posts = <(String, Object?)>[];
}

Future<_Page> _mount(
  WidgetTester tester, {
  String role = 'owner',
  bool standalone = true,
}) async {
  late _Page page;
  final client = ScreenFixtureClient(
    (method, route, query) {
      if (method != 'GET') {
        page.posts.add((route, query));
        if (route == '/mcp/apps') {
          return {
            ..._service,
            'id': 'linear-app',
            'name': 'Linear',
            'source': {'kind': 'template', 'templateKey': 'linear'},
          };
        }
        return const <String, Object?>{};
      }
      return switch (route) {
        '/integrations/clients' => [_built, _own],
        '/integrations/marketplace' => [_github, _waiting],
        '/integrations/overview' => const <Object>[],
        '/mcp/apps' => {
          'apps': [_service],
        },
        _listings => {
          'items': [_linearListing],
          'nextCursor': null,
          'total': 7,
        },
        _ => const <String, Object?>{},
      };
    },
    user: const {'id': 'ada'},
    server: 'workspace',
  );
  final workspace = WorkspaceController(client)
    ..server = RaftRecord({'id': 'workspace', 'name': 'Garden', 'role': role});
  page = _Page(client, workspace);
  addTearDown(workspace.dispose);
  addTearDown(client.dispose);
  tester.view.physicalSize = const Size(1280, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: raftTheme().copyWith(platform: TargetPlatform.linux),
      home: Scaffold(
        body: IntegrationsView(controller: workspace, standalone: standalone),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return page;
}

Finder _count(String scope, String count) => find.descendant(
  of: find.byKey(ValueKey('connected-apps-tab-$scope')),
  matching: find.text(count),
);

void main() {
  testWidgets('a manager switches between Yours and Discover, with counts', (
    tester,
  ) async {
    await _mount(tester);
    expect(_count('yours', '5'), findsOneWidget);
    expect(_count('discover', '7'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('connected-apps-tab-discover')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('apps-marketplace-row-mcp:linear')),
      findsOneWidget,
    );
    // Discover has Category and no Type or Sort; Yours has Source.
    expect(
      find.byKey(const ValueKey('connected-apps-category-filter')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('apps-filter-origin')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('connected-apps-tab-yours')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('apps-filter-origin')), findsOneWidget);
  });

  testWidgets('a member has Yours alone, and its cards have no step', (
    tester,
  ) async {
    await _mount(tester, role: 'member');
    expect(
      find.byKey(const ValueKey('connected-apps-tab-discover')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('connected-apps-tab-yours')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('connected-app-item-waiting')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('app-card-action')), findsNothing);
  });

  testWidgets(
    'Yours holds installed, connected and built Apps, waiting first',
    (tester) async {
      await _mount(tester);
      final order = [
        for (final id in ['waiting', 'github', 'notion-app', 'built'])
          tester.getTopLeft(find.byKey(ValueKey('connected-app-item-$id'))),
      ];
      // Reading order: rows top to bottom, two cards a row.
      final sorted = [...order]
        ..sort(
          (a, b) => a.dy != b.dy ? a.dy.compareTo(b.dy) : a.dx.compareTo(b.dx),
        );
      expect(order, sorted);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('connected-app-item-waiting')),
          matching: find.text('Update needs your approval'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('connected-app-item-built')),
          matching: find.text('Built in-house'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('the Source filter narrows Yours and Clear all brings it back', (
    tester,
  ) async {
    await _mount(tester);
    await tester.tap(find.byKey(const ValueKey('apps-filter-origin')));
    await tester.pumpAndSettle();
    // The cards' own words take no press; the menu's do.
    await tester.tap(find.text('Built in-house').hitTestable());
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('connected-app-item-built')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('connected-app-item-github')),
      findsNothing,
    );
    await tester.enterText(
      find.byKey(const ValueKey('connected-apps-search')),
      'nothing like it',
    );
    await tester.pumpAndSettle();
    expect(find.text('No apps match this view'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('apps-no-match-clear-all')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('connected-app-item-github')),
      findsOneWidget,
    );
  });

  testWidgets("a Discover card opens the service's details; Add makes it", (
    tester,
  ) async {
    final page = await _mount(tester);
    await tester.tap(find.byKey(const ValueKey('connected-apps-tab-discover')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Linear'), warnIfMissed: false);
    await tester.pumpAndSettle();
    final detail = find.byKey(const ValueKey('apps-discover-service-detail'));
    expect(detail, findsOneWidget);
    expect(
      find.descendant(of: detail, matching: find.text('linear.app')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('apps-discover-detail-add')));
    await tester.pumpAndSettle();
    expect(page.posts.map((post) => post.$1), contains('/mcp/apps'));
    // The service's own editor takes the listing's place.
    expect(detail, findsNothing);
  });

  testWidgets("a card's Add makes the service; one Add at a time", (
    tester,
  ) async {
    final page = await _mount(tester);
    await tester.tap(find.byKey(const ValueKey('connected-apps-tab-discover')));
    await tester.pumpAndSettle();
    final row = find.byKey(const ValueKey('apps-marketplace-row-mcp:linear'));
    await tester.tap(
      find.descendant(
        of: row,
        matching: find.byKey(const ValueKey('app-card-add')),
      ),
    );
    await tester.pumpAndSettle();
    expect(page.posts.where((post) => post.$1 == '/mcp/apps'), hasLength(1));
  });

  testWidgets('a viewer who cannot add sees the listing without Add', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: DiscoverServiceDetail(
              listing: _linearListing,
              view: listingView(
                _linearListing,
                const AppViewContext(
                  serverId: 'workspace',
                  canManage: false,
                  promptTextConsent: false,
                ),
              ),
              adding: false,
              onClose: () {},
            ),
          ),
        ),
      ),
    );
    expect(find.text('Linear'), findsWidgets);
    expect(find.text('Information'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('apps-discover-detail-add')),
      findsNothing,
    );
  });

  testWidgets(
    "the installed detail: Remove for another Server's App, Edit for one built here",
    (tester) async {
      final page = await _mount(tester);
      await tester.tap(
        find.byKey(const ValueKey('connected-app-item-github')),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      final detail = find.byKey(
        const ValueKey('connected-app-installed-detail'),
      );
      expect(detail, findsOneWidget);
      expect(find.text('Installed app'), findsNothing);
      expect(
        find.byKey(const ValueKey('connected-app-installed-edit')),
        findsNothing,
      );
      expect(find.text('Remove from Garden'), findsOneWidget);
      final remove = find.byKey(
        const ValueKey('connected-app-installed-uninstall'),
      );
      await tester.ensureVisible(remove);
      await tester.tap(remove);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('connected-app-uninstall-confirm-button')),
      );
      await tester.pumpAndSettle();
      expect(
        page.posts.map((post) => post.$1),
        contains('/integrations/marketplace/github/install'),
      );
      expect(detail, findsNothing);
    },
  );

  testWidgets('an App built here opens its editor from its installed detail', (
    tester,
  ) async {
    await _mount(tester);
    await tester.tap(
      find.byKey(const ValueKey('connected-app-item-own')),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('app-remove-section')), findsNothing);
    await tester.tap(
      find.byKey(const ValueKey('connected-app-installed-edit')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('connected-app-installed-detail')),
      findsNothing,
    );
    expect(find.byType(ConnectedAppEditor), findsOneWidget);
  });

  test(
    "a Server switch drops the old Server's Add, even one still running",
    () async {
      final adds = DiscoverServiceAdds();
      addTearDown(adds.dispose);
      var notified = 0;
      adds.addListener(() => notified++);
      final oldServer = Completer<String?>();
      final added = adds.run(
        'notion',
        fromCard: true,
        add: () => oldServer.future,
      );
      adds.clear();
      expect(notified, 2, reason: 'the cards stop showing it as running');
      expect(adds.addingId, isNull);
      final newServer = Completer<String?>();
      unawaited(
        adds.run('linear', fromCard: true, add: () => newServer.future),
      );
      expect(adds.addingId, 'linear');
      oldServer.complete('Server A failed');
      await added;
      expect(adds.addingId, 'linear');
      expect(adds.cardError('notion'), isNull);
      newServer.complete(null);
    },
  );
}
