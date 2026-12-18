import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/apps_route.dart';
import 'package:raft_flutter/features/mcp_app_detail.dart';
import 'package:raft_flutter/features/mcp_legacy_write_retired_host.dart';
import 'package:raft_ui/raft_ui.dart';

import 'parity/cases/screens/screen_fixture.dart';

class _ToastTestAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    if (options.path == '/auth/login') {
      return ResponseBody.fromString(
        jsonEncode({
          'accessToken': 'tok',
          'refreshToken': 'ref',
          'user': {'id': 'u1', 'name': 'Ada', 'email': 'ada@example.test'},
        }),
        200,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    }
    return ResponseBody.fromString(
      jsonEncode({
        'error': 'Moved to App Accounts',
        'code': mcpLegacyWriteRetiredCode,
      }),
      409,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _OfflineSocketClient extends RaftClient {
  _OfflineSocketClient({
    required super.origin,
    required super.transport,
    required super.sessionStore,
  });

  @override
  void connect() {}
}

Future<(RaftClient, WorkspaceController)> _realWorkspace() async {
  const origin = 'https://raft.example.invalid';
  final client = _OfflineSocketClient(
    origin: origin,
    transport: Dio()..httpClientAdapter = _ToastTestAdapter(),
    sessionStore: MemorySessionStore(),
  );
  await client.login('fixture', 'fixture');
  client.selectServer('s1');
  final server = RaftRecord({
    'id': 's1',
    'name': 'Acme',
    'slug': 'acme',
    'role': 'member',
  });
  final workspace = WorkspaceController(client)
    ..servers = [server]
    ..server = server;
  return (client, workspace);
}

Future<Object?> _expectRefused(
  WidgetTester tester,
  Future<dynamic> Function() call,
) => tester.runAsync<Object?>(() async {
  try {
    await call();
    return null;
  } catch (error) {
    return error;
  }
});

void main() {
  testWidgets(
    'shows info toast with Open accounts action on 409 managed_mcp_legacy_write_retired and opens the App accounts location',
    (tester) async {
      final (client, workspace) = (await tester.runAsync(_realWorkspace))!;
      addTearDown(() {
        workspace.dispose();
        client.dispose();
      });

      final opened = <Uri>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: raftTheme().copyWith(platform: TargetPlatform.linux),
          home: RaftToastHost(
            child: McpLegacyWriteRetiredHost(
              workspace: workspace,
              openLocation: (uri) async => opened.add(uri),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      );

      // App-specific legacy write -> action opens /s/acme/apps?mcp_app=notion-1.
      final first = await _expectRefused(
        tester,
        () => client.request(
          'PUT',
          '/mcp/agents/a1/assignments/notion-1',
          data: const {'enabled': true},
        ),
      );
      expect(first, isA<RaftApiException>());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.text("This setting moved to the App's Accounts"),
        findsOneWidget,
      );
      expect(find.text('Open accounts'), findsOneWidget);

      await tester.tap(find.text('Open accounts'));
      await tester.pump();
      expect(opened, [Uri.parse('/s/acme/apps?mcp_app=notion-1')]);

      // Connection-only legacy write (no appId in path) -> /s/acme/apps.
      opened.clear();
      final second = await _expectRefused(
        tester,
        () => client.request('DELETE', '/mcp/connections/c1/agents/a1'),
      );
      expect(second, isA<RaftApiException>());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.text('Open accounts'));
      await tester.pump();
      expect(opened, [Uri.parse('/s/acme/apps')]);
      await tester.pump(const Duration(seconds: 10));
    },
  );

  testWidgets('renders Chinese copy for retired legacy MCP write toast', (
    tester,
  ) async {
    final (client, workspace) = (await tester.runAsync(_realWorkspace))!;
    addTearDown(() {
      workspace.dispose();
      client.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('zh'),
        supportedLocales: const [Locale('en'), Locale('zh')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: raftTheme().copyWith(platform: TargetPlatform.linux),
        home: RaftToastHost(
          child: McpLegacyWriteRetiredHost(
            workspace: workspace,
            openLocation: (_) async {},
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );

    final err = await _expectRefused(
      tester,
      () => client.request('PUT', '/mcp/apps/notion-1/default', data: const {}),
    );
    expect(err, isA<RaftApiException>());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('这个设置已经移到应用详情 › 账号'), findsOneWidget);
    expect(find.text('打开账号'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets(
    'AppsRoute consumes ?mcp_app=<id> and opens McpAppDetail for a member',
    (tester) async {
      final client = ScreenFixtureClient(
        (method, route, query) => switch ((method, route)) {
          ('POST', '/feature-flags/evaluate') => {
            'flags': {'mcp_personal_accounts': true},
          },
          ('GET', '/mcp/apps') => {
            'apps': [
              {
                'id': 'notion-app',
                'name': 'Notion',
                'description': 'Docs and wikis',
                'source': {'kind': 'template', 'templateKey': 'notion'},
                'status': {'defaultConnectionStatus': 'connected'},
              },
            ],
          },
          ('GET', '/mcp/apps/notion-app') => {
            'id': 'notion-app',
            'profile': {'name': 'Notion', 'description': 'Docs and wikis'},
            'server': {
              'endpointUrl': 'https://mcp.notion.com/mcp',
              'authKind': 'oauth',
              'requiredHeaderNames': <String>[],
              'tools': <Object?>[],
            },
            'source': {'kind': 'template', 'maintainedByRaft': true},
            'agentsSummary': {'total': 0},
            'connections': <Object?>[],
            'myAgents': <Object?>[],
            'viewer': {'canManage': false},
            'personalAccounts': true,
            'membersCanConnect': true,
          },
          ('GET', '/integrations/marketplace/listings') => {
            'items': <Object?>[],
            'total': 0,
          },
          _ => const <Object?>[],
        },
        user: const {'id': 'u1', 'name': 'Ada', 'email': 'ada@example.test'},
        server: 's1',
      );
      final server = RaftRecord({
        'id': 's1',
        'name': 'Acme',
        'slug': 'acme',
        'role': 'member',
      });
      final workspace = WorkspaceController(client)
        ..servers = [server]
        ..server = server;
      addTearDown(() {
        workspace.dispose();
        client.dispose();
      });

      workspace.navigation.navigate(
        workspace.location.withQuery({
          'mcp_app': 'notion-app',
          'mcp_account': 'shared',
        }),
      );
      tester.view.physicalSize = const Size(1280, 860);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: raftTheme().copyWith(platform: TargetPlatform.linux),
          home: RaftToastHost(
            child: Scaffold(body: AppsRoute(workspace: workspace)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(McpAppDetail), findsOneWidget);
      expect(workspace.location.query('mcp_app'), isNull);
      expect(workspace.location.query('mcp_account'), isNull);
    },
  );
}
