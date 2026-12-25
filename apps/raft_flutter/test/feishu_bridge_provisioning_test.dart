import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/feishu_bridge_provisioning.dart';
import 'package:raft_flutter/data/feishu_bridge_setup.dart';

const _reg = '00000000-0000-4000-8000-000000000001';
const _binding = '00000000-0000-4000-8000-000000000002';
const _channel = '00000000-0000-4000-8000-000000000003';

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
        ]
      : const [],
};

Map<String, dynamic> _pair({
  String state = 'active',
  String? stateReason,
  int epoch = 3,
}) => {
  'bindingId': _binding,
  'bindingEpoch': epoch,
  'raftChannelId': _channel,
  'feishuChatId': 'oc_abc',
  'state': state,
  'stateReason': stateReason,
};

Map<String, dynamic> _provisioning({
  bool manager = true,
  bool connected = true,
  String? callbackVerifiedAt = '2026-12-24T00:00:00Z',
  String installState = 'active',
  List<Map<String, dynamic>>? pairs,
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
  'pairs': pairs ?? [_pair()],
  if (outboundReady) 'outboundReady': true,
};

Map<String, dynamic> _delivery({String kind = 'failed'}) => {
  'deliveryId': '00000000-0000-4000-8000-000000000010',
  'bindingId': _binding,
  'bindingEpoch': 3,
  'raftChannelId': _channel,
  'kind': kind,
  'since': '2026-12-24T00:00:00Z',
  'providerAttempts': 4,
  'leaseGeneration': 2,
  'reason': 'feishu_timeout',
  'retryRequested': false,
  'skipRequested': false,
};

Future<(FeishuBridgeProvisioningApi, _Adapter)> _api(
  (int, Object?) Function(RequestOptions options) handler,
) async {
  final adapter = _Adapter(handler);
  final client = RaftClient(
    origin: 'https://raft.example.invalid',
    transport: Dio()..httpClientAdapter = adapter,
    sessionStore: MemorySessionStore(),
  );
  addTearDown(client.dispose);
  return (FeishuBridgeProvisioningApi(client), adapter);
}

void main() {
  test('the provisioning response parses a manager connection and pairs', () {
    final response = FeishuBridgeProvisioningResponse.parse(
      _provisioning(),
      'feishuBridge',
    );
    expect(response.viewer, 'manager');
    expect(response.outboundReady, isTrue);
    final connection = response.connection!;
    expect(connection.registrationId, _reg);
    expect(connection.appId, 'cli_a1b2c3');
    expect(connection.tenantName, 'Acme');
    expect(connection.installState, 'active');
    expect(connection.connectionEpoch, 2);
    expect(connection.callbackUrl, 'https://raft.example/api/feishu');
    expect(connection.callbackVerifiedAt, '2026-12-24T00:00:00Z');
    expect(connection.credentials.map((c) => c.purpose), [
      'feishu_app_secret',
      'feishu_encrypt_key',
    ]);
    expect(connection.credentials.last.awaitingVerification, isTrue);
    expect(connection.ref, (registrationId: _reg, connectionEpoch: 2));
    final pair = response.pairs.single;
    expect(pair.bindingId, _binding);
    expect(pair.bindingEpoch, 3);
    expect(pair.raftChannelId, _channel);
    expect(pair.feishuChatId, 'oc_abc');
    expect(pair.state, 'active');
    expect(response.connection!.appId, startsWith('cli_'));
  });

  test('a member view has no credentials or callback, and absent '
      'outboundReady reads false', () {
    final response = FeishuBridgeProvisioningResponse.parse(
      _provisioning(manager: false, outboundReady: false),
      'feishuBridge',
    );
    expect(response.viewer, 'member');
    expect(response.outboundReady, isFalse);
    expect(response.connection!.credentials, isEmpty);
    expect(response.connection!.callbackUrl, isNull);
    final none = FeishuBridgeProvisioningResponse.parse(
      _provisioning(connected: false, pairs: const []),
      'feishuBridge',
    );
    expect(none.connection, isNull);
    expect(none.pairs, isEmpty);
  });

  test('malformed provisioning answers fail closed', () {
    expect(
      () => FeishuBridgeProvisioningResponse.parse({
        ..._provisioning(),
        'protocolVersion': 2,
      }, 'feishuBridge'),
      throwsFormatException,
    );
    expect(
      () => FeishuBridgeProvisioningResponse.parse({
        ..._provisioning(),
        'viewer': 'guest',
      }, 'feishuBridge'),
      throwsFormatException,
    );
    expect(
      () => FeishuBridgeProvisioningResponse.parse({
        ..._provisioning(),
        'pairs': [
          {..._pair(), 'state': 'closing'},
        ],
      }, 'feishuBridge'),
      throwsFormatException,
    );
    expect(
      () => FeishuBridgeProvisioningResponse.parse(<String, dynamic>{}, 'x'),
      throwsFormatException,
    );
  });

  test('chats, outbound notes, pair checks and deliveries parse', () {
    final chats = FeishuBridgeChats.parse({
      'chats': [
        {'chatId': 'oc_1', 'name': 'Design', 'paired': true},
        {'chatId': 'oc_2', 'name': null, 'paired': false},
      ],
      'future': true,
    }, 'chats');
    expect(chats.chats.map((c) => c.chatId), ['oc_1', 'oc_2']);
    expect(chats.chats.last.name, isNull);
    expect(chats.chats.first.paired, isTrue);

    final notes = FeishuBridgeOutboundNotes.parse({
      'missingScopes': ['im:resource', 'im:chat:readonly'],
      'unsentFiles': [
        {
          'deliveryId': '00000000-0000-4000-8000-000000000011',
          'raftChannelId': _channel,
          'files': 3,
          'since': '2026-12-24T00:00:00Z',
        },
        {
          'deliveryId': '00000000-0000-4000-8000-000000000012',
          'raftChannelId': _channel,
          'files': 1,
          'since': '2026-12-24T00:00:00Z',
        },
      ],
    }, 'notes');
    expect(notes.missingScopes, ['im:resource', 'im:chat:readonly']);
    expect(notes.unsentFileCount, 4);

    final check = FeishuBridgePairCheckResponse.parse({
      'provisioning': _provisioning(),
      'results': [
        {'bindingId': _binding, 'result': 'external'},
      ],
    }, 'check');
    expect(check.provisioning.viewer, 'manager');
    expect(check.results.single.result, 'external');

    final deliveries = FeishuBridgeDeliveries.parse({
      'deliveries': [_delivery()],
      'nextAfter': 'cursor-2',
    }, 'deliveries');
    final issue = deliveries.deliveries.single;
    expect(issue.kind, 'failed');
    expect(issue.providerAttempts, 4);
    expect(issue.leaseGeneration, 2);
    expect(issue.reason, 'feishu_timeout');
    expect(deliveries.nextAfter, 'cursor-2');
    final empty = FeishuBridgeDeliveries.parse({
      'deliveries': const [],
      'nextAfter': null,
    }, 'deliveries');
    expect(empty.deliveries, isEmpty);
    expect(empty.nextAfter, isNull);
  });

  test('every provisioning call names its route and body', () async {
    final (api, adapter) = await _api((options) {
      if (options.path.endsWith('/channel-pairs/preflight') ||
          options.path.endsWith('/channel-pairs/enable')) {
        return (
          200,
          {
            'provisioning': _provisioning(),
            'results': [
              {'bindingId': _binding, 'result': 'passed'},
            ],
          },
        );
      }
      if (options.path.endsWith('/chats')) {
        return (
          200,
          {
            'chats': [
              {'chatId': 'oc_1', 'name': 'Design', 'paired': false},
            ],
          },
        );
      }
      if (options.path.endsWith('/outbound-notes')) {
        return (200, {'missingScopes': const [], 'unsentFiles': const []});
      }
      if (options.path.contains('/deliveries/')) return (200, null);
      if (options.path.contains('/deliveries')) {
        return (
          200,
          {
            'deliveries': [_delivery()],
            'nextAfter': null,
          },
        );
      }
      return (200, _provisioning());
    });
    const ref = (registrationId: _reg, connectionEpoch: 2);
    const pair = (bindingId: _binding, bindingEpoch: 3);

    await api.load();
    expect(adapter.requests.last.$1, 'GET');
    expect(adapter.requests.last.$2, FeishuBridgeProvisioningApi.path);

    await api.connect(
      appId: 'cli_a1b2c3',
      appSecret: 's',
      encryptKey: 'e',
      verificationToken: 'v',
    );
    expect(adapter.requests.last.$1, 'POST');
    expect(
      adapter.requests.last.$2,
      '${FeishuBridgeProvisioningApi.path}/credentials',
    );
    expect(adapter.requests.last.$3, {
      'appId': 'cli_a1b2c3',
      'appSecret': 's',
      'encryptKey': 'e',
      'verificationToken': 'v',
    });

    await api.replaceCredentials(
      ref,
      const FeishuBridgeCredentialReplacement(appSecret: 'new-secret'),
    );
    expect(adapter.requests.last.$1, 'PUT');
    // An empty field keeps the stored value: only the filled one is sent.
    expect(adapter.requests.last.$3, {
      'expectedRegistrationId': _reg,
      'expectedConnectionEpoch': 2,
      'appSecret': 'new-secret',
    });

    await api.disconnect(ref);
    expect(adapter.requests.last.$1, 'POST');
    expect(
      adapter.requests.last.$2,
      '${FeishuBridgeProvisioningApi.path}/disconnect',
    );
    expect(adapter.requests.last.$3, {
      'expectedRegistrationId': _reg,
      'expectedConnectionEpoch': 2,
    });

    await api.listChats();
    expect(adapter.requests.last.$1, 'GET');
    expect(
      adapter.requests.last.$2,
      '${FeishuBridgeProvisioningApi.path}/chats',
    );

    final notes = await api.outboundNotes();
    expect(
      adapter.requests.last.$2,
      '${FeishuBridgeProvisioningApi.path}/outbound-notes',
    );
    expect(adapter.requests.last.$4, {'readScope': '1', 'membersScope': '1'});
    expect(notes.unsentFileCount, 0);

    await api.pair(raftChannelId: _channel, feishuChatId: 'oc_abc');
    expect(adapter.requests.last.$1, 'PUT');
    expect(
      adapter.requests.last.$2,
      '${FeishuBridgeProvisioningApi.path}/channel-pairs',
    );
    expect(adapter.requests.last.$3, {
      'raftChannelId': _channel,
      'feishuChatId': 'oc_abc',
    });

    await api.changePair('unpair', pair);
    expect(adapter.requests.last.$1, 'DELETE');
    expect(adapter.requests.last.$3, {
      'bindingId': _binding,
      'expectedBindingEpoch': 3,
    });

    await api.changePair('resume', pair);
    expect(adapter.requests.last.$1, 'POST');
    expect(
      adapter.requests.last.$2,
      '${FeishuBridgeProvisioningApi.path}/channel-pairs/resume',
    );
    expect(adapter.requests.last.$3, {
      'bindingId': _binding,
      'expectedBindingEpoch': 3,
    });

    await api.preflight(ref, [pair]);
    expect(
      adapter.requests.last.$2,
      '${FeishuBridgeProvisioningApi.path}/channel-pairs/preflight',
    );
    expect(adapter.requests.last.$3, {
      'expectedRegistrationId': _reg,
      'expectedConnectionEpoch': 2,
      'pairs': [
        {'bindingId': _binding, 'expectedBindingEpoch': 3},
      ],
    });
    expect(
      (adapter.requests.last.$3! as Map).containsKey(
        'groupMsgApprovalConfirmed',
      ),
      isFalse,
    );

    await api.enable(ref, [pair]);
    expect(
      adapter.requests.last.$2,
      '${FeishuBridgeProvisioningApi.path}/channel-pairs/enable',
    );
    expect(
      (adapter.requests.last.$3! as Map)['groupMsgApprovalConfirmed'],
      isTrue,
    );

    final page = await api.listDeliveries(null);
    expect(adapter.requests.last.$1, 'GET');
    expect(
      adapter.requests.last.$2,
      '${FeishuBridgeProvisioningApi.path}/deliveries',
    );
    expect(page.deliveries.single.kind, 'failed');
    await api.listDeliveries('cursor-2');
    expect(
      adapter.requests.last.$2,
      '${FeishuBridgeProvisioningApi.path}/deliveries?after=cursor-2',
    );

    await api.decideDelivery('retry', page.deliveries.single);
    expect(adapter.requests.last.$1, 'POST');
    expect(
      adapter.requests.last.$2,
      '${FeishuBridgeProvisioningApi.path}/deliveries/retry',
    );
    expect(adapter.requests.last.$3, {
      'deliveryId': '00000000-0000-4000-8000-000000000010',
      'bindingId': _binding,
      'bindingEpoch': 3,
      'expectedProviderAttempts': 4,
      'expectedKind': 'failed',
      'expectedLeaseGeneration': 2,
      'duplicateRiskAcknowledged': true,
    });

    await api.decideDelivery('skip', page.deliveries.single);
    expect(
      adapter.requests.last.$2,
      '${FeishuBridgeProvisioningApi.path}/deliveries/skip',
    );
    expect(adapter.requests.last.$3, {
      'deliveryId': '00000000-0000-4000-8000-000000000010',
      'bindingId': _binding,
      'bindingEpoch': 3,
      'expectedProviderAttempts': 4,
      'expectedKind': 'failed',
      'expectedLeaseGeneration': 2,
      'dataLossAcknowledged': true,
    });
  });

  test('refusal codes map to situations and Raft sentences', () {
    RaftApiException error(String code, {int status = 409, Duration? retry}) =>
        RaftApiException.response(
          'refused',
          status: status,
          body: {'error': 'refused', 'code': code},
          retryAfter: retry,
        );
    expect(
      feishuBridgeRefusalCode(error('feishu_state_changed')),
      'feishu_state_changed',
    );
    expect(isFeishuBridgeStaleForm(error('feishu_state_changed')), isTrue);
    expect(isFeishuBridgeStaleForm(error('feishu_not_connected')), isTrue);
    expect(
      isFeishuBridgeStaleForm(error('feishu_chat_already_paired')),
      isFalse,
    );
    expect(
      isFeishuBridgeAuthorityRefused(error('feishu_bridge_not_authorized')),
      isTrue,
    );
    expect(
      isFeishuBridgeAuthorityRefused(error('feishu_state_changed')),
      isFalse,
    );
    expect(
      isFeishuBridgeAccessRefused(error('feishu_bridge_not_authorized')),
      isTrue,
    );
    expect(isFeishuBridgeAccessRefused(error('not_server_member')), isTrue);
    expect(isFeishuBridgeAccessRefused(error('feishu_state_changed')), isFalse);
    expect(
      feishuBridgeErrorMessageId(error('feishu_state_changed')),
      'The Feishu connection changed while you were editing it. Refresh and try again.',
    );
    expect(
      feishuBridgeErrorMessageId(error('feishu_bot_not_in_chat')),
      "The bot isn't in this group. Add it back in Feishu, then select Resume.",
    );
    expect(
      feishuBridgeErrorMessageId(error('something_else')),
      "That didn't work. Try again in a moment.",
    );
    expect(
      feishuBridgeErrorMessageId(error('x', status: 429)),
      'Too many requests. Wait a few minutes, then try again.',
    );
    expect(
      feishuBridgeErrorMessageId(Exception('boom')),
      "That didn't work. Try again in a moment.",
    );
    expect(
      feishuBridgeRetryAfterSeconds(
        error(
          'feishu_credentials_rate_limited',
          status: 429,
          retry: const Duration(seconds: 95),
        ),
      ),
      95,
    );
    expect(
      feishuBridgeRetryAfterSeconds(
        error('feishu_credentials_rate_limited', status: 409),
      ),
      isNull,
    );
    expect(
      feishuBridgeRetryAfterSeconds(
        error('feishu_credentials_rate_limited', status: 429),
      ),
      isNull,
    );
  });

  test(
    'the stage follows the connection, and the step rail says where it is',
    () {
      final manager = FeishuBridgeProvisioningResponse.parse(
        _provisioning(),
        'f',
      );
      expect(feishuBridgeStage(manager, 'build'), (
        kind: 'connected',
        step: null,
      ));

      final unverified = FeishuBridgeProvisioningResponse.parse(
        _provisioning(callbackVerifiedAt: null),
        'f',
      );
      expect(feishuBridgeStage(unverified, 'build'), (
        kind: 'callback',
        step: null,
      ));

      final member = FeishuBridgeProvisioningResponse.parse(
        _provisioning(manager: false, callbackVerifiedAt: null),
        'f',
      );
      expect(feishuBridgeStage(member, 'build'), (
        kind: 'connected',
        step: null,
      ));

      final none = FeishuBridgeProvisioningResponse.parse(
        _provisioning(connected: false, pairs: const []),
        'f',
      );
      expect(feishuBridgeStage(none, 'build'), (kind: 'setup', step: 'build'));
      expect(feishuBridgeStage(none, 'credentials'), (
        kind: 'setup',
        step: 'credentials',
      ));

      FeishuBridgeChannelPair pair({
        String state = 'active',
        String? stateReason,
      }) => FeishuBridgeChannelPair.parse(
        _pair(state: state, stateReason: stateReason),
        'pair',
      );

      expect(feishuBridgeStepNumber(feishuBridgeStage(none, 'credentials')), 2);
      expect(feishuBridgeStepNumber(feishuBridgeStage(unverified, 'build')), 3);
      expect(feishuBridgeStepNumber(feishuBridgeConnectedStage), 4);
      expect(
        feishuBridgeStepNumber(feishuBridgeConnectedStage, [pair()]),
        isNull,
      );
      expect(
        feishuBridgeStepNumber(feishuBridgeConnectedStage, [
          pair(state: 'paused', stateReason: feishuBridgePendingReason),
        ]),
        5,
      );
      expect(
        feishuBridgeStepNumber(feishuBridgeConnectedStage, [
          pair(state: 'paused', stateReason: 'manager_paused'),
        ]),
        isNull,
      );
    },
  );

  test('pair status, reasons, resumability and result sentences', () {
    FeishuBridgeChannelPair pair({
      String state = 'active',
      String? stateReason,
    }) => FeishuBridgeChannelPair.parse(
      _pair(state: state, stateReason: stateReason),
      'pair',
    );
    expect(feishuBridgePairStatus(pair()), 'syncing');
    expect(feishuBridgePairStatus(pair(state: 'quarantined')), 'stuck');
    final pending = pair(
      state: 'paused',
      stateReason: feishuBridgePendingReason,
    );
    expect(feishuBridgePairStatus(pending), 'pending');
    expect(isFeishuBridgePairPending(pending), isTrue);
    expect(feishuBridgePairResumable(pending), isFalse);
    final paused = pair(state: 'paused', stateReason: 'manager_paused');
    expect(feishuBridgePairStatus(paused), 'paused');
    expect(feishuBridgePairResumable(paused), isTrue);
    expect(feishuBridgePairResumable(pair()), isFalse);
    expect(feishuBridgePairReason(paused), 'Paused by an owner or admin.');
    final botRemoved = pair(
      state: 'paused',
      stateReason: 'provider_bot_removed',
    );
    expect(
      feishuBridgePairReason(botRemoved),
      "The bot was removed from the group. Add it back in Feishu; if syncing doesn't resume, select Resume.",
    );
    expect(
      feishuBridgePairReason(botRemoved, managing: false),
      "The bot was removed from the group. Add it back in Feishu; if syncing doesn't resume, ask a server owner or admin.",
    );
    expect(
      feishuBridgePairReason(pair(state: 'paused', stateReason: 'other')),
      isNull,
    );
    expect(feishuBridgePairReason(pair()), isNull);
    expect(feishuBridgePairStatusLabels['pending'], 'Waiting to enable');
    expect(feishuBridgePairResultLabels['passed'], isNull);
    expect(
      feishuBridgePairResultLabels['channel_unavailable'],
      "The Raft channel is archived: can't enable. Unarchive it or unpair.",
    );
    expect(
      feishuBridgePairResultLabels['external'],
      "External group: can't enable",
    );
  });

  test('connect and replace credential checks', () {
    final ok = feishuBridgeConnectErrors(
      const FeishuBridgeCredentialFields(
        appId: ' cli_a1b2 ',
        appSecret: 'secret',
        encryptKey: 'key',
        verificationToken: 'token',
      ),
    );
    expect(hasFeishuBridgeErrors(ok), isFalse);

    final bad = feishuBridgeConnectErrors(
      FeishuBridgeCredentialFields(
        appId: 'not-an-app',
        appSecret: '',
        encryptKey: 'k' * 257,
        verificationToken: 'token',
      ),
    );
    expect(hasFeishuBridgeErrors(bad), isTrue);
    expect(
      bad.appId,
      'An App ID starts with cli_ followed by letters and digits.',
    );
    expect(
      bad.appSecret,
      'Enter this value from the Feishu developer console.',
    );
    expect(
      bad.encryptKey,
      'This is longer than 256 bytes. Copy it again from the Feishu developer console.',
    );
    expect(bad.verificationToken, isNull);

    final required = feishuBridgeConnectErrors(
      const FeishuBridgeCredentialFields(
        appId: '',
        appSecret: '',
        encryptKey: '',
        verificationToken: '',
      ),
    );
    expect(
      required.appId,
      'Enter this value from the Feishu developer console.',
    );

    final none = feishuBridgeReplaceErrors(
      appSecret: '',
      encryptKey: '',
      verificationToken: '',
    );
    expect(none.none, isTrue);
    expect(hasFeishuBridgeErrors(none.errors), isFalse);
    final one = feishuBridgeReplaceErrors(
      appSecret: '',
      encryptKey: 'k' * 257,
      verificationToken: 'token',
    );
    expect(one.none, isFalse);
    expect(one.errors.appSecret, isNull);
    expect(
      one.errors.encryptKey,
      'This is longer than 256 bytes. Copy it again from the Feishu developer console.',
    );
    // 256 UTF-8 bytes is fine; a multi-byte character can push it over.
    final edge = feishuBridgeReplaceErrors(
      appSecret: 'a' * 256,
      encryptKey: '界' * 86,
      verificationToken: '',
    );
    expect(edge.errors.appSecret, isNull);
    expect(
      edge.errors.encryptKey,
      'This is longer than 256 bytes. Copy it again from the Feishu developer console.',
    );
    expect(
      feishuBridgeCredentialLabels['feishu_verification_token'],
      'Verification Token',
    );
    expect(feishuBridgeRequiredScopes, contains('im:message.group_msg'));
    expect(feishuBridgeRequiredEvents, contains('im.message.receive_v1'));
    expect(feishuBridgeCallbackPoll, const Duration(seconds: 5));
  });
}
