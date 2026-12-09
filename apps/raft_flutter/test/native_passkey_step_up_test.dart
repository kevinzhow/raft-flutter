import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/second_factor_step_up.dart';
import 'package:raft_flutter/platform/oauth_broker.dart';
import 'package:raft_ui/raft_ui.dart';

import 'support/second_factor_server.dart';

const _start = '/auth/app-login/step-up/start';
const _complete = '/auth/app-login/step-up/complete';
const _revoke = '/me/sessions/other-device';
const _requestId = '1ad45146-c1b0-4abf-bacb-9e3c6adb420b';
final _code = 'c' * 43;

class _Client extends SecondFactorServerClient {
  late Completer<Map<String, Object?>> completed;
  String webOrigin = 'https://fixture.invalid';
  RaftApiException? startFailure;
  bool verified = false;

  @override
  Future<dynamic> request(
    String method,
    String path, {
    dynamic data,
    Map<String, dynamic>? query,
    bool authorized = true,
    bool retried = false,
    UploadCancellation? cancellation,
    void Function(int, int)? onSendProgress,
    Map<String, dynamic>? headers,
    bool acceptServerExit = false,
    Duration? receiveTimeout,
  }) async {
    calls.add((method: method, path: path, data: data));
    expect(authorized, isTrue);
    switch (path) {
      case _revoke:
        if (verified) return {};
        throw secondFactorRefusal(
          403,
          'second_factor_step_up_required',
          extra: {
            'methods': ['passkey'],
          },
        );
      case _start:
        if (startFailure case final failure?) throw failure;
        return {
          'requestId': _requestId,
          'stepUpUrl': '$webOrigin/login/app/verify?request=$_requestId',
        };
      case _complete:
        completed = Completer<Map<String, Object?>>();
        final reply = await completed.future;
        verified = reply['verified'] == true;
        return reply;
    }
    throw StateError('Unexpected test request: $path');
  }
}

void main() {
  const links = 'com.llfbandit.app_links/events';
  const launcher = MethodChannel('plugins.flutter.io/url_launcher');
  const codec = StandardMethodCodec();
  final android = TargetPlatformVariant.only(TargetPlatform.android);
  late _Client client;
  late List<String> opened;
  late bool accepts;
  late Object? outcome;

  setUp(() {
    client = _Client();
    opened = [];
    accepts = true;
    outcome = null;
  });

  tearDown(() async => client.dispose());

  Future<void> start(WidgetTester t) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel(links),
      (_) async => null,
    );
    messenger.setMockMethodCallHandler(launcher, (message) async {
      opened.add((message.arguments as Map)['url'] as String);
      return true;
    });
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              try {
                await withSecondFactorStepUp(
                  context,
                  client,
                  () => client.request(
                    'DELETE',
                    _revoke,
                    data: {'reason': 'lost_device'},
                  ),
                  reason: StepUpReason.signOutDevice,
                  accepts: () => accepts,
                );
                outcome = true;
              } catch (error) {
                outcome = error;
              }
            },
            child: const Text('Report lost device'),
          ),
        ),
      ),
    );
    await t.tap(find.text('Report lost device'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('step-up-use-earlier-passkey')));
    await t.pumpAndSettle();
  }

  Future<void> deliver(WidgetTester t, String address) async {
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          links,
          codec.encodeSuccessEnvelope(address),
          (_) {},
        );
    await t.pumpAndSettle();
  }

  testWidgets(
    'an earlier passkey result is exchanged before the lost-device retry',
    (t) async {
      await start(t);
      expect(opened, [
        'https://fixture.invalid/login/app/verify?request=$_requestId',
      ]);
      final body = client.to(_start).single.data as Map;
      expect(body['action'], 'session_revoke');
      expect(body['returnUri'], 'raft://login/callback');
      expect(body['clientId'], 'raft-app');
      expect(body['codeChallengeMethod'], 'S256');
      await deliver(
        t,
        'raft://oauth/callback?requestId=$_requestId&code=$_code',
      );
      await deliver(t, 'raft://login/callback?requestId=stale&code=$_code');
      await deliver(
        t,
        'raft://login/callback?requestId=$_requestId&code=$_code&code=$_code',
      );
      expect(client.to(_complete), isEmpty);
      await deliver(
        t,
        'raft://login/callback?requestId=$_requestId&code=$_code',
      );
      final exchange = client.to(_complete).single.data as Map;
      expect(exchange['returnUri'], body['returnUri']);
      expect(exchange['code'], _code);
      expect(
        oauthCodeChallenge(exchange['codeVerifier'] as String),
        body['codeChallenge'],
      );
      expect(client.to(_revoke), hasLength(1));
      client.completed.complete({'verified': true});
      await t.pumpAndSettle();
      expect(outcome, isTrue);
      expect(client.to(_revoke), hasLength(2));
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'browser cancel does not exchange or repeat the sensitive action',
    (t) async {
      await start(t);
      await deliver(
        t,
        'raft://login/callback?requestId=$_requestId&error=access_denied',
      );
      expect(
        find.byKey(const ValueKey('step-up-use-earlier-passkey')),
        findsOneWidget,
      );
      expect(client.to(_complete), isEmpty);
      expect(client.to(_revoke), hasLength(1));
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(outcome, isA<SecondFactorStepUpCancelled>());
    },
    variant: android,
  );

  testWidgets('a foreign start address is never opened', (t) async {
    client.webOrigin = 'https://foreign.invalid';
    await start(t);
    expect(opened, isEmpty);
    expect(client.to(_complete), isEmpty);
    expect(client.to(_revoke), hasLength(1));
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
  }, variant: android);

  testWidgets('browser refusal leaves space around its available actions', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
    client.startFailure = secondFactorRefusal(403, 'session_family_required');

    await start(t);

    final banner = t.getRect(find.byType(RaftBanner));
    final retry = t.getRect(
      find.byKey(const ValueKey('step-up-use-earlier-passkey')),
    );
    final signIn = t.getRect(
      find.byKey(const ValueKey('step-up-sign-in-again')),
    );
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    await t.pumpWidget(const SizedBox());
    expect(retry.top - banner.bottom, RaftSpace.x3);
    expect(signIn.top - retry.bottom, RaftSpace.x3);
    expect(opened, isEmpty);
    expect(client.to(_complete), isEmpty);
    expect(client.to(_revoke), hasLength(1));
    expect(outcome, isA<SecondFactorStepUpCancelled>());
  }, variant: android);

  testWidgets('an account selection change retires a browser return', (
    t,
  ) async {
    await start(t);
    accepts = false;
    await deliver(t, 'raft://login/callback?requestId=$_requestId&code=$_code');
    expect(client.to(_complete), isEmpty);
    expect(client.to(_revoke), hasLength(1));
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
  }, variant: android);
}
