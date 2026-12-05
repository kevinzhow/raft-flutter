// W45-10-04: an admin lets members connect their own account for an OAuth
// MCP App (Web 1.45 McpMembersCanConnectRow), applied at once with
// `PUT /mcp/apps/:id/members-can-connect`.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/managed_mcp_apps.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/mcp_app_connections.dart';
import 'package:raft_ui/raft_ui.dart';

import 'parity/cases/screens/screen_fixture.dart';

Map<String, Object?> appView({
  String authKind = 'oauth',
  bool personalAccounts = true,
  bool membersCanConnect = false,
}) => {
  'id': 'app-notion',
  'profile': {'name': 'Notion'},
  'source': {'kind': 'url'},
  'server': {
    'endpointUrl': 'https://mcp.example.invalid',
    'authKind': authKind,
  },
  'connections': <Object>[],
  'agentsSummary': <String, Object>{},
  'viewer': {'canManage': true},
  'personalAccounts': personalAccounts,
  'membersCanConnect': membersCanConnect,
};

class Recorder extends ScreenFixtureClient {
  Recorder(super.route) : super(user: const {'id': 'owner'}, server: 'server');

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

Future<void> mount(
  WidgetTester tester,
  Recorder client,
  Map<String, Object?> first, {
  String role = 'owner',
}) async {
  final workspace = WorkspaceController(client)
    ..server = RaftRecord({'id': 'server', 'name': 'Garden', 'role': role});
  addTearDown(workspace.dispose);
  addTearDown(client.dispose);
  var app = ManagedMcpApp(first);
  await tester.pumpWidget(
    MaterialApp(
      theme: raftTheme(),
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => McpAppConnections(
            app: app,
            workspace: workspace,
            onReload: () async {
              final next = ManagedMcpApp(
                await ManagedMcpAppsApi(client)
                    .request('GET', '/mcp/apps/app-notion'),
              );
              setState(() => app = next);
            },
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

final toggle = find.byKey(const ValueKey('mcp-members-can-connect'));

bool on(WidgetTester tester) => tester.widget<RaftSwitch>(toggle).value;

void main() {
  testWidgets('turning it on saves at once and shows the re-read App', (
    tester,
  ) async {
    var saved = false;
    final client = Recorder((method, path, _) {
      if ((method, path) ==
          ('PUT', '/mcp/apps/app-notion/members-can-connect')) {
        saved = true;
        return appView(membersCanConnect: true);
      }
      if (path == '/mcp/apps/app-notion') {
        return appView(membersCanConnect: saved);
      }
      return null;
    });
    await mount(tester, client, appView());

    expect(find.text('Members can connect their own account'), findsOneWidget);
    expect(on(tester), isFalse);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(client.writes, [
      [
        'PUT',
        '/mcp/apps/app-notion/members-can-connect',
        {'enabled': true},
      ],
    ]);
    expect(on(tester), isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a refused save goes back and says why', (tester) async {
    final client = Recorder((method, path, _) {
      if (method == 'PUT') {
        throw RaftApiException.response(
          "Members' own accounts are off on this server.",
          status: 409,
          body: {
            'error': "Members' own accounts are off on this server.",
            'code': 'managed_mcp_personal_accounts_off',
          },
        );
      }
      return appView();
    });
    await mount(tester, client, appView());

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(on(tester), isFalse);
    expect(
      find.text("Members' own accounts are off on this server."),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a saved switch stays on when the re-read fails', (tester) async {
    final client = Recorder((method, path, _) {
      if (method == 'PUT') return appView(membersCanConnect: true);
      if (path == '/mcp/apps/app-notion') {
        throw const RaftApiException('down', status: 500);
      }
      return null;
    });
    await mount(tester, client, appView());

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(on(tester), isTrue, reason: 'the server saved it');
    expect(find.textContaining('Something went wrong'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('only an OAuth App on a server with accounts has it', (
    tester,
  ) async {
    final client = Recorder((method, path, _) => null);
    await mount(tester, client, appView(authKind: 'headers'));
    expect(toggle, findsNothing);
    await mount(
      tester,
      Recorder((method, path, _) => null),
      appView(personalAccounts: false),
    );
    expect(toggle, findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a member who cannot manage sign-ins sees it, unchangeable', (
    tester,
  ) async {
    final client = Recorder((method, path, _) => null);
    await mount(tester, client, appView(), role: 'member');
    expect(toggle, findsOneWidget);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(client.writes, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
