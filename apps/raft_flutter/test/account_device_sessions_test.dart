import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/account_device_sessions.dart';
import 'package:raft_flutter/data/password_disconnect_preview.dart';

const _other = AccountDeviceSession(
  id: 'other/session',
  platform: 'ios',
  version: null,
  createdAt: '2026-12-01T01:00:00Z',
  lastActiveAt: '2026-12-02T01:00:00Z',
  current: false,
  lostDeviceReach: LostDeviceReach(computers: 1, agentKeys: 2),
);

class _Transport implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final answers = <Future<ResponseBody>>[];
  final signIns = <String>[];
  Completer<RequestOptions>? nextRequest;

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
    if (options.path == '/auth/login') {
      final id = signIns.removeAt(0);
      return json({
        'accessToken': 'fixture-access-$id',
        'refreshToken': 'fixture-refresh-$id',
        'user': {'id': id, 'email': '$id@fixture.invalid'},
      });
    }
    if (options.path.startsWith('/me/sessions') ||
        options.path == '/auth/refresh') {
      requests.add(options);
      nextRequest?.complete(options);
      nextRequest = null;
      if (answers.isNotEmpty) return answers.removeAt(0);
    }
    return json({}, 404);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late RaftClient client;
  late _Transport transport;

  setUp(() async {
    transport = _Transport()..signIns.add('owner');
    client = RaftClient(
      origin: 'https://fixture.invalid',
      sessionStore: MemorySessionStore(),
      transport: Dio()..httpClientAdapter = transport,
    );
    await client.login('owner@fixture.invalid', 'fixture');
    client.selectServer('active-workspace');
  });

  tearDown(() => client.dispose());

  test(
    'the account list preserves row order and counts leftover credentials',
    () async {
      transport.answers.add(
        Future.value(
          _Transport.json({
            'sessions': [
              {
                'id': 'current',
                'platform': 'android',
                'version': '1.24.0',
                'createdAt': _other.createdAt,
                'lastActiveAt': _other.lastActiveAt,
                'current': true,
                'lostDeviceReach': {'computers': -2, 'agentKeys': '4'},
              },
              {'id': 'missing-last-active', 'createdAt': _other.createdAt},
              {
                'id': _other.id,
                'platform': '  ',
                'createdAt': _other.createdAt,
                'lastActiveAt': _other.lastActiveAt,
                'lostDeviceReach': {'computers': 1.2, 'agentKeys': 2},
              },
            ],
            'othersLostDeviceReach': {'computers': 2, 'agentKeys': 3},
          }),
        ),
      );

      final result = await readAccountDeviceSessions(client);
      final request = transport.requests.single;
      expect((request.method, request.path), ('GET', '/me/sessions'));
      expect(request.headers['X-Server-Id'], isNull);
      expect(result.sessions.map((row) => row.id), ['current', _other.id]);
      expect(result.sessions.first.current, isTrue);
      expect(result.sessions.first.version, '1.24.0');
      expect(result.sessions.first.lostDeviceReach.hasEffects, isFalse);
      expect(result.sessions.last.platform, isNull);
      expect(result.sessions.last.current, isFalse);
      expect(result.sessions.last.lostDeviceReach.computers, 1);
      expect(result.sessions.last.lostDeviceReach.agentKeys, 2);
      expect(result.othersLostDeviceReach.computers, 2);
      expect(result.othersLostDeviceReach.agentKeys, 3);
    },
  );

  test(
    'every sign-out only sends its explicit account-scoped reason',
    () async {
      transport.answers.addAll([
        Future.value(_Transport.json({'cascade': 'none'})),
        Future.value(_Transport.json({'revoked': 2, 'cascade': 'pending'})),
      ]);
      final one = await signOutAccountDevices(
        client,
        const DeviceSignOutTarget.one(_other),
        DeviceSignOutReason.signOut,
      );
      final others = await signOutAccountDevices(
        client,
        const DeviceSignOutTarget.others(),
        DeviceSignOutReason.lostDevice,
      );
      expect(one.cascade, DeviceSignOutCascade.none);
      expect(one.revoked, isNull);
      expect(others.cascade, DeviceSignOutCascade.pending);
      expect(others.revoked, 2);
      expect(
        transport.requests.map((request) => (request.method, request.path)),
        [
          ('DELETE', '/me/sessions/other%2Fsession'),
          ('POST', '/me/sessions/revoke-others'),
        ],
      );
      expect(transport.requests.map((request) => request.data), [
        {'reason': 'sign_out'},
        {'reason': 'lost_device'},
      ]);
      expect(
        transport.requests.map((request) => request.headers['X-Server-Id']),
        everyElement(isNull),
      );
    },
  );

  test(
    'a refused write from an old sign-in is never refreshed or replayed',
    () async {
      final reply = Completer<ResponseBody>();
      final started = Completer<RequestOptions>();
      transport
        ..answers.add(reply.future)
        ..nextRequest = started;
      final operation = signOutAccountDevices(
        client,
        const DeviceSignOutTarget.one(_other),
        DeviceSignOutReason.lostDevice,
      );
      final rejected = expectLater(
        operation,
        throwsA(
          isA<RaftApiException>().having(
            (error) => error.staleScope,
            'stale scope',
            isTrue,
          ),
        ),
      );
      expect((await started.future).method, 'DELETE');

      transport.signIns.add('other');
      await client.login('other@fixture.invalid', 'fixture');
      reply.complete(_Transport.json({'error': 'Expired sign-in'}, 401));
      await rejected;
      expect(transport.requests, hasLength(1));
    },
  );

  test(
    'preview requests preserve the target and return safe fallbacks',
    () async {
      transport.answers.addAll([
        Future.value(
          _Transport.json({
            'computers': [
              {
                'kind': 'legacy_machine',
                'id': 'legacy',
                'name': 'A workstation',
                'serverId': 'office',
                'serverName': 'Office',
                'agentCount': 2,
              },
              {'id': 'incomplete'},
            ],
            'agentKeys': 4,
          }),
        ),
        Future.value(_Transport.json({}, 500)),
      ]);
      final preview = await readDeviceDisconnectPreview(
        client,
        const DeviceSignOutTarget.one(_other),
      );
      final fallback = await readDeviceDisconnectPreview(
        client,
        const DeviceSignOutTarget.others(),
      );
      expect(preview?.computers.single.kind, 'legacy_machine');
      expect(preview?.computers.single.serverId, 'office');
      expect(preview?.computers.single.agentCount, 2);
      expect(preview?.agentKeys, 4);
      expect(fallback, isNull);
      expect(transport.requests.map((request) => request.uri.queryParameters), [
        {'action': 'lost_device_one', 'familyId': _other.id},
        {'action': 'lost_device_others'},
      ]);
      expect(
        transport.requests.map((request) => request.headers['X-Server-Id']),
        everyElement(isNull),
      );
    },
  );
}
