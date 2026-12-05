import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/account_settings.dart';
import 'package:raft_ui/raft_ui.dart';

const _section = ValueKey('signed-in-devices-section');
const _dialog = ValueKey('signed-in-devices-dialog');
const _confirm = ValueKey('signed-in-devices-confirm');
const _current = ValueKey('signed-in-device-sign-out-current');
const _android = ValueKey('signed-in-device-sign-out-android');
const _others = ValueKey('signed-in-devices-sign-out-others');
const _loadFailed = "Couldn't load your signed-in devices.";
const _lostWarning = 'Also disconnects 1 computer approved from this device.';

const _noReach = {'computers': 0, 'agentKeys': 0};
const _androidReach = {'computers': 1, 'agentKeys': 2};

Map<String, Object?> _session(
  String id,
  String platform, {
  bool current = false,
  Map<String, int> reach = _noReach,
}) => {
  'id': id,
  'platform': platform,
  'version': '1.24.0',
  'createdAt': '2026-11-30T09:00:00.000Z',
  'lastActiveAt': '2026-12-01T10:00:00.000Z',
  'current': current,
  'lostDeviceReach': reach,
};

class _Transport implements HttpClientAdapter {
  final sessions = [
    _session('current', 'desktop_app', current: true),
    _session('android', 'android', reach: _androidReach),
    _session('web', 'browser'),
  ];
  final lists = <RequestOptions>[];
  final previews = <RequestOptions>[];
  final revokes = <RequestOptions>[];
  var failNextList = false;
  var previewAvailable = true;

  static ResponseBody json(Object value, [int status = 200]) =>
      ResponseBody.fromString(
        jsonEncode(value),
        status,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancelFuture,
  ) async {
    switch ((options.method, options.path)) {
      case ('POST', '/auth/login'):
        return json({
          'accessToken': 'fixture-access',
          'refreshToken': 'fixture-refresh',
          'user': {
            'id': 'owner',
            'name': 'reader',
            'email': 'fixture@example.invalid',
          },
        });
      case ('GET', '/me/sessions'):
        lists.add(options);
        if (failNextList) {
          failNextList = false;
          return json({}, 500);
        }
        return json({
          'sessions': sessions,
          'othersLostDeviceReach': sessions.any((row) => row['id'] == 'android')
              ? _androidReach
              : _noReach,
        });
      case ('GET', '/me/sessions/disconnect-preview'):
        previews.add(options);
        if (!previewAvailable) return json({}, 500);
        return json({
          'computers': [
            {
              'kind': 'computer',
              'id': 'studio-pc',
              'name': 'Studio workstation',
              'serverId': 'studio',
              'serverName': 'Studio',
              'agentCount': 3,
            },
          ],
          'agentKeys': 2,
        });
      case ('DELETE', '/me/sessions/android'):
        revokes.add(options);
        sessions.removeWhere((row) => row['id'] == 'android');
        return json({'cascade': 'none'});
      case ('POST', '/me/sessions/revoke-others'):
        revokes.add(options);
        final revoked = sessions.length - 1;
        sessions.removeWhere((row) => row['current'] != true);
        return json({'revoked': revoked, 'cascade': 'none'});
      default:
        return json({}, 404);
    }
  }

  @override
  void close({bool force = false}) {}
}

void _expectAccountRequest(RequestOptions request, String method, String path) {
  expect(request.method, method);
  expect(request.uri.path, '/api$path');
  expect(
    request.headers.keys.map((name) => name.toLowerCase()),
    isNot(contains('x-server-id')),
  );
}

void main() {
  Future<_Transport> mount(
    WidgetTester tester, {
    required Size size,
    required RaftInteraction interaction,
    bool failNextList = false,
    bool previewAvailable = true,
  }) async {
    final transport = _Transport()
      ..failNextList = failNextList
      ..previewAvailable = previewAvailable;
    final client = (await tester.runAsync(() async {
      final client = RaftClient(
        origin: 'https://fixture.invalid',
        sessionStore: MemorySessionStore(),
        transport: Dio()..httpClientAdapter = transport,
      );
      await client.login('fixture@example.invalid', 'fixture');
      return client;
    }))!;
    client.selectServer('active-workspace');
    final controller = WorkspaceController(client);
    final view = tester.view;
    view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(view.reset);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
      await tester.runAsync(client.dispose);
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        builder: (context, child) => RaftInteractionScope(
          interaction: interaction,
          child: RaftToastHost(child: child!),
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: AccountSettings(controller: controller),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return transport;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('the account list signs out one other device and refreshes', (
    tester,
  ) async {
    final transport = await mount(
      tester,
      size: const Size(856, 944),
      interaction: RaftInteraction.touchMode,
    );
    expect(find.byKey(_section), findsOneWidget);
    _expectAccountRequest(transport.lists.single, 'GET', '/me/sessions');
    expect(find.text('This device'), findsOneWidget);
    expect(find.byKey(_current), findsNothing);

    await tap(tester, find.byKey(_android));
    expect(find.text('Sign out of Android'), findsOneWidget);
    expect(transport.revokes, isEmpty);
    expect(find.text('Studio workstation'), findsNothing);

    await tap(tester, find.byKey(_confirm));

    final request = transport.revokes.single;
    _expectAccountRequest(request, 'DELETE', '/me/sessions/android');
    expect(request.data, {'reason': 'sign_out'});
    expect(transport.lists, hasLength(2));
    expect(find.byKey(_android), findsNothing);
    expect(find.text('This device'), findsOneWidget);
  });

  testWidgets('lost-device confirmation keeps the count when preview fails', (
    tester,
  ) async {
    final transport = await mount(
      tester,
      size: const Size(390, 844),
      interaction: RaftInteraction.pointerMode,
      previewAvailable: false,
    );
    await tap(tester, find.byKey(_android));
    final request = transport.previews.single;
    _expectAccountRequest(request, 'GET', '/me/sessions/disconnect-preview');
    expect(request.uri.queryParameters, {
      'action': 'lost_device_one',
      'familyId': 'android',
    });

    await tap(tester, find.text('I no longer have it'));
    expect(find.text('Sign out and disconnect'), findsOneWidget);
    expect(find.text(_lostWarning), findsOneWidget);
    expect(find.text('Studio workstation'), findsNothing);
    await tap(
      tester,
      find.descendant(of: find.byKey(_dialog), matching: find.text('Cancel')),
    );
    expect(find.byKey(_dialog), findsNothing);
    expect(transport.revokes, isEmpty);

    transport.previewAvailable = true;
    await tap(tester, find.byKey(_android));
    expect(transport.previews, hasLength(2));
    expect(find.text('Studio workstation'), findsNothing);
    await tap(tester, find.text('I no longer have it'));
    expect(find.text('Studio workstation'), findsOneWidget);
    expect(find.text('Studio · 3 agents stop'), findsOneWidget);
    expect(transport.revokes, isEmpty);
  });

  testWidgets('signing out all other devices uses the account bulk route', (
    tester,
  ) async {
    final transport = await mount(
      tester,
      size: const Size(944, 856),
      interaction: RaftInteraction.touchMode,
    );
    await tap(tester, find.byKey(_others));
    expect(transport.revokes, isEmpty);
    await tap(tester, find.byKey(_confirm));

    final request = transport.revokes.single;
    _expectAccountRequest(request, 'POST', '/me/sessions/revoke-others');
    expect(request.data, {'reason': 'sign_out'});
    expect(transport.lists, hasLength(2));
    expect(find.byKey(_others), findsNothing);
    expect(find.text('This device'), findsOneWidget);
  });

  testWidgets('retry fills the device list after an initial read failure', (
    tester,
  ) async {
    final transport = await mount(
      tester,
      size: const Size(1280, 800),
      interaction: RaftInteraction.pointerMode,
      failNextList: true,
    );
    final section = find.byKey(_section);
    expect(
      find.descendant(of: section, matching: find.text(_loadFailed)),
      findsOneWidget,
    );
    expect(find.byKey(_android), findsNothing);
    await tap(
      tester,
      find.descendant(of: section, matching: find.text('Retry')),
    );
    expect(transport.lists, hasLength(2));
    expect(find.text(_loadFailed), findsNothing);
    expect(find.byKey(_android), findsOneWidget);
    expect(transport.revokes, isEmpty);
  });
}
