import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/agent_apps_view.dart';
import 'package:raft_flutter/features/integrations_views.dart';
import 'package:raft_ui/raft_ui.dart';

import 'parity/cases/screens/screen_fixture.dart';

const endpoint = 'https://mcp.example.invalid/mcp';
const appId = 'mcp-wiki';

Map<String, Object?> appView({
  String name = 'Team Wiki',
  int tools = 1,
  List<Map<String, Object?>> connections = const [],
  String source = 'url',
}) => {
  'id': appId,
  'kind': 'mcp',
  'profile': {'name': name},
  'source': {'kind': source, 'maintainedByRaft': false},
  'server': {
    'endpointUrl': endpoint,
    'authKind': 'headers',
    'requiredHeaderNames': ['Authorization'],
    'health': {'status': 'reachable'},
    'toolCount': tools,
    'tools': [
      for (var index = 0; index < tools; index++) {'name': 'search$index'},
    ],
  },
  'connections': connections,
  'viewer': {'canManage': true},
};

class _RecordingClient extends ScreenFixtureClient {
  _RecordingClient(super.route)
    : super(user: const {'id': 'owner'}, server: 'server');

  final writes = <(String, String, Object?)>[];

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
    if (method != 'GET') writes.add((method, path, data));
    return super.request(method, path, data: data, query: query);
  }
}

Future<void> mount(
  WidgetTester tester,
  ScreenFixtureClient client, {
  String? agentId,
  Size size = const Size(1280, 900),
  TargetPlatform platform = TargetPlatform.linux,
}) async {
  final workspace = WorkspaceController(client)
    ..server = RaftRecord({'id': 'server', 'name': 'Garden', 'role': 'owner'});
  addTearDown(workspace.dispose);
  addTearDown(client.dispose);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: raftTheme().copyWith(platform: platform),
      home: Scaffold(
        body: agentId == null
            ? IntegrationsView(controller: workspace)
            : AgentAppAccessView(controller: workspace, agentId: agentId),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder key(String key) => find.byKey(ValueKey(key));

Future<void> enter(WidgetTester tester, String field, String value) async {
  await tester.ensureVisible(key(field));
  await tester.enterText(key(field), value);
  await tester.pumpAndSettle();
}

/// One account of the App, the team's or a member's own.
Map<String, Object?> _account(String id, {bool personal = false}) => {
  'id': id,
  'name': personal ? 'My account' : 'Team account',
  'authKind': 'headers',
  'status': 'ready',
  'ownerKind': personal ? 'personal' : 'shared',
};

/// An App added from Raft's list, with [accounts] (shared, personal).
ScreenFixtureClient _templateClient(
  (int, int) accounts, {
  List<(String, String)>? deletes,
  Object? Function()? delete,
}) => ScreenFixtureClient(
  (method, path, _) {
    switch ((method, path)) {
      case ('GET', '/mcp/apps'):
        return {
          'apps': [
            {'id': appId, 'name': 'Team Wiki'},
          ],
        };
      case ('GET', '/mcp/apps/$appId'):
        return appView(
          source: 'template',
          connections: [
            for (var index = 0; index < accounts.$1; index++)
              _account('team$index'),
            for (var index = 0; index < accounts.$2; index++)
              _account('mine$index', personal: true),
          ],
        );
      case ('DELETE', '/mcp/apps/$appId'):
        deletes?.add((method, path));
        return delete == null ? const <String, Object?>{} : delete();
      default:
        return const <Object>[];
    }
  },
  user: const {'id': 'owner'},
  server: 'server',
);

const _mcpAgents = 'Every agent loses it at once.';
const _mcpAccounts =
    "All its accounts are disconnected: the team's, and the ones members "
    'connected.';
const _mcpShared = 'Its team accounts are disconnected.';
const _mcpPersonal = 'The accounts members connected are disconnected.';
const _mcpContentKept = 'Nothing in Team Wiki is deleted.';
const _addAgain =
    'You can add it again later. Members will see it disappear from Apps.';

final _removeDialog = find.byKey(
  const ValueKey('connected-app-uninstall-dialog'),
);
final _removeConfirm = find.byKey(
  const ValueKey('connected-app-uninstall-confirm-button'),
);

/// Opens the App's editor, where its danger zone is.
Future<void> _openEditor(WidgetTester tester) =>
    tap(tester, find.text('Team Wiki'));

/// Opens the App's editor and presses the danger zone's button.
Future<void> _openRemove(WidgetTester tester) async {
  await _openEditor(tester);
  await tap(tester, key('mcp-app-delete'));
}

void main() {
  testWidgets('installed MCP apps open their editor and refresh tools', (
    tester,
  ) async {
    var refreshes = 0;
    final client = ScreenFixtureClient(
      (method, path, _) {
        switch ((method, path)) {
          case ('GET', '/mcp/apps'):
            return {
              'apps': [
                {'id': appId, 'name': 'Team Wiki'},
              ],
            };
          case ('GET', '/mcp/apps/$appId'):
            return appView();
          case ('POST', '/mcp/apps/$appId/refresh'):
            refreshes++;
            return appView(tools: 2);
          default:
            return const <Object>[];
        }
      },
      user: const {'id': 'owner'},
      server: 'server',
    );

    await mount(tester, client);
    await tap(tester, find.text('Team Wiki'));
    expect(key('connected-app-editor'), findsOneWidget);
    await tap(tester, find.text('Refresh tools'));
    expect(refreshes, 1);
    expect(find.text('search1'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Add app offers custom MCP registration', (tester) async {
    final client = ScreenFixtureClient(
      (_, _, _) => const <Object>[],
      user: const {'id': 'owner'},
      server: 'server',
    );

    await mount(tester, client);
    await tap(tester, find.text('Add app').first);
    await tap(tester, find.text('Add a custom MCP app'));
    expect(find.text('New custom MCP app'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a failed MCP app read can be retried and reopened', (
    tester,
  ) async {
    var reads = 0;
    final client = ScreenFixtureClient(
      (_, path, _) => switch (path) {
        '/mcp/apps' => {
          'apps': [
            {'id': appId, 'name': 'Team Wiki'},
          ],
        },
        '/mcp/apps/$appId' when reads++ == 0 => throw RaftApiException(
          'Unavailable',
          status: 503,
        ),
        '/mcp/apps/$appId' => appView(),
        _ => const <Object>[],
      },
      user: const {'id': 'owner'},
      server: 'server',
    );

    await mount(tester, client);
    final edit = key('connected-app-item-$appId');
    await tap(tester, edit);
    expect(find.text('Something went wrong. Try again.'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap(tester, edit);
    expect(find.text('Refresh tools'), findsOneWidget);
    expect(
      find.descendant(
        of: key('connected-app-editor'),
        matching: find.text('Retry'),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: key('connected-app-editor'),
        matching: find.text('Something went wrong. Try again.'),
      ),
      findsNothing,
    );

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap(tester, edit);
    expect(find.text('Refresh tools'), findsOneWidget);
    expect(
      find.descendant(
        of: key('connected-app-editor'),
        matching: find.text('Retry'),
      ),
      findsNothing,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('probe, create, add a connection and edit an MCP app', (
    tester,
  ) async {
    var created = false;
    var connected = false;
    var name = 'Team Wiki';
    final client = _RecordingClient((method, path, _) {
      switch ((method, path)) {
        case ('GET', '/mcp/apps'):
          return {
            'apps': [
              if (created) {'id': appId, 'name': name},
            ],
          };
        case ('POST', '/mcp/probe'):
          return {
            'endpointUrl': endpoint,
            'outcome': 'headers',
            'suggestedHeaderNames': ['Authorization'],
          };
        case ('POST', '/mcp/apps'):
          created = true;
          return appView();
        case ('GET', '/mcp/apps/$appId'):
          return appView(
            name: name,
            connections: [
              if (connected)
                {
                  'id': 'team',
                  'name': 'Team account',
                  'authKind': 'headers',
                  'status': 'ready',
                },
            ],
          );
        case ('POST', '/mcp/apps/$appId/connections'):
          connected = true;
          return {'id': 'team'};
        case ('PATCH', '/mcp/apps/$appId'):
          name = 'Company Wiki';
          return appView(name: name);
        default:
          return const <Object>[];
      }
    });

    await mount(
      tester,
      client,
      size: const Size(856, 944),
      platform: TargetPlatform.android,
    );
    try {
      await tap(tester, find.text('Add app').first);
      await tap(tester, find.text('Add a custom MCP app'));
      await enter(tester, 'mcp-profile-name', 'Team Wiki');
      await enter(tester, 'mcp-app-endpoint', endpoint);
      await tap(tester, find.text('Validate'));
      expect(find.text('Requires an API key'), findsOneWidget);
      await tap(tester, key('connected-app-editor-submit'));
      expect(
        find.descendant(
          of: key('connected-app-editor'),
          matching: find.text('Team Wiki'),
        ),
        findsWidgets,
      );
      await tap(tester, find.text('Add connection'));
      await enter(tester, 'mcp-connection-name', 'Team account');
      await enter(
        tester,
        'mcp-connection-header-Authorization',
        'fixture-value',
      );
      await tap(tester, key('mcp-connection-submit'));
      expect(find.text('Team account'), findsOneWidget);
      await enter(tester, 'mcp-profile-name', 'Company Wiki');
      await tap(tester, key('connected-app-editor-submit'));
      expect(
        find.descendant(
          of: key('connected-app-editor'),
          matching: find.text('Company Wiki'),
        ),
        findsWidgets,
      );

      expect(
        client.writes
            .where((write) => write.$2.startsWith('/mcp/'))
            .map((write) => [write.$1, write.$2, write.$3]),
        [
          [
            'POST',
            '/mcp/probe',
            {'endpointUrl': endpoint},
          ],
          [
            'POST',
            '/mcp/apps',
            {
              'source': {'kind': 'url', 'endpointUrl': endpoint},
              'authKind': 'headers',
              'requiredHeaderNames': ['Authorization'],
              'profile': {
                'name': 'Team Wiki',
                'description': null,
                'homepageUrl': null,
                'category': null,
                'whenToUse': null,
              },
            },
          ],
          [
            'POST',
            '/mcp/apps/$appId/connections',
            {
              'name': 'Team account',
              'headers': {'Authorization': 'fixture-value'},
              'makeDefault': true,
            },
          ],
          [
            'PATCH',
            '/mcp/apps/$appId',
            {
              'profile': {
                'name': 'Company Wiki',
                'description': null,
                'homepageUrl': null,
                'category': null,
                'whenToUse': null,
              },
            },
          ],
        ],
      );
      expect(
        client.requests.where((request) => request.contains('/mcp/servers')),
        isEmpty,
      );
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    }
  });

  testWidgets('revoke removes the row and a fresh grant follows the default', (
    tester,
  ) async {
    const agent = 'agent-helper';
    const catalog = '/mcp/agents/$agent';
    const assignment = '$catalog/assignments/$appId';
    var granted = true;
    final client = _RecordingClient((method, path, _) {
      switch ((method, path)) {
        case ('GET', '/agents/$agent'):
          return {'id': agent, 'creatorType': 'user', 'creatorId': 'owner'};
        case ('GET', catalog):
          return {
            'servers': [
              {
                'id': appId,
                'name': 'Team Wiki',
                'authMode': 'headers',
                'agentConnection': {
                  'mode': granted ? 'default' : 'off',
                  'grant': granted ? 'person' : 'revoked',
                  'status': 'ready',
                  'connectionName': 'Team account',
                },
              },
            ],
          };
        case ('GET', '/mcp/servers/$appId/connection-authorization'):
          return {
            'viewerRole': 'server_manager',
            'app': {'name': 'Team Wiki', 'authKind': 'headers'},
            'candidates': [
              {
                'connectionId': 'team',
                'name': 'Team account',
                'status': 'ready',
                'isServerDefault': true,
              },
            ],
          };
        case ('PUT', assignment):
          granted = !granted;
          return {};
        default:
          return const <Object>[];
      }
    });

    await mount(tester, client, agentId: agent, size: const Size(390, 844));
    try {
      final row = key('agent-mcp-app-row-$appId');
      expect(row, findsOneWidget);
      await tap(tester, find.text('Revoke'));
      expect(row, findsNothing);
      await tap(tester, find.text('Grant access'));
      await tap(tester, find.text('Review Permissions'));
      await tap(tester, key('mcp-agent-commit'));
      expect(row, findsOneWidget);
      expect(
        client.writes
            .where((write) => write.$2 != '/feature-flags/evaluate')
            .map((write) => [write.$1, write.$2, write.$3]),
        [
          [
            'PUT',
            assignment,
            {'enabled': false},
          ],
          [
            'PUT',
            assignment,
            {'enabled': true, 'connectionId': null},
          ],
        ],
      );
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    }
  });

  testWidgets('removing an App added from Raft\'s list says what goes with '
      'it, line by line', (tester) async {
    final deletes = <(String, String)>[];
    final client = _templateClient((1, 2), deletes: deletes);
    await mount(tester, client);
    await _openEditor(tester);
    expect(find.text('Remove from Garden'), findsOneWidget);
    expect(find.text('Delete app'), findsNothing);
    expect(
      find.text(
        'Agents can’t use it anymore, and its accounts are disconnected. You '
        'can add it again later.',
      ),
      findsOneWidget,
      reason: 'the danger zone says its accounts go too',
    );
    await tap(tester, key('mcp-app-delete'));
    expect(_removeDialog, findsOneWidget);
    expect(find.text('Remove Team Wiki from Garden?'), findsOneWidget);
    for (final line in [_mcpAgents, _mcpAccounts, _mcpContentKept]) {
      expect(find.text(line), findsOneWidget, reason: line);
    }
    expect(find.text(_mcpShared), findsNothing);
    expect(find.text(_mcpPersonal), findsNothing);
    expect(find.text(_addAgain), findsOneWidget);
    expect(find.textContaining('Delete Team Wiki?'), findsNothing);
    await tap(tester, _removeConfirm);
    expect(deletes, [('DELETE', '/mcp/apps/$appId')]);
    expect(_removeDialog, findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final (accounts, line) in [
    ((1, 0), _mcpShared),
    ((0, 1), _mcpPersonal),
    ((0, 0), null),
  ]) {
    testWidgets('its accounts line reads ${line ?? 'nothing'} for '
        '${accounts.$1} team and ${accounts.$2} members\' own', (tester) async {
      await mount(tester, _templateClient(accounts));
      await _openRemove(tester);
      for (final other in [_mcpAccounts, _mcpShared, _mcpPersonal]) {
        expect(
          find.text(other),
          other == line ? findsOneWidget : findsNothing,
          reason: other,
        );
      }
      expect(find.text(_mcpContentKept), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('an App connected by its URL keeps Delete', (tester) async {
    final client = ScreenFixtureClient(
      (method, path, _) => switch ((method, path)) {
        ('GET', '/mcp/apps') => {
          'apps': [
            {'id': appId, 'name': 'Team Wiki'},
          ],
        },
        ('GET', '/mcp/apps/$appId') => appView(),
        _ => const <Object>[],
      },
      user: const {'id': 'owner'},
      server: 'server',
    );
    await mount(tester, client);
    await _openEditor(tester);
    expect(find.text('Delete app'), findsOneWidget);
    expect(find.text('Remove from Garden'), findsNothing);
    await tap(tester, key('mcp-app-delete'));
    expect(_removeDialog, findsNothing);
    expect(find.text('Delete Team Wiki?'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a removal the server refuses stays in the confirmation with '
      'its words', (tester) async {
    final client = _templateClient(
      (1, 1),
      delete: () => throw RaftApiException.response(
        'Someone else has it',
        status: 409,
        body: {'error': 'Someone else has it'},
      ),
    );
    await mount(tester, client);
    await _openRemove(tester);
    await tap(tester, _removeConfirm);
    expect(_removeDialog, findsOneWidget);
    expect(find.text('Someone else has it'), findsOneWidget);
    expect(find.text(_mcpAccounts), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final size in const [Size(360, 800), Size(280, 653)]) {
    for (final scale in [1.0, 3.1]) {
      testWidgets('every line fits ${size.width.round()} wide at text scale '
          '$scale', (tester) async {
        await mount(tester, _templateClient((1, 1)), size: size);
        await _openRemove(tester);
        expect(_removeDialog, findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'nothing overflows');
        final last = find.text(_mcpContentKept);
        await tester.scrollUntilVisible(
          last,
          100,
          scrollable: find
              .descendant(of: _removeDialog, matching: find.byType(Scrollable))
              .first,
        );
        expect(last, findsOneWidget);
        expect(_removeConfirm.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'nothing overflows');
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
}
