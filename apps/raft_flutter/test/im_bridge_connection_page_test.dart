import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/im_bridges_section.dart';
import 'package:raft_flutter/features/settings_sub_pages.dart';
import 'package:raft_ui/raft_ui.dart';

const _reg = '00000000-0000-4000-8000-000000000001';
const _provisioning = '/im-bridges/feishu/provisioning';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.handler);
  final (int, Object?) Function(RequestOptions options) handler;
  final requests =
      <(String method, String path, Object? data, Object? query)>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    requests.add((
      options.method,
      options.path,
      options.data,
      options.queryParameters,
    ));
    final (status, body) = handler(options);
    return ResponseBody.fromString(
      body == null ? '' : jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _directions(bool a, bool b) => {'toIm': a, 'fromIm': b};

Map<String, dynamic> _caps() => {
  'pausable': true,
  'deliveriesList': true,
  'reauthorize': false,
  'replaceCredentials': true,
  'files': _directions(true, false),
  'reactions': _directions(true, true),
  'edits': _directions(false, false),
  'deletes': _directions(false, false),
  'threads': _directions(true, true),
  'mentions': _directions(true, true),
};

Map<String, dynamic> _feishu({
  bool canManage = true,
  bool connected = true,
  Map<String, dynamic>? statement,
}) => {
  'id': 'feishu',
  'displayName': 'Feishu',
  'enabled': true,
  'canManage': canManage,
  'capabilities': _caps(),
  'connection': connected
      ? {
          'state': 'connected',
          'accountName': 'Acme',
          'health': {'state': 'healthy', 'reason': 'healthy'},
          'linkCount': 1,
          'groupMsgStatement': statement,
          'registrationId': _reg,
          'connectionEpoch': 2,
        }
      : null,
  'error': null,
};

Map<String, dynamic> _overview({
  bool canManage = true,
  bool connected = true,
  Map<String, dynamic>? statement,
}) => {
  'providers': [
    _feishu(canManage: canManage, connected: connected, statement: statement),
  ],
  'links': const [],
};

Map<String, dynamic> _provisioningResponse({bool manager = true}) => {
  'protocolVersion': 1,
  'viewer': manager ? 'manager' : 'member',
  'connection': {
    'registrationId': _reg,
    'appId': 'cli_a1b2c3',
    'tenantName': 'Acme',
    'installState': 'active',
    'connectionEpoch': 2,
    'callbackUrl': manager ? 'https://raft.example/api/feishu' : null,
    'callbackVerifiedAt': '2026-12-24T00:00:00Z',
    'credentials': manager
        ? [
            {
              'purpose': 'feishu_app_secret',
              'set': true,
              'updatedAt': null,
              'awaitingVerification': false,
            },
          ]
        : const [],
  },
  'pairs': const [],
  'outboundReady': true,
};

(int, Object?) _flags({bool feishu = true}) => (
  200,
  {
    'evaluations': [
      {'key': 'slack_bridge_v0', 'enabled': false, 'variant': 'flag'},
      {'key': 'feishu_bridge_v0', 'enabled': feishu, 'variant': 'flag'},
    ],
  },
);

Future<(WorkspaceController, _Adapter)> _fixture(
  WidgetTester tester,
  (int, Object?) Function(RequestOptions options) handler,
) async {
  final adapter = _Adapter(handler);
  final client = RaftClient(
    origin: 'https://raft.example.invalid',
    transport: Dio()..httpClientAdapter = adapter,
    sessionStore: MemorySessionStore(),
  );
  final w = WorkspaceController(client);
  addTearDown(() {
    w.dispose();
    client.dispose();
  });
  w.server = RaftRecord({
    'id': 's1',
    'name': 'Alpha',
    'slug': 'alpha',
    'role': 'owner',
  });
  return (w, adapter);
}

Widget _host(Widget child) => MaterialApp(
  theme: raftTheme(),
  home: Scaffold(
    body: SettingsSubPageScope(
      open: (_, _) {},
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: child,
      ),
    ),
  ),
);

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets(
    'the Feishu page shows What syncs and confirms the group-msg statement',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 2600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Map<String, dynamic>? statement;
      final (w, adapter) = await _fixture(tester, (options) {
        if (options.path == '/feature-flags/evaluate') return _flags();
        if (options.path == '/im-bridges') {
          return (200, _overview(statement: statement));
        }
        if (options.path == _provisioning && options.method == 'GET') {
          return (200, _provisioningResponse());
        }
        if (options.path == '$_provisioning/outbound-notes') {
          return (200, {'missingScopes': const [], 'unsentFiles': const []});
        }
        if (options.path == '$_provisioning/group-msg-statement') {
          statement = {
            'byUserId': '00000000-0000-4000-8000-000000000099',
            'at': '2026-12-24T00:00:00Z',
          };
          return (200, {'statement': statement});
        }
        return (404, {'error': 'not found'});
      });
      await tester.pumpWidget(
        _host(ImBridgesConnectionPage(controller: w, provider: 'feishu')),
      );
      await _settle(tester);
      expect(
        find.byKey(const ValueKey('im-bridge-connection-page-feishu')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('feishu-bridge-card')), findsOneWidget);
      // The card told the page which connection it shows: the page read the
      // overview again (its second GET) and matches the statement to it.
      expect(
        adapter.requests.where((r) => r.$2 == '/im-bridges').length,
        greaterThanOrEqualTo(2),
      );
      // What syncs: the rows and both directions' headings.
      expect(
        find.byKey(const ValueKey('im-bridge-what-syncs')),
        findsOneWidget,
      );
      expect(find.text('What syncs'), findsOneWidget);
      expect(find.text('Raft → Feishu'), findsOneWidget);
      expect(find.text('Feishu → Raft'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('im-bridge-syncs-text')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('im-bridge-syncs-files')),
        findsOneWidget,
      );
      expect(find.text('—'), findsWidgets);
      // The statement card: checkbox then Confirm.
      expect(
        find.byKey(const ValueKey('im-bridge-feishu-statement')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('im-bridge-feishu-statement-confirm')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey('im-bridge-feishu-statement-approved')),
      );
      await tester.pump();
      await tester.tap(
        find.byKey(const ValueKey('im-bridge-feishu-statement-confirm')),
      );
      await _settle(tester);
      final post = adapter.requests
          .where(
            (r) =>
                r.$1 == 'POST' && r.$2 == '$_provisioning/group-msg-statement',
          )
          .single;
      expect(post.$3, {
        'expectedRegistrationId': _reg,
        'expectedConnectionEpoch': 2,
        'groupMsgApprovalConfirmed': true,
      });
      // After the read, the statement line shows who confirmed it.
      expect(
        find.byKey(const ValueKey('im-bridge-feishu-statement-made')),
        findsOneWidget,
      );
      expect(find.textContaining('Confirmed by'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('im-bridge-feishu-statement-confirm')),
        findsNothing,
      );
    },
  );

  testWidgets('a member reads the statement without the form', (tester) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final (w, _) = await _fixture(tester, (options) {
      if (options.path == '/feature-flags/evaluate') return _flags();
      if (options.path == '/im-bridges') {
        return (200, _overview(canManage: false));
      }
      if (options.path == _provisioning && options.method == 'GET') {
        return (200, _provisioningResponse(manager: false));
      }
      return (404, {'error': 'not found'});
    });
    await tester.pumpWidget(
      _host(ImBridgesConnectionPage(controller: w, provider: 'feishu')),
    );
    await _settle(tester);
    expect(
      find.byKey(const ValueKey('im-bridge-feishu-statement')),
      findsOneWidget,
    );
    expect(find.text('Not confirmed yet.'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('im-bridge-feishu-statement-confirm')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('im-bridge-feishu-statement-approved')),
      findsNothing,
    );
  });

  testWidgets(
    'the overview connection row shows the statement or the next step',
    (tester) async {
      tester.view.physicalSize = const Size(900, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Map<String, dynamic>? statement = {
        'byUserId': '00000000-0000-4000-8000-000000000099',
        'at': '2026-12-24T00:00:00Z',
      };
      final (w, _) = await _fixture(tester, (options) {
        if (options.path == '/feature-flags/evaluate') return _flags();
        if (options.path == '/im-bridges') {
          return (200, _overview(statement: statement));
        }
        return (404, {'error': 'not found'});
      });
      await tester.pumpWidget(_host(ImBridgesSettingsSection(controller: w)));
      await _settle(tester);
      expect(
        find.textContaining('Feishu · 1 channel · Confirmed by'),
        findsOneWidget,
      );
      // Without a statement an owner is told what the next step is.
      statement = null;
      await tester.pumpWidget(
        _host(
          ImBridgesSettingsSection(key: const ValueKey('again'), controller: w),
        ),
      );
      await _settle(tester);
      expect(find.textContaining('Feishu · 1 channel'), findsOneWidget);
      expect(
        find.text(
          'Next: confirm the “Read all messages in associated group chat” permission',
        ),
        findsOneWidget,
      );
    },
  );
}
