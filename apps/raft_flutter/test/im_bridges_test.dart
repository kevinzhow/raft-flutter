import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/im_bridge_providers.dart';
import 'package:raft_flutter/data/im_bridge_surface_gate.dart';
import 'package:raft_flutter/data/im_bridges.dart';

Map<String, dynamic> _directions(bool toIm, bool fromIm) => {
  'toIm': toIm,
  'fromIm': fromIm,
};

Map<String, dynamic> _capabilities({bool feishu = false}) => {
  'pausable': feishu,
  'deliveriesList': feishu,
  'reauthorize': !feishu,
  'replaceCredentials': feishu,
  'files': _directions(true, !feishu),
  'reactions': _directions(true, true),
  'edits': _directions(!feishu, true),
  'deletes': _directions(false, false),
  'threads': _directions(true, true),
  'mentions': _directions(true, true),
};

Map<String, dynamic> _provider(String id, {bool enabled = true}) => {
  'id': id,
  'displayName': id == 'slack' ? 'Slack' : 'Feishu',
  'enabled': enabled,
  'canManage': true,
  'capabilities': _capabilities(feishu: id == 'feishu'),
  'connection': id == 'feishu'
      ? {
          'state': 'connected',
          'accountName': 'Acme',
          'health': {'state': 'healthy', 'reason': 'healthy'},
          'linkCount': 1,
          'groupMsgStatement': {'byUserId': 'u1', 'at': '2026-12-01T00:00:00Z'},
          'registrationId': '00000000-0000-4000-8000-000000000001',
          'connectionEpoch': 2,
        }
      : null,
  'error': null,
};

Map<String, dynamic> _link({String provider = 'slack'}) => {
  'provider': provider,
  'raftChannelId': '00000000-0000-4000-8000-000000000010',
  'remoteConversation': {'id': 'C1', 'name': 'general'},
  'status': 'syncing',
  'reason': null,
  'bindingId': '00000000-0000-4000-8000-000000000020',
  'bindingEpoch': 3,
};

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

void main() {
  test('overview parses the providers, connections and links leniently', () {
    final overview = ImBridgesOverview.parse({
      'providers': [_provider('slack'), _provider('feishu')],
      'links': [_link()],
      'future': true,
    });
    expect(overview.providers.map((p) => p.id), ['slack', 'feishu']);
    final feishu = overview.provider('feishu')!;
    expect(feishu.connection!.state, 'connected');
    expect(feishu.connection!.accountName, 'Acme');
    expect(feishu.connection!.healthReason, 'healthy');
    expect(feishu.connection!.groupMsgStatement!.byUserId, 'u1');
    expect(feishu.connection!.groupMsgStatement!.at, '2026-12-01T00:00:00Z');
    expect(
      feishu.connection!.registrationId,
      '00000000-0000-4000-8000-000000000001',
    );
    expect(feishu.connection!.connectionEpoch, 2);
    expect(overview.links.single.provider, 'slack');
    expect(overview.links.single.remoteName, 'general');
    expect(overview.links.single.status, 'syncing');
    expect(overview.links.single.bindingEpoch, 3);
  });

  test('a response missing a required field fails closed', () {
    expect(
      () => ImBridgesOverview.parse({
        'providers': [
          {..._provider('slack'), 'displayName': null},
        ],
        'links': const [],
      }),
      throwsFormatException,
    );
    expect(
      () => ImBridgesOverview.parse({
        'providers': [
          {..._provider('slack'), 'id': 'telegram'},
        ],
        'links': const [],
      }),
      throwsFormatException,
    );
    expect(
      () => ImBridgesOverview.parse(<String, dynamic>{}),
      throwsFormatException,
    );
  });

  test('channel state, conversations and link outcomes parse', () {
    final state = ImBridgeChannelState.parse({
      'channelId': 'c1',
      'canManage': true,
      'link': null,
      'providers': [
        {
          'id': 'feishu',
          'displayName': 'Feishu',
          'usable': false,
          'unusableReason': 'needs_attention',
          'attentionReason': 'reauth_required',
          'accountName': 'Acme',
          'conversationsPath': null,
          'capabilities': _capabilities(feishu: true),
        },
      ],
    });
    expect(state.canManage, isTrue);
    expect(state.link, isNull);
    expect(state.providers.single.unusableReason, 'needs_attention');
    expect(state.providers.single.attentionReason, 'reauth_required');

    final conversations = ImBridgeConversations.parse({
      'provider': 'feishu',
      'conversations': [
        {
          'id': 'oc_1',
          'name': null,
          'available': false,
          'unavailableReason': 'not_member',
          'current': false,
        },
      ],
    });
    expect(conversations.provider, 'feishu');
    expect(conversations.conversations.single.available, isFalse);
    expect(conversations.conversations.single.unavailableReason, 'not_member');

    final changed = ImBridgeChannelLinkResponse.parse({
      'outcome': 'waiting',
      'waitingReason': 'bot_not_in_chat',
      'link': _link(provider: 'feishu'),
    });
    expect(changed.outcome, 'waiting');
    expect(changed.waitingReason, 'bot_not_in_chat');
    expect(changed.link!.provider, 'feishu');
  });

  test('refusal codes map to their situations', () {
    RaftApiException error(String code, {String? reason, int status = 409}) =>
        RaftApiException.response(
          'refused',
          status: status,
          body: {'error': 'refused', 'code': code, 'reason': ?reason},
        );
    final changed = error('im_bridge_link_changed');
    expect(isImBridgeLinkChanged(changed), isTrue);
    expect(isImBridgeConnectionChanged(changed), isFalse);
    final connectionChanged = error(
      'im_bridge_link_changed',
      reason: 'connection_changed',
    );
    expect(isImBridgeConnectionChanged(connectionChanged), isTrue);
    expect(
      imBridgeConversationRefusal(
        error('im_bridge_conversation_linked_elsewhere'),
      ),
      'taken',
    );
    expect(
      imBridgeConversationRefusal(error('im_bridge_conversation_unavailable')),
      'unavailable',
    );
    expect(imBridgeConversationRefusal(error('something_else')), isNull);
    expect(
      isImBridgeConnectionRefusal(error('im_bridge_provider_needs_attention')),
      isTrue,
    );
    expect(
      isImBridgeConnectionRefusal(error('feishu_group_msg_statement_required')),
      isTrue,
    );
    expect(
      isImBridgeConnectionRefusal(error('im_bridge_link_changed')),
      isFalse,
    );
    expect(imBridgeRefusalCode(Exception('x')), isNull);
  });

  test('provider definitions and the What syncs rows', () {
    final slack = imBridgeProviderDefinition('slack')!;
    final feishu = imBridgeProviderDefinition('feishu')!;
    expect(slack.name, 'Slack');
    expect(slack.continueLabel, 'Continue to Slack');
    expect(feishu.conversationField, 'Feishu group');
    final caps = ImBridgeUserCapabilities.parse(
      _capabilities(feishu: true),
      'caps',
    );
    final rows = imBridgeCapabilityRows(
      feishu,
      apiToIm: (key) => switch (key) {
        'threads' => caps.threads.toIm,
        'mentions' => caps.mentions.toIm,
        'files' => caps.files.toIm,
        'reactions' => caps.reactions.toIm,
        'edits' => caps.edits.toIm,
        'deletes' => caps.deletes.toIm,
        _ => null,
      },
      apiFromIm: (key) => switch (key) {
        'threads' => caps.threads.fromIm,
        'mentions' => caps.mentions.fromIm,
        'files' => caps.files.fromIm,
        'reactions' => caps.reactions.fromIm,
        'edits' => caps.edits.fromIm,
        'deletes' => caps.deletes.fromIm,
        _ => null,
      },
    );
    expect(rows.map((r) => r.key), [
      ImBridgeCapabilityRowKey.text,
      ImBridgeCapabilityRowKey.threads,
      ImBridgeCapabilityRowKey.mentions,
      ImBridgeCapabilityRowKey.files,
      ImBridgeCapabilityRowKey.reactions,
      ImBridgeCapabilityRowKey.edits,
      ImBridgeCapabilityRowKey.deletes,
      ImBridgeCapabilityRowKey.cardUpdates,
      ImBridgeCapabilityRowKey.senderAvatars,
    ]);
    // Feishu files inbound only with the server's widening; web rows: card
    // updates don't apply from the IM (null), avatars don't sync either way.
    expect(rows[3].toIm, isTrue);
    expect(rows[3].fromIm, isFalse);
    expect(rows[7].toIm, isFalse);
    expect(rows[7].fromIm, isNull);
    expect(rows[8].toIm, isFalse);
    expect(rows[8].fromIm, isFalse);
  });

  test(
    'the surface gate needs a provider on and never offers Feishu to a guest',
    () {
      ImBridgeProviderGate off = (resolved: true, enabled: false);
      ImBridgeProviderGate on = (resolved: true, enabled: true);
      ImBridgeProviderGate pending = (resolved: false, enabled: false);
      final slackOnly = imBridgesSurfaceGate(slack: on, feishu: off);
      expect(slackOnly.enabled, isTrue);
      expect(slackOnly.resolved, isTrue);
      expect(slackOnly.providers, ['slack']);
      final none = imBridgesSurfaceGate(slack: off, feishu: off);
      expect(none.enabled, isFalse);
      expect(none.resolved, isTrue);
      final waiting = imBridgesSurfaceGate(slack: pending, feishu: off);
      expect(waiting.resolved, isFalse);
      expect(waiting.enabled, isFalse);
      final guest = feishuBridgeGate(on, 'guest');
      expect(guest.resolved, isTrue);
      expect(guest.enabled, isFalse);
      expect(feishuBridgeGate(on, null).resolved, isFalse);
      expect(
        imBridgesSurfaceGate(slack: off, feishu: guest).providers,
        isEmpty,
      );
      final member = feishuBridgeGate(on, 'member');
      expect(member.enabled, isTrue);
      expect(imBridgesSurfaceGate(slack: off, feishu: member).providers, [
        'feishu',
      ]);
    },
  );

  test('the API sends the Web requests', () async {
    final adapter = _Adapter(
      (options) => switch (options.path) {
        '/im-bridges' => (
          200,
          {
            'providers': [_provider('slack')],
            'links': [],
          },
        ),
        '/channels/c1/im-bridge' when options.method == 'PUT' => (
          200,
          {
            'outcome': 'linked',
            'waitingReason': null,
            'link': _link(provider: 'feishu'),
          },
        ),
        '/channels/c1/im-bridge' => (
          200,
          {
            'channelId': 'c1',
            'canManage': true,
            'link': null,
            'providers': const [],
          },
        ),
        '/im-bridges/feishu/provisioning/group-msg-statement' => (
          200,
          {
            'statement': {'byUserId': 'u1', 'at': '2026-12-01T00:00:00Z'},
          },
        ),
        _ => (404, {'error': 'not found'}),
      },
    );
    final client = RaftClient(
      origin: 'https://raft.example.invalid',
      transport: Dio()..httpClientAdapter = adapter,
      sessionStore: MemorySessionStore(),
    );
    addTearDown(client.dispose);
    final api = ImBridgesApi(client);
    final overview = await api.overview();
    expect(overview.providers.single.id, 'slack');
    final seen = (bindingId: 'b1', bindingEpoch: 4);
    final linked = await api.link(
      'c1',
      provider: 'feishu',
      conversationId: 'oc_1',
      replaces: seen,
    );
    expect(linked.outcome, 'linked');
    expect(linked.link!.provider, 'feishu');
    final put = adapter.requests.where((r) => r.$1 == 'PUT').single;
    expect(put.$2, '/channels/c1/im-bridge');
    expect(put.$3, {
      'provider': 'feishu',
      'conversationId': 'oc_1',
      'replaces': {'bindingId': 'b1', 'bindingEpoch': 4},
    });
    final state = await api.channelState('c1');
    expect(state.channelId, 'c1');
    final statement = await api.stateFeishuGroupMsgApproval(
      registrationId: '00000000-0000-4000-8000-000000000001',
      connectionEpoch: 2,
    );
    expect(statement.byUserId, 'u1');
    final posted = adapter.requests
        .where((r) => r.$2.endsWith('/group-msg-statement'))
        .single;
    expect(posted.$1, 'POST');
    expect(posted.$3, {
      'expectedRegistrationId': '00000000-0000-4000-8000-000000000001',
      'expectedConnectionEpoch': 2,
      'groupMsgApprovalConfirmed': true,
    });
  });
}
