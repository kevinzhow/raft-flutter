// Web 1.45 McpAppDetail, McpAppServerInformation and mcpAppTabs.ts: while
// the Server's MCP App accounts are on (`mcp_personal_accounts`), a member's
// connected-service card opens the App's details read-only: Overview alone
// (no tab row), its tools and its basic information, nothing to edit. An App
// manager still gets the editor.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/apps_route.dart';
import 'package:raft_flutter/features/mcp_app_editor.dart';
import 'package:raft_ui/raft_ui.dart';

import 'parity/cases/screens/screen_fixture.dart';

final _listItem = {
  'id': 'notion-app',
  'name': 'Notion',
  'description': 'Docs and wikis',
  'source': {'kind': 'template', 'templateKey': 'notion'},
  'status': {'defaultConnectionStatus': 'connected'},
};

final _view = {
  'id': 'notion-app',
  'kind': 'mcp',
  'profile': {
    'name': 'Notion',
    'description': 'Docs and wikis',
    'homepageUrl': 'https://notion.so',
    'logoUrl': null,
    'category': 'Productivity & Collaboration',
    'whenToUse': 'Find and update team docs.',
  },
  'source': {
    'kind': 'template',
    'templateKey': 'notion',
    'maintainedByRaft': true,
    'publisherName': 'Notion Labs',
  },
  'server': {
    'endpointUrl': 'https://mcp.notion.com/mcp',
    'authKind': 'oauth',
    'requiredHeaderNames': <String>[],
    'health': {'status': 'reachable', 'latencyMs': 80, 'checkedAt': null},
    'toolCount': 3,
    'tools': [
      {
        'name': 'search',
        'description': 'Search pages\nLong text for the model.',
        'annotations': {'readOnlyHint': true},
      },
      {
        'name': 'update_page',
        'description': 'Update a page',
        'annotations': {'readOnlyHint': false},
      },
      {'name': 'misc'},
    ],
  },
  'connections': <Object>[],
  'myAgents': <Object>[],
  'membersCanConnect': true,
  'personalAccounts': true,
  'viewer': {'canManage': false},
};

Map<String, Object?> _accounts(bool on) => {
  'evaluations': [
    {'key': 'mcp_personal_accounts', 'enabled': on},
  ],
};

/// [flags] answers the feature flag reads (else MCP App accounts are
/// [accounts]).
Future<(ScreenFixtureClient, WorkspaceController)> _mount(
  WidgetTester tester, {
  String role = 'member',
  bool accounts = true,
  Object? Function()? flags,
}) async {
  final client = ScreenFixtureClient(
    (method, route, query) => switch ((method, route)) {
      ('POST', '/feature-flags/evaluate') =>
        flags?.call() ?? _accounts(accounts),
      (_, '/mcp/apps') => {
        'apps': [_listItem],
      },
      (_, '/mcp/apps/notion-app') => _view,
      (_, '/integrations/marketplace/listings') => {'items': [], 'total': 0},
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
      'role': role,
    });
  addTearDown(workspace.dispose);
  addTearDown(client.dispose);
  tester.view.physicalSize = const Size(1280, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: raftTheme().copyWith(platform: TargetPlatform.linux),
      home: Scaffold(body: AppsRoute(workspace: workspace)),
    ),
  );
  await tester.pumpAndSettle();
  return (client, workspace);
}

/// The member moves to another Server while the page stays.
void _switchServer(
  ScreenFixtureClient client,
  WorkspaceController workspace,
  String id,
) {
  client.selectServer(id);
  workspace
    ..server = RaftRecord({'id': id, 'slug': id, 'name': id, 'role': 'member'})
    ..notifyListeners();
}

final _card = find.byKey(const ValueKey('connected-app-item-notion-app'));
final _detail = find.byKey(const ValueKey('mcp-app-detail'));

Finder _inDetail(Finder matching) =>
    find.descendant(of: _detail, matching: matching);

void main() {
  testWidgets("a member reads a connected service's details", (tester) async {
    await _mount(tester);
    await tester.tap(_card, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(_detail, findsOneWidget);
    // Beside the list, as every App's details on the Apps page.
    expect(find.byKey(const ValueKey('app-detail-panel')), findsOneWidget);
    expect(tester.widget<RaftAppCard>(_card).selected, isTrue);
    // The head: when to use it and who makes it.
    expect(_inDetail(find.text('Find and update team docs.')), findsOneWidget);
    expect(_inDetail(find.text('Notion Labs')), findsOneWidget);
    expect(_inDetail(find.text('Docs and wikis')), findsOneWidget);
    // Its tools, grouped by what the server says they do.
    expect(_inDetail(find.text('Tools')), findsOneWidget);
    expect(_inDetail(find.text('Reachable')), findsOneWidget);
    expect(_inDetail(find.text('3 tools')), findsOneWidget);
    expect(_inDetail(find.text('Read-only')), findsOneWidget);
    expect(_inDetail(find.text('Makes changes')), findsOneWidget);
    expect(_inDetail(find.text('Not marked by the server')), findsOneWidget);
    expect(_inDetail(find.text('search')), findsOneWidget);
    expect(_inDetail(find.text('Search pages')), findsOneWidget);
    // Basic information: where it connects and how it signs in.
    expect(_inDetail(find.text('Basic information')), findsOneWidget);
    expect(_inDetail(find.text('https://mcp.notion.com/mcp')), findsOneWidget);
    expect(_inDetail(find.text('Maintained by Raft')), findsOneWidget);
    expect(_inDetail(find.text('OAuth sign-in')), findsOneWidget);
    // A member has Overview alone: no tab row, nothing to edit.
    expect(_inDetail(find.text('Sharing')), findsNothing);
    expect(_inDetail(find.byType(EditableText)), findsNothing);
    expect(_inDetail(find.text('Edit')), findsNothing);
    expect(_inDetail(find.text('Delete')), findsNothing);
    expect(_inDetail(find.text('Refresh tools')), findsNothing);
    expect(find.byType(McpAppEditor), findsNothing);

    await tester.tap(find.byKey(const ValueKey('app-detail-panel-close')));
    await tester.pumpAndSettle();
    expect(_detail, findsNothing);
  });

  testWidgets('with MCP App accounts off a member\'s card opens nothing', (
    tester,
  ) async {
    final (client, _) = await _mount(tester, accounts: false);
    await tester.tap(_card, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(_detail, findsNothing);
    expect(client.requests.where((r) => r.contains('/mcp/apps/')), isEmpty);
  });

  testWidgets('an App manager still opens the editor', (tester) async {
    await _mount(tester, role: 'owner');
    await tester.tap(_card, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.byType(McpAppEditor), findsOneWidget);
    expect(_detail, findsNothing);
  });

  testWidgets(
    "another Server's late MCP App accounts answer doesn't open details here",
    (tester) async {
      final slow = Completer<Object?>();
      var server = 'workspace';
      final (client, workspace) = await _mount(
        tester,
        flags: () => server == 'workspace' ? slow.future : _accounts(false),
      );
      server = 'other';
      _switchServer(client, workspace, 'other');
      await tester.pumpAndSettle();
      // The first Server's answer (accounts on there) lands only now.
      slow.complete(_accounts(true));
      await tester.pumpAndSettle();
      await tester.tap(_card, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(_detail, findsNothing);
      expect(client.requests.where((r) => r.contains('/mcp/apps/')), isEmpty);
    },
  );

  testWidgets('a Server switch closes the details it had open', (tester) async {
    final (client, workspace) = await _mount(tester);
    await tester.tap(_card, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(_detail, findsOneWidget);
    _switchServer(client, workspace, 'other');
    await tester.pumpAndSettle();
    expect(_detail, findsNothing);
    // Nor is the other Server asked for this one's App.
    expect(
      client.requests.where((r) => r == 'GET /mcp/apps/notion-app'),
      hasLength(1),
    );
  });
}
