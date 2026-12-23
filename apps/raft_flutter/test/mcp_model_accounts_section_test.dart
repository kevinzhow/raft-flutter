import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/managed_mcp_apps.dart' show McpAuthKind;
import 'package:raft_flutter/data/mcp_account_model.dart';
import 'package:raft_flutter/data/mcp_account_model_view.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/mcp_model_accounts_section.dart';
import 'package:raft_flutter/features/mcp_model_agent_choice_dialog.dart';
import 'package:raft_flutter/features/mcp_model_agent_items.dart';
import 'package:raft_flutter/features/mcp_model_shared_change_dialog.dart';
import 'package:raft_ui/raft_ui.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.handler);

  final (int, Object?) Function(RequestOptions options) handler;
  final requests =
      <
        (String method, String path, Map<String, dynamic> query, Object? data)
      >[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    requests.add((
      options.method,
      options.path,
      Map<String, dynamic>.from(options.queryParameters),
      options.data,
    ));
    final (status, body) = handler(options);
    if (body == null || body == '') {
      return ResponseBody.fromString('', status);
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Future<RaftClient> _client(_Adapter adapter) async => RaftClient(
  origin: 'https://raft.example.invalid',
  transport: Dio()..httpClientAdapter = adapter,
  sessionStore: MemorySessionStore(),
);

McpModelSharedAccount _shared({
  required String accountId,
  bool isDefault = false,
  String? label,
  List<McpModelSharedAgent> agents = const [],
  int hiddenAgentCount = 0,
}) => McpModelSharedAccount(
  accountId: accountId,
  isDefault: isDefault,
  status: McpModelAccountStatus.ready,
  label: label,
  signedInBy: null,
  createdAt: '2026-12-01T00:00:00.000Z',
  canSignIn: false,
  canRemove: true,
  agents: agents,
  hiddenAgentCount: hiddenAgentCount,
  canEditAgents: true,
  canMakeDefault: !isDefault,
  removalLeavesWithoutAccount: const [],
);

McpModelAccountsView _view({
  McpAuthKind authMode = McpAuthKind.oauth,
  McpModelCan can = (
    connectShared: true,
    connectPersonal: false,
    manageExclusions: true,
    addShared: false,
  ),
  McpModelSharedAccount? shared,
  List<McpModelSharedAccount>? sharedAccounts,
  List<McpModelPersonalAccount> personal = const [],
  List<String> excludedAgentIds = const [],
}) => McpModelAccountsView(
  appId: 'app-1',
  authMode: authMode,
  membersCanConnect: true,
  can: can,
  tools: const McpModelToolsUnknown(),
  excludedAgentIds: excludedAgentIds,
  exclusions: const [],
  shared: shared,
  sharedAccounts: sharedAccounts,
  personal: personal,
  agents: const [],
);

Widget _host(Widget child) => MaterialApp(
  theme: raftTheme(),
  home: Scaffold(body: child),
);

void main() {
  testWidgets('rows: shared default, a personal account, descriptions', (
    tester,
  ) async {
    final adapter = _Adapter((_) => (200, <String, Object>{}));
    final client = await _client(adapter);
    final workspace = WorkspaceController(client);
    addTearDown(workspace.dispose);
    final api = McpAccountModelApi(client);
    final def = _shared(
      accountId: 'team',
      isDefault: true,
      label: 'team@acme.com',
    );
    final mine = McpModelPersonalAccount(
      accountId: 'p-mine',
      isMine: true,
      owner: const McpModelUserRef(userId: 'u1', displayName: 'Ada'),
      label: 'ada@acme.com',
      status: McpModelAccountStatus.ready,
      agents: const [
        McpModelPersonalAgent(
          agentId: 'a1',
          canTakeBack: false,
          status: 'active',
        ),
      ],
      canEdit: true,
      canSignIn: true,
      canRemove: true,
    );
    await tester.pumpWidget(
      _host(
        McpModelAccountsSection(
          workspace: workspace,
          api: api,
          appId: 'app-1',
          appName: 'Notion',
          view: _view(
            shared: def,
            sharedAccounts: [def],
            personal: [mine],
            excludedAgentIds: const ['scout'],
          ),
          headerNames: const [],
          onReload: () async {},
        ),
      ),
    );
    expect(find.text('Accounts'), findsOneWidget);
    expect(find.text('Shared account'), findsOneWidget);
    expect(find.text('Default'), findsOneWidget);
    expect(find.text('team@acme.com'), findsOneWidget);
    expect(find.text('All agents except scout'), findsOneWidget);
    expect(find.text('My account'), findsOneWidget);
    expect(find.text('ada@acme.com'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    client.dispose();
  });

  testWidgets('agent choice dialog toggles rows and saves the ticked ids', (
    tester,
  ) async {
    final saved = <String>[];
    await tester.pumpWidget(
      _host(
        McpModelAgentChoiceDialog(
          title: 'Agents that use the shared account',
          items: const [
            McpModelAgentItem(agentId: 'a1', name: 'Rex'),
            McpModelAgentItem(agentId: 'a2', name: 'Iris'),
            McpModelAgentItem(agentId: 'a3', name: 'Scout'),
          ],
          initial: const ['a1'],
          onSave: (ids) async => saved.addAll(ids),
          onClose: () {},
          testId: 'test-choice',
        ),
      ),
    );
    await tester.tap(find.text('Scout'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(saved, ['a1', 'a3']);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('shared change dialog: dry run impact, then confirm writes', (
    tester,
  ) async {
    final adapter = _Adapter((options) {
      if (options.path == '/mcp/accounts/ops/default') {
        final dry = options.queryParameters['dryRun'] == '1';
        return (
          200,
          {
            'accountId': 'ops',
            'dryRun': dry,
            'previousDefaultAccountId': 'team',
            'impact': {
              'changedAccount': 2,
              'changedAccountAgentIds': ['a1', 'a2'],
              'lostAccess': 1,
              'lostAccessAgentIds': ['a3'],
            },
          },
        );
      }
      return (404, {'error': 'not found'});
    });
    final client = await _client(adapter);
    final api = McpAccountModelApi(client);
    final team = _shared(accountId: 'team', isDefault: true);
    final ops = _shared(accountId: 'ops', label: 'ops@acme.com');
    final view = _view(shared: team, sharedAccounts: [team, ops]);
    var done = false;
    await tester.pumpWidget(
      _host(
        McpModelSharedChangeDialog(
          api: api,
          kind: McpModelSharedChangeKind.makeDefault,
          account: ops,
          view: view,
          appName: 'Notion',
          nameOf: (id) => {'a1': 'Rex', 'a2': 'Iris', 'a3': 'Scout'}[id] ?? id,
          onDone: (_, _) => done = true,
          onStale: () async {},
          onClose: () {},
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(adapter.requests.any((r) => r.$3['dryRun'] == '1'), isTrue);
    expect(find.textContaining('will switch to this account'), findsOneWidget);
    expect(find.textContaining("won't be able to use Notion"), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('mcp-model-make-default-confirm')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(done, isTrue);
    expect(
      adapter.requests.any((r) => r.$1 == 'PUT' && r.$3['dryRun'] == null),
      isTrue,
    );
    await tester.pumpWidget(const SizedBox());
    client.dispose();
  });
}
