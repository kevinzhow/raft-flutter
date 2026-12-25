// Web v1.71.2 Settings › IM bridges › Feishu provisioning contract
// (packages/shared/src/feishuBridgeProvisioning.ts +
// packages/web/src/components/settings/feishuBridgeProvisioningApi.ts).
// The Feishu card's own client for /im-bridges/feishu/provisioning: the app's
// credentials travel only in request bodies and are never read back. Models
// fail closed on a missing or unknown field; refusal helpers map the server's
// public refusal codes to Raft's own sentences (English catalog keys) and
// never show the server's text.

import 'package:raft_client/raft_client.dart';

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

String _enum(Object? value, String what, List<String> allowed) {
  final text = _string(value, what);
  if (!allowed.contains(text)) {
    throw FormatException('$what: unknown value "$text"');
  }
  return text;
}

/// Design 1.1: App ID `cli_` + 1-64 letters or digits.
final RegExp feishuAppIdPattern = RegExp(r'^cli_[A-Za-z0-9]{1,64}$');

/// Design 1.1 step 5: at most this many pairs are checked (and enabled) in
/// one request.
const int feishuBridgePairCheckLimit = 20;

/// Design 4.2 / 8.4: scopes a connection can lack while still working.
const List<String> feishuBridgeOptionalScopes = [
  'im:resource',
  'im:message:readonly',
  'im:chat:readonly',
];

/// The queries added to the outbound-notes read so it also reports the
/// inbound read scope and the member-list scope.
const Map<String, String> feishuBridgeOutboundNotesQueries = {
  'readScope': '1',
  'membersScope': '1',
};

/// A 15-second read that must settle (the card's checks run one at a time).
const Duration feishuBridgeReadTimeout = Duration(seconds: 15);

/// The connection a form or a confirmation was opened for: registration and
/// connection epoch, as the server checks them.
typedef FeishuBridgeConnectionRef = ({
  String registrationId,
  int connectionEpoch,
});

/// A pair as the person saw it: unpair, pause and resume name it at that
/// epoch.
typedef FeishuBridgePairRef = ({String bindingId, int bindingEpoch});

/// Replace any of the three; an empty field keeps the stored value (it is
/// never sent).
class FeishuBridgeCredentialReplacement {
  const FeishuBridgeCredentialReplacement({
    this.appSecret,
    this.encryptKey,
    this.verificationToken,
  });

  final String? appSecret, encryptKey, verificationToken;

  Map<String, Object?> toBody(FeishuBridgeConnectionRef connection) => {
    'expectedRegistrationId': connection.registrationId,
    'expectedConnectionEpoch': connection.connectionEpoch,
    if (appSecret != null && appSecret!.isNotEmpty) 'appSecret': appSecret,
    if (encryptKey != null && encryptKey!.isNotEmpty) 'encryptKey': encryptKey,
    if (verificationToken != null && verificationToken!.isNotEmpty)
      'verificationToken': verificationToken,
  };
}

class FeishuBridgeCredentialStatus {
  const FeishuBridgeCredentialStatus({
    required this.purpose,
    required this.set,
    required this.updatedAt,
    required this.awaitingVerification,
  });

  /// feishu_app_secret | feishu_encrypt_key | feishu_verification_token
  final String purpose;
  final bool set;
  final String? updatedAt;

  /// Encrypt Key or Token replaced and not yet proven by a verified Feishu
  /// callback (1.2).
  final bool awaitingVerification;

  static const purposes = [
    'feishu_app_secret',
    'feishu_encrypt_key',
    'feishu_verification_token',
  ];

  static FeishuBridgeCredentialStatus parse(Object? data, String what) {
    final map = _map(data, what);
    return FeishuBridgeCredentialStatus(
      purpose: _enum(map['purpose'], '$what.purpose', purposes),
      set: _bool(map['set'], '$what.set'),
      updatedAt: _optString(map['updatedAt'], '$what.updatedAt'),
      awaitingVerification: _bool(
        map['awaitingVerification'],
        '$what.awaitingVerification',
      ),
    );
  }
}

class FeishuBridgeChannelPair {
  const FeishuBridgeChannelPair({
    required this.bindingId,
    required this.bindingEpoch,
    required this.raftChannelId,
    required this.feishuChatId,
    required this.state,
    required this.stateReason,
  });

  final String bindingId;
  final int bindingEpoch;
  final String raftChannelId;
  final String feishuChatId;

  /// active | paused | quarantined
  final String state;
  final String? stateReason;

  static FeishuBridgeChannelPair parse(Object? data, String what) {
    final map = _map(data, what);
    return FeishuBridgeChannelPair(
      bindingId: _string(map['bindingId'], '$what.bindingId'),
      bindingEpoch: _int(map['bindingEpoch'], '$what.bindingEpoch'),
      raftChannelId: _string(map['raftChannelId'], '$what.raftChannelId'),
      feishuChatId: _string(map['feishuChatId'], '$what.feishuChatId'),
      state: _enum(map['state'], '$what.state', const [
        'active',
        'paused',
        'quarantined',
      ]),
      stateReason: _optString(map['stateReason'], '$what.stateReason'),
    );
  }
}

class FeishuBridgeConnection {
  const FeishuBridgeConnection({
    required this.registrationId,
    required this.appId,
    required this.tenantName,
    required this.installState,
    required this.connectionEpoch,
    required this.callbackUrl,
    required this.callbackVerifiedAt,
    required this.credentials,
  });

  final String registrationId;
  final String appId;
  final String? tenantName;

  /// active | reauth_required
  final String installState;
  final int connectionEpoch;

  /// Managers only (null for members): where Feishu sends events, and
  /// whether it answered the challenge.
  final String? callbackUrl;
  final String? callbackVerifiedAt;

  /// Managers only (empty for members).
  final List<FeishuBridgeCredentialStatus> credentials;

  FeishuBridgeConnectionRef get ref =>
      (registrationId: registrationId, connectionEpoch: connectionEpoch);

  static FeishuBridgeConnection parse(Object? data, String what) {
    final map = _map(data, what);
    return FeishuBridgeConnection(
      registrationId: _string(map['registrationId'], '$what.registrationId'),
      appId: _string(map['appId'], '$what.appId'),
      tenantName: _optString(map['tenantName'], '$what.tenantName'),
      installState: _enum(map['installState'], '$what.installState', const [
        'active',
        'reauth_required',
      ]),
      connectionEpoch: _int(map['connectionEpoch'], '$what.connectionEpoch'),
      callbackUrl: _optString(map['callbackUrl'], '$what.callbackUrl'),
      callbackVerifiedAt: _optString(
        map['callbackVerifiedAt'],
        '$what.callbackVerifiedAt',
      ),
      credentials: [
        for (final (i, c) in _list(
          map['credentials'],
          '$what.credentials',
        ).indexed)
          FeishuBridgeCredentialStatus.parse(c, '$what.credentials[$i]'),
      ],
    );
  }
}

class FeishuBridgeProvisioningResponse {
  const FeishuBridgeProvisioningResponse({
    required this.viewer,
    required this.connection,
    required this.pairs,
    required this.outboundReady,
  });

  /// manager | member
  final String viewer;

  /// Null while this server has no active Feishu connection.
  final FeishuBridgeConnection? connection;

  /// A member sees only the pairs of channels they can open.
  final List<FeishuBridgeChannelPair> pairs;

  /// Managers only (F6b): whether this server can send to Feishu yet. A
  /// first enable waits for it; absent reads as false.
  final bool outboundReady;

  static FeishuBridgeProvisioningResponse parse(Object? data, String what) {
    final map = _map(data, what);
    final version = _int(map['protocolVersion'], '$what.protocolVersion');
    if (version != 1) {
      throw FormatException('$what.protocolVersion: unsupported $version');
    }
    final connection = map['connection'];
    return FeishuBridgeProvisioningResponse(
      viewer: _enum(map['viewer'], '$what.viewer', const ['manager', 'member']),
      connection: connection == null
          ? null
          : FeishuBridgeConnection.parse(connection, '$what.connection'),
      pairs: [
        for (final (i, p) in _list(map['pairs'], '$what.pairs').indexed)
          FeishuBridgeChannelPair.parse(p, '$what.pairs[$i]'),
      ],
      outboundReady: map['outboundReady'] == true,
    );
  }
}

class FeishuBridgeChat {
  const FeishuBridgeChat({
    required this.chatId,
    required this.name,
    required this.paired,
  });

  final String chatId;
  final String? name;
  final bool paired;
}

FeishuBridgeChat _chat(Map<String, dynamic> chat, String what) =>
    FeishuBridgeChat(
      chatId: _string(chat['chatId'], '$what.chatId'),
      name: _optString(chat['name'], '$what.name'),
      paired: _bool(chat['paired'], '$what.paired'),
    );

class FeishuBridgeChats {
  const FeishuBridgeChats({required this.chats});

  final List<FeishuBridgeChat> chats;

  static FeishuBridgeChats parse(Object? data, String what) {
    final map = _map(data, what);
    return FeishuBridgeChats(
      chats: [
        for (final (i, c) in _list(map['chats'], '$what.chats').indexed)
          _chat(_map(c, '$what.chats[$i]'), '$what.chats[$i]'),
      ],
    );
  }
}

class FeishuBridgeUnsentFiles {
  const FeishuBridgeUnsentFiles({
    required this.deliveryId,
    required this.raftChannelId,
    required this.files,
    required this.since,
  });

  final String deliveryId;
  final String raftChannelId;
  final int files;
  final String since;
}

class FeishuBridgeOutboundNotes {
  const FeishuBridgeOutboundNotes({
    required this.missingScopes,
    required this.unsentFiles,
  });

  final List<String> missingScopes;
  final List<FeishuBridgeUnsentFiles> unsentFiles;

  /// Files in the last 7 days that didn't reach Feishu.
  int get unsentFileCount => unsentFiles.fold(0, (total, e) => total + e.files);

  static FeishuBridgeOutboundNotes parse(Object? data, String what) {
    final map = _map(data, what);
    return FeishuBridgeOutboundNotes(
      missingScopes: [
        for (final (i, scope) in _list(
          map['missingScopes'],
          '$what.missingScopes',
        ).indexed)
          _enum(scope, '$what.missingScopes[$i]', feishuBridgeOptionalScopes),
      ],
      unsentFiles: [
        for (final (i, entry) in _list(
          map['unsentFiles'],
          '$what.unsentFiles',
        ).indexed)
          if (_map(entry, '$what.unsentFiles[$i]') case final file)
            FeishuBridgeUnsentFiles(
              deliveryId: _string(
                file['deliveryId'],
                '$what.unsentFiles[$i].deliveryId',
              ),
              raftChannelId: _string(
                file['raftChannelId'],
                '$what.unsentFiles[$i].raftChannelId',
              ),
              files: _int(file['files'], '$what.unsentFiles[$i].files'),
              since: _string(file['since'], '$what.unsentFiles[$i].since'),
            ),
      ],
    );
  }
}

class FeishuBridgePairCheckResult {
  const FeishuBridgePairCheckResult({
    required this.bindingId,
    required this.result,
  });

  final String bindingId;

  /// passed | enabled | external | bot_not_in_chat | unverified |
  /// state_changed | channel_unavailable | outbound_unavailable
  final String result;

  static const results = [
    'passed',
    'enabled',
    'external',
    'bot_not_in_chat',
    'unverified',
    'state_changed',
    'channel_unavailable',
    'outbound_unavailable',
  ];
}

class FeishuBridgePairCheckResponse {
  const FeishuBridgePairCheckResponse({
    required this.provisioning,
    required this.results,
  });

  final FeishuBridgeProvisioningResponse provisioning;
  final List<FeishuBridgePairCheckResult> results;

  static FeishuBridgePairCheckResponse parse(Object? data, String what) {
    final map = _map(data, what);
    return FeishuBridgePairCheckResponse(
      provisioning: FeishuBridgeProvisioningResponse.parse(
        map['provisioning'],
        '$what.provisioning',
      ),
      results: [
        for (final (i, r) in _list(map['results'], '$what.results').indexed)
          if (_map(r, '$what.results[$i]') case final entry)
            FeishuBridgePairCheckResult(
              bindingId: _string(
                entry['bindingId'],
                '$what.results[$i].bindingId',
              ),
              result: _enum(
                entry['result'],
                '$what.results[$i].result',
                FeishuBridgePairCheckResult.results,
              ),
            ),
      ],
    );
  }
}

class FeishuBridgeDeliveryIssue {
  const FeishuBridgeDeliveryIssue({
    required this.deliveryId,
    required this.bindingId,
    required this.bindingEpoch,
    required this.raftChannelId,
    required this.kind,
    required this.since,
    required this.providerAttempts,
    required this.leaseGeneration,
    required this.reason,
    required this.retryRequested,
    required this.skipRequested,
  });

  final String deliveryId;
  final String bindingId;
  final int bindingEpoch;
  final String raftChannelId;

  /// awaiting_authorization | outcome_unknown | failed
  final String kind;
  final String since;
  final int providerAttempts;
  final int leaseGeneration;
  final String? reason;
  final bool retryRequested;
  final bool skipRequested;

  static const kinds = ['awaiting_authorization', 'outcome_unknown', 'failed'];

  static FeishuBridgeDeliveryIssue parse(Object? data, String what) {
    final map = _map(data, what);
    return FeishuBridgeDeliveryIssue(
      deliveryId: _string(map['deliveryId'], '$what.deliveryId'),
      bindingId: _string(map['bindingId'], '$what.bindingId'),
      bindingEpoch: _int(map['bindingEpoch'], '$what.bindingEpoch'),
      raftChannelId: _string(map['raftChannelId'], '$what.raftChannelId'),
      kind: _enum(map['kind'], '$what.kind', kinds),
      since: _string(map['since'], '$what.since'),
      providerAttempts: _int(map['providerAttempts'], '$what.providerAttempts'),
      leaseGeneration: _int(map['leaseGeneration'], '$what.leaseGeneration'),
      reason: _optString(map['reason'], '$what.reason'),
      retryRequested: _bool(map['retryRequested'], '$what.retryRequested'),
      skipRequested: _bool(map['skipRequested'], '$what.skipRequested'),
    );
  }
}

class FeishuBridgeDeliveries {
  const FeishuBridgeDeliveries({
    required this.deliveries,
    required this.nextAfter,
  });

  final List<FeishuBridgeDeliveryIssue> deliveries;
  final String? nextAfter;

  static FeishuBridgeDeliveries parse(Object? data, String what) {
    final map = _map(data, what);
    return FeishuBridgeDeliveries(
      deliveries: [
        for (final (i, d) in _list(
          map['deliveries'],
          '$what.deliveries',
        ).indexed)
          FeishuBridgeDeliveryIssue.parse(d, '$what.deliveries[$i]'),
      ],
      nextAfter: _optString(map['nextAfter'], '$what.nextAfter'),
    );
  }
}

/// The Feishu card's client for `/im-bridges/feishu/provisioning`.
class FeishuBridgeProvisioningApi {
  const FeishuBridgeProvisioningApi(this.client);

  final RaftClient client;

  static const path = '/im-bridges/feishu/provisioning';

  FeishuBridgeProvisioningResponse _parse(Object? data) =>
      FeishuBridgeProvisioningResponse.parse(data, 'feishuBridge');

  /// `timeout`: a read that must settle (the card's checks run one at a
  /// time).
  Future<FeishuBridgeProvisioningResponse> load({Duration? timeout}) async =>
      _parse(await client.request('GET', path, receiveTimeout: timeout));

  Future<FeishuBridgeProvisioningResponse> connect({
    required String appId,
    required String appSecret,
    required String encryptKey,
    required String verificationToken,
  }) async => _parse(
    await client.post(
      '$path/credentials',
      data: {
        'appId': appId,
        'appSecret': appSecret,
        'encryptKey': encryptKey,
        'verificationToken': verificationToken,
      },
    ),
  );

  Future<FeishuBridgeProvisioningResponse> replaceCredentials(
    FeishuBridgeConnectionRef connection,
    FeishuBridgeCredentialReplacement replacement,
  ) async => _parse(
    await client.request(
      'PUT',
      '$path/credentials',
      data: replacement.toBody(connection),
    ),
  );

  Future<FeishuBridgeProvisioningResponse> disconnect(
    FeishuBridgeConnectionRef connection,
  ) async => _parse(
    await client.post(
      '$path/disconnect',
      data: {
        'expectedRegistrationId': connection.registrationId,
        'expectedConnectionEpoch': connection.connectionEpoch,
      },
    ),
  );

  Future<FeishuBridgeChats> listChats() async => FeishuBridgeChats.parse(
    await client.get('$path/chats'),
    'feishuBridgeChats',
  );

  /// Managers only: missing scopes and recent messages sent without some
  /// files (its own read, asking for the inbound and member-list scopes).
  Future<FeishuBridgeOutboundNotes> outboundNotes() async =>
      FeishuBridgeOutboundNotes.parse(
        await client.get(
          '$path/outbound-notes',
          query: feishuBridgeOutboundNotesQueries,
        ),
        'feishuBridgeOutboundNotes',
      );

  Future<FeishuBridgeProvisioningResponse> pair({
    required String raftChannelId,
    required String feishuChatId,
  }) async => _parse(
    await client.request(
      'PUT',
      '$path/channel-pairs',
      data: {'raftChannelId': raftChannelId, 'feishuChatId': feishuChatId},
    ),
  );

  /// [change]: unpair | pause | resume.
  Future<FeishuBridgeProvisioningResponse> changePair(
    String change,
    FeishuBridgePairRef pair,
  ) async {
    final body = {
      'bindingId': pair.bindingId,
      'expectedBindingEpoch': pair.bindingEpoch,
    };
    if (change == 'unpair') {
      return _parse(await client.delete('$path/channel-pairs', data: body));
    }
    return _parse(await client.post('$path/channel-pairs/$change', data: body));
  }

  Map<String, Object?> _pairCheckBody(
    FeishuBridgeConnectionRef connection,
    List<FeishuBridgePairRef> pairs,
  ) => {
    'expectedRegistrationId': connection.registrationId,
    'expectedConnectionEpoch': connection.connectionEpoch,
    'pairs': [
      for (final pair in pairs)
        {
          'bindingId': pair.bindingId,
          'expectedBindingEpoch': pair.bindingEpoch,
        },
    ],
  };

  /// F6b: check pairs waiting for their first enable; writes nothing.
  Future<FeishuBridgePairCheckResponse> preflight(
    FeishuBridgeConnectionRef connection,
    List<FeishuBridgePairRef> pairs,
  ) async => FeishuBridgePairCheckResponse.parse(
    await client.post(
      '$path/channel-pairs/preflight',
      data: _pairCheckBody(connection, pairs),
    ),
    'feishuBridgePairCheck',
  );

  /// F6b: their first enable, with the person's statement that Feishu
  /// approved im:message.group_msg.
  Future<FeishuBridgePairCheckResponse> enable(
    FeishuBridgeConnectionRef connection,
    List<FeishuBridgePairRef> pairs,
  ) async => FeishuBridgePairCheckResponse.parse(
    await client.post(
      '$path/channel-pairs/enable',
      data: {
        ..._pairCheckBody(connection, pairs),
        'groupMsgApprovalConfirmed': true,
      },
    ),
    'feishuBridgePairCheck',
  );

  /// F6d: a page of the outbound problems that wait on a person, from
  /// [after] (a page's `nextAfter`). A read that must settle.
  Future<FeishuBridgeDeliveries> listDeliveries(String? after) async =>
      FeishuBridgeDeliveries.parse(
        await client.request(
          'GET',
          after == null
              ? '$path/deliveries'
              : '$path/deliveries?after=${Uri.encodeQueryComponent(after)}',
          receiveTimeout: feishuBridgeReadTimeout,
        ),
        'feishuBridgeDeliveries',
      );

  /// F6d: a person's decision on exactly the head the page showed, with its
  /// risk acknowledged. [decision]: retry | skip.
  Future<void> decideDelivery(
    String decision,
    FeishuBridgeDeliveryIssue issue,
  ) async {
    await client.post(
      '$path/deliveries/$decision',
      data: {
        'deliveryId': issue.deliveryId,
        'bindingId': issue.bindingId,
        'bindingEpoch': issue.bindingEpoch,
        'expectedProviderAttempts': issue.providerAttempts,
        'expectedKind': issue.kind,
        'expectedLeaseGeneration': issue.leaseGeneration,
        if (decision == 'retry')
          'duplicateRiskAcknowledged': true
        else
          'dataLossAcknowledged': true,
      },
    );
  }
}

/// The server's public refusal codes (routes/feishuBridge.ts REFUSALS), each
/// with Raft's own sentence (English catalog key).
const Map<String, String> _feishuBridgeErrorMessages = {
  'feishu_bridge_not_authorized':
      'Only a server owner or admin can change the Feishu connection.',
  'feishu_bridge_request_invalid':
      "Some values aren't valid. Check each field and try again.",
  'feishu_bridge_disabled':
      "The Feishu bridge isn't turned on for this server.",
  'feishu_credentials_invalid': "Feishu didn't accept this App ID and App Secret. Check them in the Feishu developer console and enter them again.",
  'feishu_bot_disabled': "The app's bot isn't on. Turn on the bot in the Feishu developer console, publish a version, and try again.",
  'feishu_permission_missing': 'The app is missing a permission. Add the permissions from step 1, publish a version, and try again.',
  'feishu_app_already_registered': 'This Feishu app is already used by another Raft server. Create a new Feishu app for this server.',
  'feishu_app_reserved_elsewhere': 'This Feishu app is already used by another Raft server. Create a new Feishu app for this server.',
  'feishu_already_connected':
      'This server is already connected to a Feishu app. Refresh to see it.',
  'feishu_not_connected': "This server isn't connected to Feishu anymore. Refresh to see the current state.",
  'feishu_reauth_required':
      'Feishu no longer accepts the App Secret. Replace it to continue.',
  'feishu_state_changed': 'The Feishu connection changed while you were editing it. Refresh and try again.',
  'feishu_channel_unavailable': "This Raft channel can't be paired. Choose a public or private channel you can open.",
  'channel_already_bridged': 'This Raft channel is already paired with another chat. Unpair it first, or choose another channel.',
  'feishu_chat_unavailable': "This Feishu group can't be paired. Add the bot to it, and make sure it's a group inside your organization.",
  'feishu_chat_already_paired': 'This Feishu group is already paired with another Raft channel. Unpair it there first, or choose another group.',
  'feishu_credentials_rate_limited':
      'Too many requests. Wait a few minutes, then try again.',
  'feishu_pair_check_rate_limited':
      'Too many requests. Wait a few minutes, then try again.',
  'feishu_bot_not_in_chat':
      "The bot isn't in this group. Add it back in Feishu, then select Resume.",
  'feishu_membership_unverified':
      "Couldn't check whether the bot is in the group. Try again.",
  'feishu_callback_unverified': "Feishu hasn't verified the callback URL with the current Encrypt Key and Verification Token yet. Save the URL in the Feishu developer console again, then try again.",
  'feishu_outbound_unavailable':
      "Can't enable yet. If this doesn't clear, contact Raft support.",
  'feishu_provider_unavailable':
      "Couldn't reach Feishu. Try again in a moment.",
  'feishu_bridge_unavailable':
      'The Feishu connection is unavailable right now. Try again in a moment.',
};

const String _feishuBridgeGenericError =
    "That didn't work. Try again in a moment.";
const String _feishuBridgeRateLimited =
    'Too many requests. Wait a few minutes, then try again.';

/// Refusals that mean the form was made for a state that is gone: the card
/// reads the state again.
const Set<String> _feishuBridgeStaleFormCodes = {
  'feishu_state_changed',
  'feishu_not_connected',
  'feishu_already_connected',
};

/// A refusal's public code, or null.
String? feishuBridgeRefusalCode(Object error) =>
    error is RaftApiException ? error.code : null;

/// The form was made for a connection that changed (as opposed to a conflict
/// with another owner of the app or group).
bool isFeishuBridgeStaleForm(Object error) {
  final code = feishuBridgeRefusalCode(error);
  return code != null && _feishuBridgeStaleFormCodes.contains(code);
}

/// The server no longer counts this person as an owner or admin of the
/// server.
bool isFeishuBridgeAuthorityRefused(Object error) =>
    feishuBridgeRefusalCode(error) == 'feishu_bridge_not_authorized';

/// Reading the state was refused for want of access: no longer an owner,
/// admin or member who may read it, or no longer in the server. Not a passing
/// failure.
bool isFeishuBridgeAccessRefused(Object error) {
  final code = feishuBridgeRefusalCode(error);
  return code == 'feishu_bridge_not_authorized' || code == 'not_server_member';
}

/// A 429's `Retry-After`, in seconds, when the server sent one.
int? feishuBridgeRetryAfterSeconds(Object error) {
  if (error is! RaftApiException || error.status != 429) return null;
  final retryAfter = error.retryAfter;
  if (retryAfter == null ||
      retryAfter.isNegative ||
      retryAfter == Duration.zero) {
    return null;
  }
  return (retryAfter.inMilliseconds / 1000).ceil();
}

/// Raft's own sentence for a failed request, from the refusal's code only:
/// the server's text is never shown and nothing from the request is echoed.
String feishuBridgeErrorMessageId(Object error) {
  if (error is! RaftApiException) return _feishuBridgeGenericError;
  final code = feishuBridgeRefusalCode(error);
  if (code != null && _feishuBridgeErrorMessages.containsKey(code)) {
    return _feishuBridgeErrorMessages[code]!;
  }
  if (error.status == 429) return _feishuBridgeRateLimited;
  return _feishuBridgeGenericError;
}
