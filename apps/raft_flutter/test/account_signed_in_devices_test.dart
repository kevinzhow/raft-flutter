import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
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
  late RaftClient client;
  final sessions = [
    _session('current', 'desktop_app', current: true),
    _session('android', 'android', reach: _androidReach),
    _session('web', 'browser'),
  ];
  final lists = <RequestOptions>[];
  final previews = <RequestOptions>[];
  final revokes = <RequestOptions>[];
  final proofSequence = <RequestOptions>[];
  final approvalCalls = <RequestOptions>[];
  String approvalServerName = 'Studio';
  String? approvalRefusal;
  List<Map<String, String>>? approvalServers;
  final approvalProofs = <RequestOptions>[];
  List<String> approvalMethods = const [];
  String? approvalProofError;
  Completer<ResponseBody>? pendingApproval;
  bool reportApprovalStatus = false;
  bool emptyApprovalChoices = false;
  int grantsIssued = 0;
  bool legacyApproval = false;
  var failNextList = false;
  var previewAvailable = true;
  var requireProof = false;
  var identityReads = 0;
  var failNextOrdinarySignOut = false;
  var passwordVerified = false;
  var secondFactorVerified = false;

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
      case ('POST', '/auth/logout'):
        return json({});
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
        final lostDevice = (options.data as Map)['reason'] == 'lost_device';
        if (!lostDevice && failNextOrdinarySignOut) {
          failNextOrdinarySignOut = false;
          return json({}, 503);
        }
        if (requireProof) {
          proofSequence.add(options);
          if (!passwordVerified) {
            return json({'code': 'reauth_required'}, 403);
          }
          if (lostDevice && !secondFactorVerified) {
            return json({
              'code': 'second_factor_step_up_required',
              'methods': ['totp'],
            }, 403);
          }
        }
        sessions.removeWhere((row) => row['id'] == 'android');
        return json({'cascade': lostDevice ? 'done' : 'none'});
      case ('GET', '/auth/identities') when requireProof:
        identityReads++;
        return json({'passwordConfigured': true, 'identities': []});
      case ('POST', '/auth/second-factor/reauth/password') when requireProof:
        proofSequence.add(options);
        passwordVerified = true;
        return json({});
      case ('POST', '/auth/second-factor/step-up')
          when approvalMethods.isNotEmpty:
        approvalProofs.add(options);
        if (approvalProofError case final error?) {
          if (error == 'second_factor_not_enabled') {
            approvalMethods = const [];
            return json({'code': error}, 409);
          }
          return json({'code': error}, 403);
        }
        secondFactorVerified = true;
        return json({'verified': true});
      case ('POST', '/auth/second-factor/step-up') when requireProof:
        proofSequence.add(options);
        secondFactorVerified = true;
        return json({});
      case ('GET', '/auth/second-factor/status'):
        return json({
          'enabled': reportApprovalStatus && approvalMethods.isNotEmpty,
          'sessionVerified': false,
          'methods': {
            'totp': approvalMethods.contains('totp'),
            'passkeys': approvalMethods.contains('passkey') ? 1 : 0,
          },
        });
      case ('POST', '/auth/device/describe'):
        approvalCalls.add(options);
        return json({
          'userCode': 'ABCD-EFGH',
          'clientName': 'CLI Client',
          'requestedAt': '2026-11-30T09:00:00.000Z',
          'requester': {'ip': null, 'location': 'Osaka'},
          'approvalTicket': 'fixture-ticket',
          if (approvalServers case final servers?)
            'grant': {
              'kind': 'computer_attach',
              'machineName': 'Workstation',
              'servers': servers,
            }
          else if (!legacyApproval)
            'grant': {
              'kind': 'agent_key',
              'machineName': 'Workstation',
              'requestedAgentId': 'not-for-approval',
              'agents': [
                if (!emptyApprovalChoices)
                  {
                    'id': 'approved-agent',
                    'name': 'Pilot',
                    'serverName': approvalServerName,
                  },
              ],
            },
        });
      case ('POST', '/auth/device/approve'):
        approvalCalls.add(options);
        final approved = (options.data as Map)['approve'] == true;
        if (approvalRefusal case final code? when approved) {
          return json({
            'code': code,
            'message': 'Choose where this is for: reload this page and type the code again.',
          }, 409);
        }
        if (approved &&
            (requireProof || approvalMethods.isNotEmpty) &&
            !secondFactorVerified) {
          return json({
            'code': 'second_factor_step_up_required',
            'methods': approvalMethods.isEmpty ? ['totp'] : approvalMethods,
          }, 403);
        }
        if (pendingApproval case final pending?) return pending.future;
        if (approved) grantsIssued++;
        return json({'ok': true, 'action': approved ? 'approved' : 'denied'});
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
    Locale locale = const Locale('en'),
    bool failNextList = false,
    bool previewAvailable = true,
    bool requireProof = false,
  }) async {
    final transport = _Transport()
      ..failNextList = failNextList
      ..previewAvailable = previewAvailable
      ..requireProof = requireProof;
    final client = (await tester.runAsync(() async {
      final client = RaftClient(
        origin: 'https://fixture.invalid',
        sessionStore: MemorySessionStore(),
        transport: Dio()..httpClientAdapter = transport,
      );
      await client.login('fixture@example.invalid', 'fixture');
      return client;
    }))!;
    transport.client = client;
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
        locale: locale,
        supportedLocales: [locale],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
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

  for (final (locale, account, origin, refusal, approved) in const [
    (
      Locale('en'),
      'Signed in as ',
      'From',
      "You can't give that agent a key. Choose another one.",
      'Return to the device or program where you started this request.',
    ),
    (
      Locale('zh'),
      '当前登录身份：',
      '来自',
      '你不能给这个 Agent 密钥。请选择其他 Agent。',
      '返回你发起此请求的设备或程序。',
    ),
    (
      Locale('ja'),
      'ログイン中のアカウント：',
      '接続元',
      'そのエージェントにはキーを発行できません。別のエージェントを選んでください。',
      'このリクエストを開始したデバイスやプログラムに戻ってください。',
    ),
  ]) {
    testWidgets(
      'device review keeps names literal and localizes approval (${locale.languageCode})',
      (tester) async {
        final transport = await mount(
          tester,
          size: const Size(390, 844),
          interaction: RaftInteraction.touchMode,
          locale: locale,
        );
        transport
          ..approvalServerName = 'Home'
          ..approvalRefusal = 'grant_selection_not_allowed';
        await tap(
          tester,
          find.byKey(const ValueKey('signed-in-devices-approve')),
        );
        await tester.enterText(
          find.byKey(const ValueKey('device-approval-code')),
          'ABCD-EFGH',
        );
        await tester.pumpAndSettle();
        await tap(tester, find.byKey(const ValueKey('device-approval-check')));

        expect(find.text('${account}fixture@example.invalid'), findsOneWidget);
        expect(find.text(origin), findsOneWidget);
        expect(find.text('Home'), findsOneWidget);
        final deny = find.byKey(const ValueKey('device-approval-deny'));
        final approve = find.byKey(const ValueKey('device-approval-confirm'));
        expect(
          tester.getRect(deny).center.dy,
          tester.getRect(approve).center.dy,
        );

        await tap(tester, find.text('Pilot'));
        await tap(tester, approve);
        expect(find.text(refusal).hitTestable(), findsOneWidget);
        expect(find.textContaining('reload this page'), findsNothing);
        expect(tester.widget<RaftButton>(approve).onPressed, isNull);

        transport.approvalRefusal = null;
        await tap(tester, find.text('Pilot'));
        await tap(tester, approve);
        expect(find.text(approved), findsOneWidget);
      },
    );
  }

  final approvalCode = find.byKey(const ValueKey('device-approval-code'));
  final approvalCheck = find.byKey(const ValueKey('device-approval-check'));
  final approvalConfirm = find.byKey(const ValueKey('device-approval-confirm'));
  final approvalDeny = find.byKey(const ValueKey('device-approval-deny'));

  Future<void> reviewDeviceCode(WidgetTester tester) async {
    await tap(tester, find.byKey(const ValueKey('signed-in-devices-approve')));
    await tester.enterText(approvalCode, 'ABCD-EFGH');
    await tester.pumpAndSettle();
    await tester.tap(approvalCheck);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
  }

  testWidgets(
    'scrolled phone approval reveals a refused server and can retry',
    (tester) async {
      final transport = await mount(
        tester,
        size: const Size(390, 844),
        interaction: RaftInteraction.touchMode,
        locale: const Locale('zh'),
      );
      transport
        ..approvalServers = [
          for (var i = 1; i <= 5; i++)
            {'id': 'server-$i', 'name': 'Server $i', 'slug': 'server-$i'},
        ]
        ..approvalRefusal = 'grant_selection_not_allowed';
      await reviewDeviceCode(tester);
      await tester.pumpAndSettle();

      final lastServer = find.text('Server 5');
      final scrollable = find
          .ancestor(of: lastServer, matching: find.byType(Scrollable))
          .first;
      await tester.drag(scrollable, const Offset(0, -420));
      await tester.pumpAndSettle();
      expect(
        tester.state<ScrollableState>(scrollable).position.pixels,
        greaterThan(0),
      );
      expect(lastServer.hitTestable(), findsOneWidget);
      await tester.tap(lastServer);
      await tester.pumpAndSettle();
      await tester.tap(approvalConfirm);
      await tester.pumpAndSettle();

      expect(transport.approvalCalls.last.data['serverId'], 'server-5');
      expect(transport.grantsIssued, 0);
      expect(
        find.text('你不能向这个服务器添加计算机。请选择其他服务器。').hitTestable(),
        findsOneWidget,
      );
      expect(tester.widget<RaftButton>(approvalConfirm).onPressed, isNull);

      transport.approvalRefusal = null;
      await tap(tester, find.text('Server 4'));
      await tap(tester, approvalConfirm);
      expect(transport.approvalCalls.last.data['serverId'], 'server-4');
      expect(transport.grantsIssued, 1);
      expect(find.text('返回你发起此请求的设备或程序。').hitTestable(), findsOneWidget);
    },
  );

  testWidgets(
    'device code with passkey-only proof can be reviewed and denied without granting access',
    (tester) async {
      final transport = await mount(
        tester,
        size: const Size(1280, 944),
        interaction: RaftInteraction.pointerMode,
      );
      transport
        ..approvalMethods = ['passkey']
        ..reportApprovalStatus = true;
      await reviewDeviceCode(tester);
      expect(transport.approvalCalls.single.path, '/auth/device/describe');
      expect(find.text("Verify it's you"), findsNothing);
      expect(transport.approvalProofs, isEmpty);

      await tap(tester, find.text('Pilot'));
      await tap(tester, approvalConfirm);
      final refused = transport.approvalCalls.last;
      _expectAccountRequest(refused, 'POST', '/auth/device/approve');
      expect(refused.data, {
        'userCode': 'ABCD-EFGH',
        'approve': true,
        'approvalTicket': 'fixture-ticket',
        'agentId': 'approved-agent',
      });
      expect(find.text("Verify it's you"), findsOneWidget);
      expect(find.byKey(const ValueKey('step-up-null')), findsOneWidget);
      expect(transport.grantsIssued, 0);
      expect(transport.approvalProofs, isEmpty);

      await tap(
        tester,
        find.descendant(
          of: find.byKey(const ValueKey('step-up-null')),
          matching: find.text('Cancel'),
        ),
      );
      await tap(tester, approvalDeny);
      final denied = transport.approvalCalls.last;
      _expectAccountRequest(denied, 'POST', '/auth/device/approve');
      expect(denied.data, {'userCode': 'ABCD-EFGH', 'approve': false});
      expect(transport.approvalCalls, hasLength(3));
      expect(transport.grantsIssued, 0);
      expect(find.text('Device login denied'), findsOneWidget);
    },
  );

  for (final proofError in [
    'session_family_required',
    'second_factor_not_enabled',
  ]) {
    testWidgets('device code approval handles $proofError', (tester) async {
      final transport = await mount(
        tester,
        size: const Size(1280, 944),
        interaction: RaftInteraction.pointerMode,
      );
      transport
        ..approvalMethods = ['totp']
        ..approvalProofError = proofError;
      await reviewDeviceCode(tester);
      expect(find.text("Verify it's you"), findsNothing);
      await tap(tester, find.text('Pilot'));
      await tap(tester, approvalConfirm);
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('step-up-totp')),
          matching: find.byType(EditableText),
        ),
        '123456',
      );
      await tap(tester, find.text('Verify'));
      final proof = transport.approvalProofs.single;
      _expectAccountRequest(proof, 'POST', '/auth/second-factor/step-up');
      expect(proof.data, {'code': '123456'});
      if (proofError == 'session_family_required') {
        final signInAgain = find.byKey(const ValueKey('step-up-sign-in-again'));
        expect(signInAgain, findsOneWidget);
        expect(transport.client.user, isNotNull);
        await tap(tester, signInAgain);
        expect(transport.client.user, isNull);
        expect(transport.client.lastEndReason, SessionEndReason.userRequested);
        expect(transport.grantsIssued, 0);
        expect(transport.approvalCalls, hasLength(2));
      } else {
        expect(transport.grantsIssued, 1);
        expect(transport.approvalCalls, hasLength(3));
        expect(
          transport.approvalCalls.last.data,
          transport.approvalCalls[1].data,
        );
        expect(find.text('Key approved'), findsOneWidget);
      }
    });
  }

  testWidgets(
    'device code grant without choices can still be denied and retried after a transient failure',
    (tester) async {
      final transport = await mount(
        tester,
        size: const Size(1280, 944),
        interaction: RaftInteraction.pointerMode,
      );
      transport.emptyApprovalChoices = true;
      await reviewDeviceCode(tester);
      expect(approvalConfirm, findsNothing);
      await tester.pumpAndSettle();
      await tester.ensureVisible(approvalDeny);
      await tester.pumpAndSettle();
      expect(approvalDeny.hitTestable(), findsOneWidget);
      final pending = transport.pendingApproval = Completer<ResponseBody>();
      try {
        await tester.tap(approvalDeny);
        await tester.pump();
        expect(tester.widget<RaftButton>(approvalDeny).busy, isTrue);
        expect(find.text('Denying…'), findsOneWidget);
        for (
          var frame = 0;
          frame < 10 && transport.approvalCalls.length < 2;
          frame++
        ) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(transport.approvalCalls, hasLength(2));
        expect(transport.approvalCalls.last.data, {
          'userCode': 'ABCD-EFGH',
          'approve': false,
        });
      } finally {
        transport.pendingApproval = null;
        pending.complete(_Transport.json({}, 503));
        await tester.pumpAndSettle();
      }

      final field = find.descendant(
        of: approvalCode,
        matching: find.byType(EditableText),
      );
      expect(tester.widget<EditableText>(field).controller.text, 'ABCD-EFGH');
      await tap(tester, approvalCheck);
      await tap(tester, approvalDeny);
      expect(find.text('Device login denied'), findsOneWidget);
      expect(transport.grantsIssued, 0);
    },
  );

  testWidgets(
    'device code approval reviews the grant and preserves the choice through verification',
    (tester) async {
      final transport = await mount(
        tester,
        size: const Size(1280, 944),
        interaction: RaftInteraction.pointerMode,
        requireProof: true,
      );
      final entry = find.byKey(const ValueKey('signed-in-devices-approve'));
      final code = find.byKey(const ValueKey('device-approval-code'));
      final check = find.byKey(const ValueKey('device-approval-check'));
      final approve = find.byKey(const ValueKey('device-approval-confirm'));
      await tap(tester, entry);
      await tester.enterText(
        code,
        'https://fixture.invalid/login/device?user_code=ABCD-EFGH',
      );
      await tester.pumpAndSettle();
      expect(tester.widget<RaftButton>(check).onPressed, isNull);
      expect(transport.approvalCalls, isEmpty);

      await tester.enterText(code, ' abcd-efgh ');
      await tester.pumpAndSettle();
      await tap(tester, check);
      final describe = transport.approvalCalls.single;
      _expectAccountRequest(describe, 'POST', '/auth/device/describe');
      expect(describe.data, {'userCode': 'ABCD-EFGH'});
      expect(find.text('Pilot'), findsOneWidget);
      expect(find.text('Osaka'), findsOneWidget);
      expect(tester.widget<RaftButton>(approve).onPressed, isNull);

      await tap(tester, find.text('Pilot'));
      await tap(tester, approve);
      expect(find.text("Verify it's you"), findsOneWidget);
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('step-up-totp')),
          matching: find.byType(EditableText),
        ),
        '123456',
      );
      await tap(tester, find.text('Verify'));
      expect(transport.approvalCalls, hasLength(3));
      for (final request in transport.approvalCalls.skip(1)) {
        _expectAccountRequest(request, 'POST', '/auth/device/approve');
        expect(request.data, {
          'userCode': 'ABCD-EFGH',
          'approve': true,
          'approvalTicket': 'fixture-ticket',
          'agentId': 'approved-agent',
        });
      }
      expect(transport.secondFactorVerified, isTrue);
      expect(find.text('Key approved'), findsOneWidget);
    },
  );

  testWidgets('device code can be rejected without giving a session', (
    tester,
  ) async {
    final transport = await mount(
      tester,
      size: const Size(856, 944),
      interaction: RaftInteraction.touchMode,
    );
    transport.legacyApproval = true;
    await tap(tester, find.byKey(const ValueKey('signed-in-devices-approve')));
    await tester.enterText(
      find.byKey(const ValueKey('device-approval-code')),
      'ABCD-EFGH',
    );
    await tester.pumpAndSettle();
    await tap(tester, find.byKey(const ValueKey('device-approval-check')));
    await tap(tester, find.byKey(const ValueKey('device-approval-deny')));
    expect(transport.approvalCalls.last.data, {
      'userCode': 'ABCD-EFGH',
      'approve': false,
    });
    expect(find.text('Device login denied'), findsOneWidget);
  });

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
    expect(find.textContaining('Active now'), findsNothing);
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
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(find.byKey(_dialog), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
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

  final totp = find.byKey(const ValueKey('step-up-totp'));
  final password = find.byKey(const ValueKey('second-factor-field-password'));
  final confirm = find.byKey(_confirm);

  Future<void> settleProof(WidgetTester tester) async {
    // The original confirmation keeps its busy spinner while proof is open.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> cancelSecondFactorAfterPassword(
    WidgetTester tester,
    _Transport transport,
  ) async {
    await tap(tester, find.byKey(_android));
    await tap(tester, find.text('I no longer have it'));
    expect(confirm.hitTestable(), findsOneWidget);
    await tester.tap(confirm);
    await settleProof(tester);
    expect(password, findsOneWidget);
    expect(totp, findsNothing);
    expect(transport.revokes, hasLength(1));

    await tester.enterText(
      find.descendant(of: password, matching: find.byType(EditableText)),
      'fixture-password',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('second-factor-step-commit')));
    await settleProof(tester);
    expect(totp, findsOneWidget);
    await tester.tap(find.descendant(of: totp, matching: find.text('Cancel')));
    await tester.pumpAndSettle();
  }

  testWidgets('lost-device sign-out keeps its reason through both proofs', (
    tester,
  ) async {
    final transport = await mount(
      tester,
      size: const Size(390, 844),
      interaction: RaftInteraction.touchMode,
      requireProof: true,
    );
    await cancelSecondFactorAfterPassword(tester, transport);
    expect(totp, findsNothing);
    expect(find.text('Sign out and disconnect'), findsOneWidget);
    expect(transport.revokes, hasLength(2));
    expect(transport.sessions.any((row) => row['id'] == 'android'), isTrue);
    expect(transport.lists, hasLength(1));

    await tester.tap(confirm);
    await settleProof(tester);
    await tester.enterText(
      find.descendant(of: totp, matching: find.byType(EditableText)),
      '123 456',
    );
    await tester.pump();
    await tester.tap(find.descendant(of: totp, matching: find.text('Verify')));
    await tester.pumpAndSettle();

    expect(transport.proofSequence.map((request) => request.path), [
      '/me/sessions/android',
      '/auth/second-factor/reauth/password',
      '/me/sessions/android',
      '/me/sessions/android',
      '/auth/second-factor/step-up',
      '/me/sessions/android',
    ]);
    expect(transport.proofSequence[1].data, {'password': 'fixture-password'});
    expect(transport.proofSequence[4].data, {'code': '123456'});
    expect(transport.revokes.map((request) => request.data), [
      for (var i = 0; i < 4; i++) {'reason': 'lost_device'},
    ]);
    expect(transport.lists, hasLength(2));
    expect(find.byKey(_android), findsNothing);
    expect(find.text('This device'), findsOneWidget);
  });

  testWidgets('password-only sign-out reuses proof and can retry', (
    tester,
  ) async {
    final transport = await mount(
      tester,
      size: const Size(390, 844),
      interaction: RaftInteraction.touchMode,
      requireProof: true,
    );
    await cancelSecondFactorAfterPassword(tester, transport);
    final fallback = find.text('Sign it out now with your password');
    final identityReads = transport.identityReads;
    transport.failNextOrdinarySignOut = true;

    await tester.ensureVisible(fallback);
    await tester.pumpAndSettle();
    await tester.tap(fallback);
    await settleProof(tester);
    expect(transport.revokes.last.data, {'reason': 'sign_out'});
    expect(transport.identityReads, identityReads);
    expect(password, findsNothing);
    expect(totp, findsNothing);
    expect(
      find.descendant(
        of: find.byKey(_dialog),
        matching: find.byType(RaftBanner),
      ),
      findsOneWidget,
    );
    expect(fallback, findsOneWidget);
    expect(transport.lists, hasLength(1));

    await tap(tester, fallback);
    expect(transport.revokes.map((request) => request.data), [
      {'reason': 'lost_device'},
      {'reason': 'lost_device'},
      {'reason': 'sign_out'},
      {'reason': 'sign_out'},
    ]);
    expect(transport.identityReads, identityReads);
    expect(transport.lists, hasLength(2));
    expect(find.byKey(_dialog), findsNothing);
    expect(find.byKey(_android), findsNothing);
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
      find.byKey(const ValueKey('signed-in-devices-approve')),
      findsOneWidget,
    );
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
