import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/server_theme_section.dart';
import 'package:raft_flutter/platform/web_billing.dart';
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

Future<(WorkspaceController, RaftClient, _Adapter)> _fixture(
  WidgetTester tester, {
  (int, Object?) Function(RequestOptions options)? handler,
}) async {
  _phone(tester);
  final adapter = _Adapter(
    handler ??
        (options) {
          if (options.path == '/servers/s1/appearance-settings') {
            if (options.method == 'PATCH' && options.data is Map) {
              final body = options.data as Map;
              return (
                200,
                <String, Object?>{
                  'theme': body['theme'] ?? 'raft',
                  'themeDecor': body['themeDecor'] ?? true,
                },
              );
            }
            return (
              200,
              <String, Object?>{'theme': 'raft', 'themeDecor': true},
            );
          }
          return (404, <String, Object?>{'error': 'not found'});
        },
  );
  final client = RaftClient(
    origin: 'https://raft.example.invalid',
    transport: Dio()..httpClientAdapter = adapter,
    sessionStore: MemorySessionStore(),
  );
  final workspace = WorkspaceController(client);
  addTearDown(workspace.dispose);
  workspace.server = RaftRecord({
    'id': 's1',
    'name': 'Alpha',
    'slug': 'alpha',
    'role': 'owner',
    'plan': 'pro',
    'theme': 'raft',
    'themeDecor': true,
  });
  workspace.servers = [workspace.server!];
  return (workspace, client, adapter);
}

Widget _host(Widget child) => MaterialApp(
  theme: raftTheme(),
  home: Scaffold(
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: child,
    ),
  ),
);

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(900, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('renders light/dark, the theme groups and the decor switch', (
    tester,
  ) async {
    final (workspace, client, _) = await _fixture(tester);
    await tester.pumpWidget(
      _host(
        ServerThemeSection(
          controller: workspace,
          appearance: const RaftAppearance(),
          onAppearance: (_) {},
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Light and dark'), findsOneWidget);
    expect(find.text('Basics'), findsOneWidget);
    expect(find.text('Avatar series'), findsOneWidget);
    expect(find.text('Only you see it.'), findsOneWidget);
    expect(find.text('Pixel art on the frame'), findsOneWidget);
    // The default theme: Raft Yellow with the Default hint; the Pro badge on
    // Boring Gray; a card per Web theme.
    for (final id in [
      'raft',
      'boring',
      'bots',
      'critters',
      'space',
      'desk',
      'food',
      'quest',
      'weather',
      'plants',
      'spooky',
    ]) {
      expect(find.byKey(ValueKey('server-theme-$id')), findsOneWidget);
    }
    expect(find.text('Raft Yellow'), findsOneWidget);
    expect(find.text('Default'), findsOneWidget);
    expect(find.text('Boring Gray'), findsOneWidget);
    expect(find.text('Pro'), findsOneWidget);
    // Raft Yellow has no decor: the switch is off and disabled with the note.
    final decor = tester.widget<RaftSwitch>(
      find.byKey(const ValueKey('server-theme-decor-switch')),
    );
    expect(decor.value, isFalse);
    expect(decor.enabled, isFalse);
    expect(find.text('This theme has no pixel art.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    client.dispose();
  });

  testWidgets('picking a theme PATCHes appearance-settings and repaints', (
    tester,
  ) async {
    final (workspace, client, adapter) = await _fixture(tester);
    await tester.pumpWidget(
      _host(
        ServerThemeSection(
          controller: workspace,
          appearance: const RaftAppearance(),
          onAppearance: (_) {},
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    adapter.requests.clear();
    await tester.tap(find.byKey(const ValueKey('server-theme-bots')));
    await tester.pump();
    // Optimistic: the server record carries the new theme at once, and the
    // app paints it (server_theme_look reads the record).
    expect(workspace.server!.json['theme'], 'bots');
    await tester.pump(const Duration(milliseconds: 50));
    final patch = adapter.requests.where((r) => r.$1 == 'PATCH');
    expect(patch, hasLength(1));
    expect(patch.single.$2, '/servers/s1/appearance-settings');
    expect(patch.single.$3, {'theme': 'bots'});
    expect(workspace.server!.json['theme'], 'bots');
    // Bots has decor: the switch is on and enabled now.
    final decor = tester.widget<RaftSwitch>(
      find.byKey(const ValueKey('server-theme-decor-switch')),
    );
    expect(decor.value, isTrue);
    expect(decor.enabled, isTrue);
    await tester.pumpWidget(const SizedBox());
    client.dispose();
  });

  testWidgets('a failed save rolls back to the confirmed look with a banner', (
    tester,
  ) async {
    final (workspace, client, _) = await _fixture(
      tester,
      handler: (options) {
        if (options.method == 'GET' &&
            options.path == '/servers/s1/appearance-settings') {
          return (200, <String, Object?>{'theme': 'raft', 'themeDecor': true});
        }
        if (options.method == 'PATCH') {
          return (500, <String, Object?>{'error': 'boom'});
        }
        return (404, <String, Object?>{'error': 'not found'});
      },
    );
    await tester.pumpWidget(
      _host(
        ServerThemeSection(
          controller: workspace,
          appearance: const RaftAppearance(),
          onAppearance: (_) {},
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byKey(const ValueKey('server-theme-space')));
    await tester.pump();
    expect(workspace.server!.json['theme'], 'space');
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    expect(workspace.server!.json['theme'], 'raft');
    expect(find.text('Couldn’t save your theme. Try again.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    client.dispose();
  });

  testWidgets('a Pro theme on a Free server opens the Web upgrade, no PATCH', (
    tester,
  ) async {
    final (workspace, client, adapter) = await _fixture(tester);
    workspace.server = RaftRecord({...workspace.server!.json, 'plan': 'free'});
    workspace.servers = [workspace.server!];
    Uri? opened;
    final previous = webBillingLauncher;
    webBillingLauncher = (uri) async {
      opened = uri;
      return true;
    };
    addTearDown(() => webBillingLauncher = previous);
    await tester.pumpWidget(
      _host(
        ServerThemeSection(
          controller: workspace,
          appearance: const RaftAppearance(),
          onAppearance: (_) {},
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    adapter.requests.clear();
    await tester.tap(find.byKey(const ValueKey('server-theme-boring')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(adapter.requests.where((r) => r.$1 == 'PATCH'), isEmpty);
    expect(workspace.server!.json['theme'], 'raft');
    expect(opened, isNotNull);
    expect(opened!.queryParameters['upgrade'], 'pro_theme');
    await tester.pumpWidget(const SizedBox());
    client.dispose();
  });
}
