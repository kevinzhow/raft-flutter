// Web v1.24.0 features/settings/account/AccountSection.tsx:537: the open
// Change password form says, in an info banner after the fields, that a new
// password signs you out everywhere and stops device-login credentials
// (`settings.account.deviceLoginNotice`).
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/account_password_editor.dart';
import 'package:raft_ui/raft_ui.dart';

const _en =
    "Changing your password signs you out everywhere. Computers and agent credentials set up through a device login (Raft Computer, the raft CLI) stop working too, so you'll need to log in on them again.";
const _zh =
    '修改密码会让你在所有设备上退出登录。通过设备登录（Raft Computer、raft CLI）设置的电脑连接和 Agent 凭证也会失效，需要在这些地方重新登录。';
const _notice = ValueKey('account-password-device-login-notice');
const _toggle = ValueKey('account-change-password');
const _everywhere = 'Changing your password signs you out everywhere.';

class _Transport implements HttpClientAdapter {
  final previews = <RequestOptions>[];
  final answers = <Future<ResponseBody>>[];
  final patches = <RequestOptions>[];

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
          'user': {'id': 'owner', 'email': 'fixture@example.invalid'},
        });
      case ('GET', '/me/sessions/disconnect-preview'):
        previews.add(options);
        return answers.isEmpty ? json({}, 500) : await answers.removeAt(0);
      case ('PATCH', '/auth/me'):
        patches.add(options);
        return json({'id': 'owner'});
      default:
        return json({}, 404);
    }
  }

  @override
  void close({bool force = false}) {}
}

Map<String, Object?> _preview(String name) => {
  'computers': [
    {
      'kind': 'computer',
      'id': 'computer-session',
      'name': name,
      'serverId': 'studio',
      'serverName': 'Studio',
      'agentCount': 3,
    },
    {
      'kind': 'legacy_machine',
      'id': 'computer-legacy',
      'name': 'Legacy station',
      'serverId': 'office',
      'serverName': 'Office',
      'agentCount': 1,
    },
    {'id': 'invalid-row', 'name': 'Broken row'},
  ],
  'agentKeys': 2,
};

const _empty = {'computers': <Object>[], 'agentKeys': 4};

void main() {
  late _Transport transport;
  late RaftClient client;
  late WorkspaceController w;
  setUp(() async {
    transport = _Transport();
    client = RaftClient(
      origin: 'https://fixture.invalid',
      sessionStore: MemorySessionStore(),
      transport: Dio()..httpClientAdapter = transport,
    );
    await client.login('fixture@example.invalid', 'fixture');
    client.selectServer('active-workspace');
    w = WorkspaceController(client);
  });
  tearDown(() async {
    w.dispose();
    await client.dispose();
  });

  Future<void> mount(WidgetTester t, {bool zh = false}) async {
    await t.pumpWidget(
      MaterialApp(
        locale: zh ? const Locale('zh') : null,
        supportedLocales: zh ? const [Locale('zh')] : const [Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: raftTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: AccountPasswordEditor(controller: w),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> toggle(WidgetTester t) async {
    await t.tap(find.byKey(_toggle));
    await t.pumpAndSettle();
  }

  testWidgets('signed-in preview is account scoped and names computers', (
    t,
  ) async {
    final reply = Completer<ResponseBody>();
    transport.answers.add(reply.future);
    await mount(t);
    expect(transport.previews, isEmpty);

    await toggle(t);
    expect(transport.previews, hasLength(1));
    final request = transport.previews.single;
    expect(request.uri.path, '/api/me/sessions/disconnect-preview');
    expect(request.uri.queryParameters, {'action': 'password_change'});
    expect(request.headers['X-Server-Id'], isNull);
    expect(find.text(_en), findsOneWidget);

    reply.complete(_Transport.json(_preview('Studio workstation')));
    await t.pumpAndSettle();
    expect(find.text(_everywhere), findsOneWidget);
    expect(find.text('Studio workstation'), findsOneWidget);
    expect(find.text('Studio · 3 agents stop'), findsOneWidget);
    expect(find.text('Legacy station'), findsOneWidget);
    expect(find.text('Office · 1 agent stops'), findsOneWidget);
    expect(find.text('Broken row'), findsNothing);
  });

  testWidgets('closed and former-account previews cannot fill a new form', (
    t,
  ) async {
    final closed = Completer<ResponseBody>();
    final formerAccount = Completer<ResponseBody>();
    transport.answers.addAll([
      closed.future,
      formerAccount.future,
      Future.value(_Transport.json(_empty)),
    ]);
    await mount(t);
    await toggle(t);
    await toggle(t);
    await toggle(t);
    expect(transport.previews, hasLength(2));
    closed.complete(_Transport.json(_preview('Closed form computer')));
    await t.pumpAndSettle();
    expect(find.text('Closed form computer'), findsNothing);
    expect(find.text(_en), findsOneWidget);

    client.user = RaftRecord({'id': 'next'});
    w.notifyListeners();
    await t.pumpAndSettle();
    expect(find.byKey(_notice), findsNothing);
    await toggle(t);
    expect(transport.previews, hasLength(3));
    expect(find.text(_everywhere), findsOneWidget);
    formerAccount.complete(
      _Transport.json(_preview('Former account computer')),
    );
    await t.pumpAndSettle();
    expect(find.text('Former account computer'), findsNothing);
    expect(find.text(_everywhere), findsOneWidget);
    expect(find.text('This will disconnect:'), findsNothing);
  });

  testWidgets('password success rereads the preview with failure fallback', (
    t,
  ) async {
    transport.answers.addAll([
      Future.value(_Transport.json(_preview('Studio workstation'))),
      Future.value(_Transport.json({}, 500)),
    ]);
    await mount(t);
    await toggle(t);
    expect(find.text('Studio workstation'), findsOneWidget);

    for (final (key, value) in [
      ('account-current-password', 'fixture-current'),
      ('account-new-password', 'fixture-updated'),
      ('account-confirm-password', 'fixture-updated'),
    ]) {
      await t.enterText(find.byKey(ValueKey(key)), value);
    }
    final submit = find.byKey(const ValueKey('account-password-submit'));
    await t.ensureVisible(submit);
    await t.tap(submit);
    await t.pumpAndSettle();
    expect(transport.patches, hasLength(1));
    expect(transport.previews, hasLength(2));
    expect(find.text('Studio workstation'), findsNothing);
    expect(find.text(_en), findsOneWidget);
  });

  testWidgets('the open form shows the notice after the fields, before the '
      'button; the closed row does not', (t) async {
    await mount(t);
    expect(find.byKey(_notice), findsNothing);
    await t.tap(find.byKey(const ValueKey('account-change-password')));
    await t.pumpAndSettle();
    final notice = find.byKey(_notice);
    expect(notice, findsOneWidget);
    expect(
      find.descendant(of: notice, matching: find.text(_en)),
      findsOneWidget,
    );
    expect(t.widget<RaftBanner>(notice).status, RaftBannerRecipeStatus.info);
    final confirm = t.getRect(
      find.byKey(const ValueKey('account-confirm-password')),
    );
    final submit = t.getRect(
      find.byKey(const ValueKey('account-password-submit')),
    );
    expect(t.getRect(notice).top, greaterThan(confirm.bottom));
    expect(t.getRect(notice).bottom, lessThan(submit.top));
  });

  testWidgets('it reads in Chinese with the Web zh-cn text', (t) async {
    await mount(t, zh: true);
    await t.tap(find.byKey(const ValueKey('account-change-password')));
    await t.pumpAndSettle();
    expect(find.text(_zh), findsOneWidget);
  });
}
