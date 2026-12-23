import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/mcp_account_model.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/mcp_model_agent_app_rows.dart';
import 'package:raft_ui/raft_ui.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.handler);

  final (int, Object?) Function(RequestOptions options) handler;
  final requests = <(String method, String path)>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    requests.add((options.method, options.path));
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

List<Map<String, Object?>> _apps() => [
  {
    'appId': 'notion',
    'app': {'id': 'notion', 'name': 'Notion', 'logoUrl': null},
    'uses': {'kind': 'shared', 'isDefault': true},
    'status': 'ready',
    'canExclude': true,
    'canUnexclude': false,
    'creatorOff': false,
    'adminExcluded': false,
  },
  {
    'appId': 'linear',
    'app': {'id': 'linear', 'name': 'Linear', 'logoUrl': null},
    'uses': {'kind': 'none', 'reason': 'excluded', 'setBy': 'creator'},
    'status': 'none',
    'canExclude': false,
    'canUnexclude': false,
    'creatorOff': true,
    'adminExcluded': false,
  },
];

void main() {
  testWidgets(
    'rows: account line, switch write and reload, fallback when off',
    (tester) async {
      var flag = true;
      var excluded = false;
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
        if (options.path == '/mcp/agents/a1/apps') {
          final apps = _apps();
          if (excluded) {
            apps[0]['uses'] = {
              'kind': 'none',
              'reason': 'excluded',
              'setBy': 'admin',
            };
            apps[0]['excluded'] = true;
            apps[0]['canExclude'] = false;
            apps[0]['canUnexclude'] = true;
          }
          return (200, apps);
        }
        if (options.path == '/mcp/apps/notion/exclusions/a1') {
          excluded = true;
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
            body: McpModelAgentAppRows(
              workspace: workspace,
              api: McpAccountModelApi(client),
              agentId: 'a1',
              agentName: 'Rex',
              fallback: const [Text('legacy mcp rows')],
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Notion'), findsOneWidget);
      expect(find.text('On the shared account'), findsOneWidget);
      expect(find.text('Linear'), findsOneWidget);
      expect(find.text('Turned off'), findsOneWidget);
      // Linear is off by its creator and not switchable: no switch for it.
      expect(
        find.byKey(const ValueKey('mcp-model-agent-app-switch-linear')),
        findsNothing,
      );
      await tester.tap(
        find.byKey(const ValueKey('mcp-model-agent-app-switch-notion')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(
        adapter.requests.any(
          (r) => r.$1 == 'PUT' && r.$2 == '/mcp/apps/notion/exclusions/a1',
        ),
        isTrue,
      );
      expect(find.text("Can't use: excluded"), findsOneWidget);
      await tester.pumpWidget(const SizedBox());

      flag = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(
            body: McpModelAgentAppRows(
              workspace: workspace,
              api: McpAccountModelApi(client),
              agentId: 'a1',
              agentName: 'Rex',
              fallback: const [Text('legacy mcp rows')],
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('legacy mcp rows'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      client.dispose();
    },
  );
}
