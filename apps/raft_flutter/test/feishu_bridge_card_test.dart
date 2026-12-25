import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/feishu_bridge_card.dart';
import 'package:raft_ui/raft_ui.dart';

const _reg = '00000000-0000-4000-8000-000000000001';
const _path = '/im-bridges/feishu/provisioning';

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

Map<String, dynamic> _connection({
  bool manager = true,
  String? callbackVerifiedAt = '2026-12-24T00:00:00Z',
  String installState = 'active',
}) => {
  'registrationId': _reg,
  'appId': 'cli_a1b2c3',
  'tenantName': 'Acme',
  'installState': installState,
  'connectionEpoch': 2,
  'callbackUrl': manager ? 'https://raft.example/api/feishu' : null,
  'callbackVerifiedAt': callbackVerifiedAt,
  'credentials': manager
      ? [
          {
            'purpose': 'feishu_app_secret',
            'set': true,
            'updatedAt': '2026-12-24T00:00:00Z',
            'awaitingVerification': false,
          },
          {
            'purpose': 'feishu_encrypt_key',
            'set': true,
            'updatedAt': null,
            'awaitingVerification': true,
          },
          {
            'purpose': 'feishu_verification_token',
            'set': false,
            'updatedAt': null,
            'awaitingVerification': false,
          },
        ]
      : const [],
};

Map<String, dynamic> _provisioning({
  bool manager = true,
  bool connected = true,
  String? callbackVerifiedAt = '2026-12-24T00:00:00Z',
  String installState = 'active',
  List<Map<String, dynamic>> pairs = const [],
  bool outboundReady = true,
}) => {
  'protocolVersion': 1,
  'viewer': manager ? 'manager' : 'member',
  'connection': connected
      ? _connection(
          manager: manager,
          callbackVerifiedAt: callbackVerifiedAt,
          installState: installState,
        )
      : null,
  'pairs': pairs,
  if (outboundReady) 'outboundReady': true,
};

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
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: child,
    ),
  ),
);

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets(
    'the setup steps: checklist, credentials, then the callback URL',
    (tester) async {
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var connected = false;
      var verified = false;
      final (w, adapter) = await _fixture(tester, (options) {
        if (options.path == _path && options.method == 'GET') {
          return (
            200,
            _provisioning(
              connected: connected,
              callbackVerifiedAt: verified ? '2026-12-24T00:00:00Z' : null,
            ),
          );
        }
        if (options.path == '$_path/credentials' && options.method == 'POST') {
          connected = true;
          return (200, _provisioning(callbackVerifiedAt: null));
        }
        if (options.path == '$_path/outbound-notes') {
          return (200, {'missingScopes': const [], 'unsentFiles': const []});
        }
        return (404, {'error': 'not found'});
      });
      await tester.pumpWidget(
        _host(FeishuBridgeCard(controller: w, canManage: true)),
      );
      await _settle(tester);
      expect(find.byKey(const ValueKey('feishu-bridge-card')), findsOneWidget);
      expect(find.text('Raft for Feishu'), findsOneWidget);
      expect(find.text('Create the app in Feishu'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('feishu-bridge-read-scope')),
        findsOneWidget,
      );
      expect(find.text('im:message.group_msg'), findsOneWidget);
      expect(find.text('Create the app'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('feishu-bridge-build-continue')),
      );
      await tester.pump();
      expect(find.text("Enter the app's credentials"), findsOneWidget);
      // Empty submit: field errors, no request.
      await tester.tap(
        find.byKey(const ValueKey('feishu-bridge-connect-submit')),
      );
      await tester.pump();
      expect(
        find.text('An App ID starts with cli_ followed by letters and digits.'),
        findsNothing,
      );
      expect(
        find.text('Enter this value from the Feishu developer console.'),
        findsNWidgets(4),
      );
      final fields = find.byType(RaftTextInput);
      await tester.enterText(fields.at(0), 'cli_a1b2c3');
      await tester.enterText(fields.at(1), 'secret');
      await tester.enterText(fields.at(2), 'key');
      await tester.enterText(fields.at(3), 'token');
      await tester.tap(
        find.byKey(const ValueKey('feishu-bridge-connect-submit')),
      );
      await _settle(tester);
      final post = adapter.requests
          .where((r) => r.$1 == 'POST' && r.$2 == '$_path/credentials')
          .single;
      expect(post.$3, {
        'appId': 'cli_a1b2c3',
        'appSecret': 'secret',
        'encryptKey': 'key',
        'verificationToken': 'token',
      });
      // The callback step: the URL to paste and Feishu still checking.
      expect(find.text('Add the callback URL in Feishu'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('feishu-bridge-callback-url')),
        findsOneWidget,
      );
      expect(
        find.text('Waiting for Feishu to verify the callback URL…'),
        findsOneWidget,
      );
      // A check that finds it verified moves to the connected view.
      connected = true;
      verified = true;
      await tester.tap(
        find.byKey(const ValueKey('feishu-bridge-callback-recheck')),
      );
      await _settle(tester);
      expect(find.text('Add the callback URL in Feishu'), findsNothing);
      expect(find.text('Organization'), findsOneWidget);
      expect(find.text('Acme'), findsOneWidget);
      expect(find.text('cli_a1b2c3'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('feishu-bridge-connection-actions')),
        findsOneWidget,
      );
    },
  );

  testWidgets('a member reads the connection without manager parts', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final (w, adapter) = await _fixture(tester, (options) {
      if (options.path == _path && options.method == 'GET') {
        return (200, _provisioning(manager: false));
      }
      return (404, {'error': 'not found'});
    });
    await tester.pumpWidget(
      _host(FeishuBridgeCard(controller: w, canManage: false)),
    );
    await _settle(tester);
    expect(find.text('View only'), findsOneWidget);
    expect(find.text('Acme'), findsOneWidget);
    expect(find.text('App Secret'), findsNothing);
    expect(
      find.byKey(const ValueKey('feishu-bridge-connection-actions')),
      findsNothing,
    );
    expect(
      adapter.requests.any((r) => r.$2 == '$_path/outbound-notes'),
      isFalse,
    );
  });

  testWidgets('Status shows the refused secret and Replace credentials '
      'sends only the filled field', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var replaced = false;
    final (w, adapter) = await _fixture(tester, (options) {
      if (options.path == _path && options.method == 'GET') {
        return (
          200,
          _provisioning(installState: replaced ? 'active' : 'reauth_required'),
        );
      }
      if (options.path == '$_path/outbound-notes') {
        return (200, {'missingScopes': const [], 'unsentFiles': const []});
      }
      if (options.path == '$_path/credentials' && options.method == 'PUT') {
        replaced = true;
        return (200, _provisioning());
      }
      return (404, {'error': 'not found'});
    });
    await tester.pumpWidget(
      _host(FeishuBridgeCard(controller: w, canManage: true)),
    );
    await _settle(tester);
    expect(find.byKey(const ValueKey('feishu-bridge-status')), findsOneWidget);
    expect(
      find.text('Feishu no longer accepts the App Secret'),
      findsOneWidget,
    );
    expect(
      find.text(
        "Messages aren't syncing. Enter the app's current App Secret to continue.",
      ),
      findsOneWidget,
    );
    // The Status row's own Replace credentials opens the form.
    await tester.tap(find.byKey(const ValueKey('feishu-bridge-replace-open')));
    await tester.pump();
    expect(find.text('Replace credentials'), findsNWidgets(2));
    await tester.tap(
      find.byKey(const ValueKey('feishu-bridge-replace-submit')),
    );
    await tester.pump();
    expect(
      find.text('Fill in at least one credential to replace.'),
      findsOneWidget,
    );
    final inputs = find.byType(RaftTextInput);
    await tester.enterText(inputs.at(0), 'new-secret');
    await tester.tap(
      find.byKey(const ValueKey('feishu-bridge-replace-submit')),
    );
    await _settle(tester);
    final put = adapter.requests
        .where((r) => r.$1 == 'PUT' && r.$2 == '$_path/credentials')
        .single;
    expect(put.$3, {
      'expectedRegistrationId': _reg,
      'expectedConnectionEpoch': 2,
      'appSecret': 'new-secret',
    });
    expect(
      find.byKey(const ValueKey('feishu-bridge-replace-submit')),
      findsNothing,
    );
  });

  testWidgets('Status lists missing permissions and unsent files', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final (w, adapter) = await _fixture(tester, (options) {
      if (options.path == _path && options.method == 'GET') {
        return (200, _provisioning());
      }
      if (options.path == '$_path/outbound-notes') {
        expect(options.queryParameters, {
          'readScope': '1',
          'membersScope': '1',
        });
        return (
          200,
          {
            'missingScopes': ['im:resource'],
            'unsentFiles': [
              {
                'deliveryId': '00000000-0000-4000-8000-000000000011',
                'raftChannelId': '00000000-0000-4000-8000-000000000003',
                'files': 2,
                'since': '2026-12-24T00:00:00Z',
              },
            ],
          },
        );
      }
      return (404, {'error': 'not found'});
    });
    await tester.pumpWidget(
      _host(FeishuBridgeCard(controller: w, canManage: true)),
    );
    await _settle(tester);
    expect(
      find.byKey(const ValueKey('feishu-bridge-missing-scopes')),
      findsOneWidget,
    );
    expect(find.text('Feishu app is missing a permission'), findsOneWidget);
    expect(
      find.text(
        'im:resource: Images and files from Raft show in Feishu as a link to Raft.',
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('feishu-bridge-unsent-files')),
      findsOneWidget,
    );
    expect(find.text("Some files didn't reach Feishu"), findsOneWidget);
    expect(
      adapter.requests.any((r) => r.$2 == '$_path/outbound-notes'),
      isTrue,
    );
  });

  testWidgets('Disconnect asks first, then posts and says so', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var disconnected = false;
    final (w, adapter) = await _fixture(tester, (options) {
      if (options.path == _path && options.method == 'GET') {
        return (200, _provisioning(connected: !disconnected));
      }
      if (options.path == '$_path/outbound-notes') {
        return (200, {'missingScopes': const [], 'unsentFiles': const []});
      }
      if (options.path == '$_path/disconnect' && options.method == 'POST') {
        disconnected = true;
        return (200, _provisioning(connected: false));
      }
      return (404, {'error': 'not found'});
    });
    await tester.pumpWidget(
      _host(FeishuBridgeCard(controller: w, canManage: true)),
    );
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('feishu-bridge-disconnect')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Disconnect Feishu?'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('feishu-bridge-disconnect-confirm')),
    );
    await _settle(tester);
    final post = adapter.requests
        .where((r) => r.$1 == 'POST' && r.$2 == '$_path/disconnect')
        .single;
    expect(post.$3, {
      'expectedRegistrationId': _reg,
      'expectedConnectionEpoch': 2,
    });
    expect(
      find.byKey(const ValueKey('feishu-bridge-disconnected')),
      findsOneWidget,
    );
    expect(find.text('Feishu is disconnected'), findsOneWidget);
    // Back at the checklist for a new connection.
    expect(find.text('Create the app in Feishu'), findsOneWidget);
  });

  testWidgets('a failed connect says Raft\'s sentence for the refusal', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final (w, _) = await _fixture(tester, (options) {
      if (options.path == _path && options.method == 'GET') {
        return (200, _provisioning(connected: false));
      }
      if (options.path == '$_path/credentials') {
        return (
          409,
          {'error': 'refused', 'code': 'feishu_credentials_invalid'},
        );
      }
      return (404, {'error': 'not found'});
    });
    await tester.pumpWidget(
      _host(FeishuBridgeCard(controller: w, canManage: true)),
    );
    await _settle(tester);
    await tester.tap(
      find.byKey(const ValueKey('feishu-bridge-build-continue')),
    );
    await tester.pump();
    final fields = find.byType(RaftTextInput);
    await tester.enterText(fields.at(0), 'cli_a1b2c3');
    await tester.enterText(fields.at(1), 'secret');
    await tester.enterText(fields.at(2), 'key');
    await tester.enterText(fields.at(3), 'token');
    await tester.tap(
      find.byKey(const ValueKey('feishu-bridge-connect-submit')),
    );
    await _settle(tester);
    expect(find.byKey(const ValueKey('feishu-bridge-error')), findsOneWidget);
    expect(
      find.text(
        "Feishu didn't accept this App ID and App Secret. Check them in the Feishu developer console and enter them again.",
      ),
      findsOneWidget,
    );
  });

  testWidgets('a failed load says so, and Try again is offered by Status', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var calls = 0;
    final (w, _) = await _fixture(tester, (options) {
      if (options.path == _path && options.method == 'GET') {
        calls++;
        if (calls == 1) return (500, {'error': 'boom'});
        return (200, _provisioning());
      }
      if (options.path == '$_path/outbound-notes') {
        return (500, {'error': 'boom'});
      }
      return (404, {'error': 'not found'});
    });
    await tester.pumpWidget(
      _host(FeishuBridgeCard(controller: w, canManage: true)),
    );
    await _settle(tester);
    expect(
      find.byKey(const ValueKey('feishu-bridge-load-failed')),
      findsOneWidget,
    );
    // A fresh card reads again and the notes failure shows Try again.
    await tester.pumpWidget(
      _host(
        FeishuBridgeCard(
          key: const ValueKey('again'),
          controller: w,
          canManage: true,
        ),
      ),
    );
    await _settle(tester);
    expect(
      find.byKey(const ValueKey('feishu-bridge-missing-scopes-unread')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('feishu-bridge-status-retry')),
      findsOneWidget,
    );
  });
}
