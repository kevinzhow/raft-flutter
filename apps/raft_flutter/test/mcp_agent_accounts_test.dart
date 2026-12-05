// W45-10-05: which account one Agent uses for an MCP App, from its Apps
// drawer while the Server's accounts are on (Web 1.45 McpAgentAccountPanel):
// giving it the viewer's own account adds just this Agent
// (`PUT /mcp/connections/:id/agents/:agentId`), and moving it back to the
// team account takes just this Agent off (`DELETE …/agents/:agentId`).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/managed_mcp_apps.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/data/workspace_entity_directory.dart';
import 'package:raft_flutter/features/agent_mcp_access.dart';
import 'package:raft_ui/raft_ui.dart';

import 'parity/cases/screens/screen_fixture.dart';

const authorization = '/mcp/servers/app-notion/connection-authorization';

Map<String, Object?> view({
  String role = 'agent_manager',
  String authKind = 'oauth',
  String defaultName = 'Team Notion',
  List<String> mineAgents = const [],
  Map<String, Object?>? account,
  Map<String, Object?>? shared,
}) => {
  'viewerRole': role,
  'app': {'name': 'Notion', 'authKind': authKind},
  'candidates': [
    {
      'connectionId': 'c-team',
      'name': defaultName,
      'isServerDefault': true,
      'status': 'ready',
    },
  ],
  'binding': {'present': false, 'visibleToViewer': true, 'connectionId': null},
  'canAuthorizeNew': true,
  'canSetServerDefault': false,
  'options': {
    'personal': {
      'connections': [
        {
          'connectionId': 'c-mine',
          'name': null,
          'label': 'me@acme.com',
          'status': 'ready',
          'agentIds': mineAgents,
        },
      ],
      'canConnectPersonal': true,
    },
    'shared': ?shared,
  },
  'account':
      account ??
      {
        'kind': 'shared',
        'connectionId': 'c-team',
        'name': 'Team Notion',
        'label': 'ops@acme.com',
      },
};

class Recorder extends ScreenFixtureClient {
  Recorder(ScreenRoute route)
    : super(
        (method, path, query) => path == '/agents'
            ? [
                {'id': 'agent-ada', 'name': 'ada', 'displayName': 'Ada'},
              ]
            : route(method, path, query),
        user: const {'id': 'owner'},
        server: 'server',
      );

  final writes = <List<Object?>>[];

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
    if (method != 'GET') writes.add([method, path, data]);
    return super.request(method, path, data: data, query: query);
  }
}

Future<List<String>> mount(WidgetTester tester, Recorder client) async {
  final workspace = WorkspaceController(client)
    ..server = RaftRecord({'id': 'server', 'name': 'Garden', 'role': 'member'});
  addTearDown(workspace.dispose);
  addTearDown(client.dispose);
  await tester.runAsync(
    () => workspace.entityDirectory.refresh(WorkspaceEntityKind.agents),
  );
  final events = <String>[];
  tester.view.physicalSize = const Size(1280, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: raftTheme(),
      home: Scaffold(
        body: AgentMcpAccess(
          workspace: workspace,
          agentId: 'agent-ada',
          app: ManagedMcpAgentApp({
            'id': 'app-notion',
            'name': 'Notion',
            'authMode': 'oauth',
            'assignment': {'enabled': true},
            'agentConnection': {'grant': 'automatic'},
          }),
          granting: false,
          onSaved: () => events.add('saved'),
          onClose: () => events.add('closed'),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return events;
}

Finder key(String value) => find.byKey(ValueKey(value));

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('giving an agent your own account adds only that agent', (
    tester,
  ) async {
    final client = Recorder(
      (method, path, _) => path == authorization ? view() : <String, Object?>{},
    );
    final events = await mount(tester, client);

    expect(find.text('Uses now: Team account · ops@acme.com'), findsOneWidget);
    expect(find.text('Your account'), findsOneWidget);
    expect(
      find.text('Only an admin can choose which team account Ada uses.'),
      findsWidgets,
    );
    await tap(tester, key('mcp-agent-account-personal:c-mine'));
    expect(client.writes, isEmpty);
    await tap(tester, key('mcp-agent-commit'));
    expect(client.writes, [
      ['PUT', '/mcp/connections/c-mine/agents/agent-ada', null],
    ]);
    expect(events, ['saved']);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('back to the team account takes only that agent off yours', (
    tester,
  ) async {
    final client = Recorder((method, path, _) {
      if (path == authorization) {
        return view(
          mineAgents: ['agent-ada', 'agent-bea'],
          account: {
            'kind': 'personal',
            'connectionId': 'c-mine',
            'label': 'me@acme.com',
            'ownerUserId': 'owner',
            'ownerDisplayName': 'Owner',
          },
        );
      }
      // The account went away meanwhile: nothing left to take back.
      if (method == 'DELETE') throw const RaftApiException('gone', status: 404);
      return <String, Object?>{};
    });
    final events = await mount(tester, client);

    expect(find.text('Uses now: Your account · me@acme.com'), findsOneWidget);
    await tap(tester, key('mcp-agent-account-shared'));
    await tap(tester, key('mcp-agent-commit'));
    expect(client.writes, [
      [
        'PUT',
        '/mcp/agents/agent-ada/assignments/app-notion',
        {'enabled': true},
      ],
      ['DELETE', '/mcp/connections/c-mine/agents/agent-ada', null],
    ]);
    expect(events, ['saved']);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('an admin pins one team account, then takes back their own', (
    tester,
  ) async {
    final client = Recorder(
      (method, path, _) => path == authorization
          ? view(
              role: 'server_manager',
              mineAgents: ['agent-ada'],
              account: {
                'kind': 'personal',
                'connectionId': 'c-mine',
                'label': 'me@acme.com',
                'ownerUserId': 'owner',
              },
              shared: {
                'connections': [
                  {
                    'connectionId': 'c-team',
                    'label': 'ops@acme.com',
                    'status': 'ready',
                    'agentIds': <String>[],
                    'allAgents': true,
                  },
                  {
                    'connectionId': 'c-sales',
                    'label': 'sales@acme.com',
                    'status': 'ready',
                    'agentIds': <String>[],
                    'allAgents': false,
                  },
                ],
                'canConnectShared': true,
              },
            )
          : <String, Object?>{},
    );
    final events = await mount(tester, client);

    await tap(tester, key('mcp-agent-account-pin:c-sales'));
    await tap(tester, key('mcp-agent-commit'));
    expect(client.writes, [
      [
        'PUT',
        '/mcp/agents/agent-ada/assignments/app-notion',
        {'connectionId': 'c-sales', 'enabled': true},
      ],
      ['DELETE', '/mcp/connections/c-mine/agents/agent-ada', null],
    ]);
    expect(events, ['saved']);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('someone else’s own account comes first', (tester) async {
    final client = Recorder(
      (method, path, _) => path == authorization
          ? view(
              account: {
                'kind': 'personal',
                'connectionId': 'c-bob',
                'label': 'bob@acme.com',
                'ownerUserId': 'bob',
                'ownerDisplayName': 'Bob',
              },
            )
          : <String, Object?>{},
    );
    await mount(tester, client);

    expect(find.text("Uses now: Bob's account · bob@acme.com"), findsOneWidget);
    expect(
      find.text(
        "Bob's account comes first. Only Bob can take it back from Ada.",
      ),
      findsOneWidget,
    );
    await tap(tester, key('mcp-agent-account-shared'));
    await tap(tester, key('mcp-agent-commit'));
    expect(client.writes, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('a default team account without a name says Unnamed', (
    tester,
  ) async {
    final client = Recorder(
      (method, path, _) =>
          path == authorization ? view(defaultName: '  ') : <String, Object?>{},
    );
    await mount(tester, client);
    expect(
      find.text(
        'Unnamed connection · Default for all agents · Ada already uses it',
      ),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('an owner with an empty name is a member, not a former one', (
    tester,
  ) async {
    final client = Recorder(
      (method, path, _) => path == authorization
          ? view(
              account: {
                'kind': 'personal',
                'connectionId': 'c-bob',
                'label': 'bob@acme.com',
                'ownerUserId': 'bob',
                'ownerDisplayName': '',
              },
            )
          : <String, Object?>{},
    );
    await mount(tester, client);
    expect(
      find.text("Uses now: A member's account · bob@acme.com"),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('only an API-key App points admins to its settings', (
    tester,
  ) async {
    const note = "API-key connections are added in the App's settings.";
    Map<String, Object?> admin(String authKind) => view(
      role: 'server_manager',
      authKind: authKind,
      shared: {
        'connections': [
          {
            'connectionId': 'c-team',
            'label': 'ops@acme.com',
            'status': 'ready',
            'agentIds': <String>[],
            'allAgents': true,
          },
        ],
        'canConnectShared': false,
      },
    );
    await mount(
      tester,
      Recorder(
        (method, path, _) =>
            path == authorization ? admin('headers') : <String, Object?>{},
      ),
    );
    expect(find.text(note), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await mount(
      tester,
      Recorder(
        (method, path, _) =>
            path == authorization ? admin('none') : <String, Object?>{},
      ),
    );
    expect(find.text(note), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the drawer stays open while a choice is saving', (tester) async {
    final pending = Completer<Object?>();
    final client = Recorder((method, path, _) {
      if (path == authorization) return view();
      if (method == 'PUT') return pending.future;
      return <String, Object?>{};
    });
    final events = await mount(tester, client);

    await tap(tester, key('mcp-agent-account-personal:c-mine'));
    await tester.tap(key('mcp-agent-commit'));
    await tester.pump();
    await tester.tap(find.widgetWithText(RaftButton, 'Cancel'));
    await tester.pump();
    expect(events, isEmpty, reason: 'Cancel waits for the save');
    pending.complete(<String, Object?>{});
    await tester.pumpAndSettle();
    expect(events, ['saved']);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
