import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/mcp_account_model.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/mcp_model_my_accounts.dart';
import 'package:raft_ui/raft_ui.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.handler);

  final (int, Object?) Function(RequestOptions options) handler;
  final requests = <(String method, String path, Object? data)>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    requests.add((options.method, options.path, options.data));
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

Map<String, Object> _myAccount([String agent = 'a1']) => {
  'app': {'id': 'notion', 'name': 'Notion', 'logoUrl': null},
  'accountId': 'p1',
  'label': 'ada@acme.com',
  'status': 'ready',
  'agentIds': [agent],
};

Map<String, Object> _accountsView() => {
  'appId': 'notion',
  'authMode': 'oauth',
  'membersCanConnect': true,
  'can': {
    'connectShared': true,
    'connectPersonal': true,
    'manageExclusions': false,
    'addShared': false,
  },
  'tools': {'known': false},
  'excludedAgentIds': <String>[],
  'shared': {
    'accountId': 'team',
    'isDefault': true,
    'status': 'ready',
    'createdAt': '2026-12-01T00:00:00Z',
    'agents': <Object>[],
    'hiddenAgentCount': 0,
    'removalLeavesWithoutAccount': <String>[],
  },
  'sharedAccounts': [
    {
      'accountId': 'team',
      'isDefault': true,
      'status': 'ready',
      'createdAt': '2026-12-01T00:00:00Z',
      'agents': <Object>[],
      'hiddenAgentCount': 0,
      'removalLeavesWithoutAccount': <String>[],
    },
  ],
  'personal': <Object>[],
  'agents': <Object>[],
};

void main() {
  testWidgets('rows: app name, label, given-to, expired; fallback when off', (
    tester,
  ) async {
    var flag = true;
    final adapter = _Adapter((options) {
      if (options.path == '/feature-flags/evaluate') {
        return (
          200,
          {
            'evaluations': [
              {'key': 'mcp_account_model', 'enabled': flag},
            ],
          },
        );
      }
      if (options.path == '/mcp/me/accounts') {
        return (
          200,
          [
            {..._myAccount(), 'status': 'needs_sign_in'},
          ],
        );
      }
      return (404, {'error': 'not found'});
    });
    final client = RaftClient(
      origin: 'https://raft.example.invalid',
      transport: Dio()..httpClientAdapter = adapter,
      sessionStore: MemorySessionStore(),
    );
    final workspace = WorkspaceController(client);
    addTearDown(workspace.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: McpModelMyAccounts(
            workspace: workspace,
            api: McpAccountModelApi(client),
            fallback: const Text('legacy accounts'),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text("Accounts I've authorized"), findsOneWidget);
    expect(find.text('Notion'), findsOneWidget);
    expect(find.text('ada@acme.com'), findsOneWidget);
    expect(find.text('Given to a1 · Sign-in expired'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());

    flag = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: McpModelMyAccounts(
            workspace: workspace,
            api: McpAccountModelApi(client),
            fallback: const Text('legacy accounts'),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('legacy accounts'), findsOneWidget);
    expect(find.text('Notion'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    client.dispose();
  });

  testWidgets('revoke: confirm shows where the agents go, then deletes', (
    tester,
  ) async {
    final adapter = _Adapter((options) {
      if (options.path == '/feature-flags/evaluate') {
        return (
          200,
          {
            'evaluations': [
              {'key': 'mcp_account_model', 'enabled': true},
            ],
          },
        );
      }
      if (options.path == '/mcp/me/accounts') {
        return (200, [_myAccount()]);
      }
      if (options.path == '/mcp/apps/notion/accounts') {
        return (200, _accountsView());
      }
      if (options.method == 'DELETE' && options.path == '/mcp/accounts/p1') {
        return (204, '');
      }
      return (404, {'error': 'not found'});
    });
    final client = RaftClient(
      origin: 'https://raft.example.invalid',
      transport: Dio()..httpClientAdapter = adapter,
      sessionStore: MemorySessionStore(),
    );
    final workspace = WorkspaceController(client);
    addTearDown(workspace.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: McpModelMyAccounts(
            workspace: workspace,
            api: McpAccountModelApi(client),
            fallback: const Text('legacy accounts'),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(
      find.byKey(const ValueKey('mcp-model-my-account-revoke-p1')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Revoke your Notion account?'), findsOneWidget);
    expect(find.textContaining('will use the shared account'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('mcp-model-my-account-revoke-confirm')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      adapter.requests.any(
        (r) => r.$1 == 'DELETE' && r.$2 == '/mcp/accounts/p1',
      ),
      isTrue,
    );
    await tester.pumpWidget(const SizedBox());
    client.dispose();
  });
}
