// Web v1.71.2 IM bridges as one feature (packages/shared/src/imBridges.ts,
// features/settings/im-bridges/imBridgesApi.ts): `GET /im-bridges` (every
// provider Raft knows plus the server's linked channels), one channel's link
// (`/channels/:id/im-bridge`), its conversations and the link changes, and
// Feishu's group_msg statement. Responses are parsed leniently (a key this
// build doesn't know is ignored); a response missing what it must carry fails
// closed with a FormatException.

import 'package:raft_client/raft_client.dart';

const imBridgeProviderIds = <String>['slack', 'feishu'];

Map<String, dynamic> _map(Object? value, String what) {
  if (value is Map) return Map<String, dynamic>.from(value);
  throw FormatException('$what: expected an object');
}

List<Object?> _list(Object? value, String what) {
  if (value is List) return value;
  throw FormatException('$what: expected a list');
}

String _string(Object? value, String what) {
  if (value is String) return value;
  throw FormatException('$what: expected a string');
}

String? _optString(Object? value, String what) {
  if (value == null || value is String) return value as String?;
  throw FormatException('$what: expected a string or null');
}

bool _bool(Object? value, String what) {
  if (value is bool) return value;
  throw FormatException('$what: expected a boolean');
}

int _int(Object? value, String what) {
  if (value is int) return value;
  throw FormatException('$what: expected an integer');
}

int? _optInt(Object? value, String what) {
  if (value == null || value is int) return value as int?;
  throw FormatException('$what: expected an integer or null');
}

String _providerId(Object? value, String what) {
  final id = _string(value, what);
  if (!imBridgeProviderIds.contains(id)) {
    throw FormatException('$what: unknown provider "$id"');
  }
  return id;
}

String _enum(Object? value, String what, List<String> allowed) {
  final text = _string(value, what);
  if (!allowed.contains(text)) {
    throw FormatException('$what: unknown value "$text"');
  }
  return text;
}

class ImBridgeSyncDirections {
  const ImBridgeSyncDirections({required this.toIm, required this.fromIm});

  final bool toIm, fromIm;

  static ImBridgeSyncDirections parse(Object? data, String what) {
    final map = _map(data, what);
    return ImBridgeSyncDirections(
      toIm: _bool(map['toIm'], '$what.toIm'),
      fromIm: _bool(map['fromIm'], '$what.fromIm'),
    );
  }
}

/// What a provider's bridge lets a person do and what it syncs
/// ([IM_BRIDGE_PROVIDER_USER_CAPABILITIES] as the server widens it).
class ImBridgeUserCapabilities {
  const ImBridgeUserCapabilities({
    required this.pausable,
    required this.deliveriesList,
    required this.reauthorize,
    required this.replaceCredentials,
    required this.files,
    required this.reactions,
    required this.edits,
    required this.deletes,
    required this.threads,
    required this.mentions,
  });

  final bool pausable, deliveriesList, reauthorize, replaceCredentials;
  final ImBridgeSyncDirections files,
      reactions,
      edits,
      deletes,
      threads,
      mentions;

  static ImBridgeUserCapabilities parse(Object? data, String what) {
    final map = _map(data, what);
    ImBridgeSyncDirections dir(String key) =>
        ImBridgeSyncDirections.parse(map[key], '$what.$key');
    return ImBridgeUserCapabilities(
      pausable: _bool(map['pausable'], '$what.pausable'),
      deliveriesList: _bool(map['deliveriesList'], '$what.deliveriesList'),
      reauthorize: _bool(map['reauthorize'], '$what.reauthorize'),
      replaceCredentials: _bool(
        map['replaceCredentials'],
        '$what.replaceCredentials',
      ),
      files: dir('files'),
      reactions: dir('reactions'),
      edits: dir('edits'),
      deletes: dir('deletes'),
      threads: dir('threads'),
      mentions: dir('mentions'),
    );
  }
}

/// Feishu's `group_msg` statement on a connection (shared
/// feishuBridgeGroupMsgStatementSchema): who stated it and when.
class ImBridgeGroupMsgStatement {
  const ImBridgeGroupMsgStatement({required this.byUserId, required this.at});

  /// The server owner or admin who stated it.
  final String byUserId;
  final String at;

  static ImBridgeGroupMsgStatement parse(Object? data, String what) {
    final map = _map(data, what);
    return ImBridgeGroupMsgStatement(
      byUserId: _string(map['byUserId'], '$what.byUserId'),
      at: _string(map['at'], '$what.at'),
    );
  }
}

class ImBridgeConnectionSummary {
  const ImBridgeConnectionSummary({
    required this.state,
    required this.accountName,
    required this.healthState,
    required this.healthReason,
    required this.linkCount,
    this.groupMsgStatement,
    this.registrationId,
    this.connectionEpoch,
  });

  /// setting_up | connected | needs_attention
  final String state;
  final String? accountName;

  /// healthy | degraded | unverified
  final String healthState;
  final String healthReason;
  final int linkCount;
  final ImBridgeGroupMsgStatement? groupMsgStatement;
  final String? registrationId;
  final int? connectionEpoch;

  static ImBridgeConnectionSummary parse(Object? data, String what) {
    final map = _map(data, what);
    final health = _map(map['health'], '$what.health');
    final statement = map['groupMsgStatement'];
    return ImBridgeConnectionSummary(
      state: _enum(map['state'], '$what.state', const [
        'setting_up',
        'connected',
        'needs_attention',
      ]),
      accountName: _optString(map['accountName'], '$what.accountName'),
      healthState: _enum(health['state'], '$what.health.state', const [
        'healthy',
        'degraded',
        'unverified',
      ]),
      healthReason: _string(health['reason'], '$what.health.reason'),
      linkCount: _int(map['linkCount'], '$what.linkCount'),
      groupMsgStatement: statement == null
          ? null
          : ImBridgeGroupMsgStatement.parse(
              statement,
              '$what.groupMsgStatement',
            ),
      registrationId: _optString(map['registrationId'], '$what.registrationId'),
      connectionEpoch: _optInt(map['connectionEpoch'], '$what.connectionEpoch'),
    );
  }

  /// Web `sameConnection`: the summary describes this registration and epoch.
  bool sameConnection(String? registrationId, int? connectionEpoch) =>
      this.registrationId == registrationId &&
      this.connectionEpoch == connectionEpoch;
}

class ImBridgeProviderEntry {
  const ImBridgeProviderEntry({
    required this.id,
    required this.displayName,
    required this.enabled,
    required this.canManage,
    required this.capabilities,
    this.connection,
    this.error,
  });

  final String id;
  final String displayName;
  final bool enabled, canManage;
  final ImBridgeUserCapabilities capabilities;
  final ImBridgeConnectionSummary? connection;

  /// 'unavailable' when this provider's state could not be read.
  final String? error;

  static ImBridgeProviderEntry parse(Object? data, String what) {
    final map = _map(data, what);
    final connection = map['connection'];
    return ImBridgeProviderEntry(
      id: _providerId(map['id'], '$what.id'),
      displayName: _string(map['displayName'], '$what.displayName'),
      enabled: _bool(map['enabled'], '$what.enabled'),
      canManage: _bool(map['canManage'], '$what.canManage'),
      capabilities: ImBridgeUserCapabilities.parse(
        map['capabilities'],
        '$what.capabilities',
      ),
      connection: connection == null
          ? null
          : ImBridgeConnectionSummary.parse(connection, '$what.connection'),
      error: map['error'] == null
          ? null
          : _enum(map['error'], '$what.error', const ['unavailable']),
    );
  }
}

class ImBridgeLink {
  const ImBridgeLink({
    required this.provider,
    required this.raftChannelId,
    required this.remoteId,
    required this.remoteName,
    required this.status,
    required this.reason,
    required this.bindingId,
    required this.bindingEpoch,
  });

  final String provider;
  final String raftChannelId;
  final String remoteId;
  final String? remoteName;

  /// syncing | pending | paused | stuck
  final String status;
  final String? reason;
  final String bindingId;
  final int bindingEpoch;

  static ImBridgeLink parse(Object? data, String what) {
    final map = _map(data, what);
    final remote = _map(map['remoteConversation'], '$what.remoteConversation');
    return ImBridgeLink(
      provider: _providerId(map['provider'], '$what.provider'),
      raftChannelId: _string(map['raftChannelId'], '$what.raftChannelId'),
      remoteId: _string(remote['id'], '$what.remoteConversation.id'),
      remoteName: _optString(remote['name'], '$what.remoteConversation.name'),
      status: _enum(map['status'], '$what.status', const [
        'syncing',
        'pending',
        'paused',
        'stuck',
      ]),
      reason: _optString(map['reason'], '$what.reason'),
      bindingId: _string(map['bindingId'], '$what.bindingId'),
      bindingEpoch: _int(map['bindingEpoch'], '$what.bindingEpoch'),
    );
  }
}

class ImBridgesOverview {
  const ImBridgesOverview({required this.providers, required this.links});

  final List<ImBridgeProviderEntry> providers;
  final List<ImBridgeLink> links;

  ImBridgeProviderEntry? provider(String id) =>
      providers.where((p) => p.id == id).firstOrNull;

  static ImBridgesOverview parse(Object? data) {
    final map = _map(data, 'imBridges');
    return ImBridgesOverview(
      providers: [
        for (final (index, row) in _list(map['providers'], 'providers').indexed)
          ImBridgeProviderEntry.parse(row, 'providers[$index]'),
      ],
      links: [
        for (final (index, row) in _list(map['links'], 'links').indexed)
          ImBridgeLink.parse(row, 'links[$index]'),
      ],
    );
  }
}

class ImBridgeChannelProvider {
  const ImBridgeChannelProvider({
    required this.id,
    required this.displayName,
    required this.usable,
    required this.unusableReason,
    required this.attentionReason,
    required this.accountName,
    required this.conversationsPath,
    required this.capabilities,
  });

  final String id, displayName;
  final bool usable;

  /// disabled | not_connected | setting_up | needs_attention | unavailable |
  /// channel_kind
  final String? unusableReason;
  final String? attentionReason;
  final String? accountName;
  final String? conversationsPath;
  final ImBridgeUserCapabilities capabilities;

  static ImBridgeChannelProvider parse(Object? data, String what) {
    final map = _map(data, what);
    return ImBridgeChannelProvider(
      id: _providerId(map['id'], '$what.id'),
      displayName: _string(map['displayName'], '$what.displayName'),
      usable: _bool(map['usable'], '$what.usable'),
      unusableReason: map['unusableReason'] == null
          ? null
          : _enum(map['unusableReason'], '$what.unusableReason', const [
              'disabled',
              'not_connected',
              'setting_up',
              'needs_attention',
              'unavailable',
              'channel_kind',
            ]),
      attentionReason: _optString(
        map['attentionReason'],
        '$what.attentionReason',
      ),
      accountName: _optString(map['accountName'], '$what.accountName'),
      conversationsPath: _optString(
        map['conversationsPath'],
        '$what.conversationsPath',
      ),
      capabilities: ImBridgeUserCapabilities.parse(
        map['capabilities'],
        '$what.capabilities',
      ),
    );
  }
}

class ImBridgeChannelState {
  const ImBridgeChannelState({
    required this.channelId,
    required this.canManage,
    required this.link,
    required this.providers,
  });

  final String channelId;
  final bool canManage;
  final ImBridgeLink? link;
  final List<ImBridgeChannelProvider> providers;

  static ImBridgeChannelState parse(Object? data) {
    final map = _map(data, 'imBridgeChannel');
    final link = map['link'];
    return ImBridgeChannelState(
      channelId: _string(map['channelId'], 'channelId'),
      canManage: _bool(map['canManage'], 'canManage'),
      link: link == null ? null : ImBridgeLink.parse(link, 'link'),
      providers: [
        for (final (index, row) in _list(map['providers'], 'providers').indexed)
          ImBridgeChannelProvider.parse(row, 'providers[$index]'),
      ],
    );
  }
}

class ImBridgeConversation {
  const ImBridgeConversation({
    required this.id,
    required this.name,
    required this.available,
    required this.unavailableReason,
    required this.current,
  });

  final String id;
  final String? name;
  final bool available;
  final String? unavailableReason;
  final bool current;

  static ImBridgeConversation parse(Object? data, String what) {
    final map = _map(data, what);
    return ImBridgeConversation(
      id: _string(map['id'], '$what.id'),
      name: _optString(map['name'], '$what.name'),
      available: _bool(map['available'], '$what.available'),
      unavailableReason: _optString(
        map['unavailableReason'],
        '$what.unavailableReason',
      ),
      current: _bool(map['current'], '$what.current'),
    );
  }
}

class ImBridgeConversations {
  const ImBridgeConversations({
    required this.provider,
    required this.conversations,
  });

  final String provider;
  final List<ImBridgeConversation> conversations;

  static ImBridgeConversations parse(Object? data) {
    final map = _map(data, 'imBridgeConversations');
    return ImBridgeConversations(
      provider: _providerId(map['provider'], 'provider'),
      conversations: [
        for (final (index, row) in _list(
          map['conversations'],
          'conversations',
        ).indexed)
          ImBridgeConversation.parse(row, 'conversations[$index]'),
      ],
    );
  }
}

class ImBridgeChannelLinkResponse {
  const ImBridgeChannelLinkResponse({
    required this.outcome,
    required this.waitingReason,
    required this.link,
  });

  /// linked | waiting | unchanged | unlinked | paused | resumed
  final String outcome;
  final String? waitingReason;
  final ImBridgeLink? link;

  static ImBridgeChannelLinkResponse parse(Object? data) {
    final map = _map(data, 'imBridgeLinkResponse');
    final link = map['link'];
    return ImBridgeChannelLinkResponse(
      outcome: _enum(map['outcome'], 'outcome', const [
        'linked',
        'waiting',
        'unchanged',
        'unlinked',
        'paused',
        'resumed',
      ]),
      waitingReason: _optString(map['waitingReason'], 'waitingReason'),
      link: link == null ? null : ImBridgeLink.parse(link, 'link'),
    );
  }
}

/// The link a person saw: a newer one answers 409 `im_bridge_link_changed`.
typedef ImBridgeLinkRef = ({String bindingId, int bindingEpoch});

/// Web `createImBridgesClient`: the reads (which ask the IMs) and the link
/// changes. [client] is the workspace client.
class ImBridgesApi {
  const ImBridgesApi(this.client);

  final RaftClient client;

  String _channelPath(String channelId) =>
      '/channels/${Uri.encodeComponent(channelId)}/im-bridge';

  Map<String, Object?> _seen(ImBridgeLinkRef seen) => {
    'expectedBindingId': seen.bindingId,
    'expectedBindingEpoch': seen.bindingEpoch,
  };

  Future<ImBridgesOverview> overview() async =>
      ImBridgesOverview.parse(await client.get('/im-bridges'));

  Future<ImBridgeChannelState> channelState(String channelId) async =>
      ImBridgeChannelState.parse(await client.get(_channelPath(channelId)));

  Future<ImBridgeConversations> conversations(
    String channelId,
    String provider,
  ) async => ImBridgeConversations.parse(
    await client.get(
      '${_channelPath(channelId)}/conversations',
      query: {'provider': provider},
    ),
  );

  Future<ImBridgeChannelLinkResponse> link(
    String channelId, {
    required String provider,
    required String conversationId,
    ImBridgeLinkRef? replaces,
  }) async => ImBridgeChannelLinkResponse.parse(
    await client.request(
      'PUT',
      _channelPath(channelId),
      data: {
        'provider': provider,
        'conversationId': conversationId,
        'replaces': ?(replaces == null
            ? null
            : {
                'bindingId': replaces.bindingId,
                'bindingEpoch': replaces.bindingEpoch,
              }),
      },
    ),
  );

  Future<ImBridgeChannelLinkResponse> unlink(
    String channelId,
    ImBridgeLinkRef seen,
  ) async => ImBridgeChannelLinkResponse.parse(
    await client.delete(_channelPath(channelId), data: _seen(seen)),
  );

  Future<ImBridgeChannelLinkResponse> pause(
    String channelId,
    ImBridgeLinkRef seen,
  ) async => ImBridgeChannelLinkResponse.parse(
    await client.post('${_channelPath(channelId)}/pause', data: _seen(seen)),
  );

  Future<ImBridgeChannelLinkResponse> resume(
    String channelId,
    ImBridgeLinkRef seen,
  ) async => ImBridgeChannelLinkResponse.parse(
    await client.post('${_channelPath(channelId)}/resume', data: _seen(seen)),
  );

  /// Feishu: a connection's owner or admin states Feishu approved
  /// `im:message.group_msg` (once per connection).
  Future<ImBridgeGroupMsgStatement> stateFeishuGroupMsgApproval({
    required String registrationId,
    required int connectionEpoch,
  }) async {
    final data = await client.post(
      '/im-bridges/feishu/provisioning/group-msg-statement',
      data: {
        'expectedRegistrationId': registrationId,
        'expectedConnectionEpoch': connectionEpoch,
        'groupMsgApprovalConfirmed': true,
      },
    );
    final map = _map(data, 'groupMsgStatement');
    return ImBridgeGroupMsgStatement.parse(map['statement'], 'statement');
  }
}

/// Web `imBridgeRefusalCode`: the refusal's code, or null.
String? imBridgeRefusalCode(Object error) =>
    error is RaftApiException ? error.code : null;

/// Someone else changed this channel's link since it was read: read again,
/// never redo the change.
bool isImBridgeLinkChanged(Object error) =>
    imBridgeRefusalCode(error) == 'im_bridge_link_changed';

/// The link is as it was, but the new conversation's connection changed while
/// the change was made (a Feishu reconnect): confirm its access again.
bool isImBridgeConnectionChanged(Object error) =>
    isImBridgeLinkChanged(error) &&
    error is RaftApiException &&
    error.details['reason'] == 'connection_changed';

/// The conversation chosen can't be had: 'taken' (another channel's) or
/// 'unavailable' (hidden from this connection or not there); else null.
String? imBridgeConversationRefusal(Object error) =>
    switch (imBridgeRefusalCode(error)) {
      'im_bridge_conversation_linked_elsewhere' => 'taken',
      'im_bridge_conversation_unavailable' => 'unavailable',
      _ => null,
    };

/// The provider's connection must be fixed first: open its connection page.
bool isImBridgeConnectionRefusal(Object error) {
  final code = imBridgeRefusalCode(error);
  return code == 'im_bridge_provider_needs_attention' ||
      code == 'feishu_group_msg_statement_required';
}
