import 'dart:collection';

import 'package:uuid/uuid.dart';

import 'wire_fields.dart';

/// Keeps the wire contract intact, including projections newer than this client.
class RaftRecord {
  RaftRecord(Map<String, dynamic> value)
    : json = UnmodifiableMapView(Map.of(value));
  final Map<String, dynamic> json;
  String string(String key, [String fallback = '']) =>
      json[key]?.toString() ?? fallback;
  String get id => string('id');

  /// First non-empty string among [keys] (Web's `a || b || c`). A null and an
  /// empty string both mean "missing"; `string(k, fallback)` only skips null.
  String firstNonEmpty(Iterable<String> keys, [String fallback = '']) {
    for (final key in keys) {
      final value = json[key]?.toString();
      if (value != null && value.isNotEmpty) return value;
    }
    return fallback;
  }

  /// Web shows `displayName || name`; a stored empty displayName must not blank the title.
  String get name => firstNonEmpty(const ['displayName', 'name']);
  bool flag(String key) => json[key] == true;
}

class RaftChannel extends RaftRecord {
  RaftChannel(super.value);
  String get type => string('type', 'channel');
  String get description => string('description');
  bool get archived => json['archivedAt'] != null;

  List<RaftChannelJointServer>? get jointServers {
    final rows = json['jointServers'];
    if (rows is! List) return null;
    return [
      for (final row in rows.whereType<Map>())
        RaftChannelJointServer(Map<String, dynamic>.from(row)),
    ];
  }

  /// DM label as Web shows it: `peerDisplayName || peerName || name`.
  String get peerLabel => firstNonEmpty(const [
    'peerDisplayName',
    'peerName',
    'displayName',
    'name',
  ]);

  /// `bridge.provider` of a bridged channel (`slack`), else null.
  String? get bridgeProvider => switch (json['bridge']) {
    {'provider': final String provider} => provider,
    _ => null,
  };
  bool get joined =>
      json['joined'] == true ||
      json['isJoined'] == true ||
      json['membership'] != null ||
      type == 'dm';

  /// The member's explicit notification level here; null = the default
  /// (also from an older server).
  RaftNotificationLevel? get notificationLevel =>
      RaftNotificationLevel.parse(json['notificationLevel']);

  /// Signed-out visitors of the server's public page can read it. Older
  /// servers (and v1.24, for one release) send the `guestVisible` mirror.
  bool get visitorVisible =>
      json['visitorVisible'] == true ||
      !json.containsKey('visitorVisible') && json['guestVisible'] == true;

  /// The channel has a Guest or an open external invite. Sent only to its
  /// own server's non-guest members; null when the row did not say.
  bool? get hasExternalRelation => switch (json['hasExternalRelation']) {
    final bool value => value,
    _ => null,
  };

  /// Agent Lounge v0: the agent this channel is the Lounge of.
  String? get loungeAgentId => switch (json['loungeAgentId']) {
    final String id when id.isNotEmpty => id,
    _ => null,
  };

  /// Agent Lounge v0: false = may read, not post. Absent = may post.
  bool get canPost => json['canPost'] != false;

  /// Agent Lounge v0, on an agent DM row: that agent's Lounge, once it exists.
  ({String channelId, bool joined, int unreadCount, int mentionCount})?
  get lounge => switch (json['lounge']) {
    {'channelId': final String channelId} && final Map lounge
        when channelId.isNotEmpty =>
      (
        channelId: channelId,
        joined: lounge['joined'] == true,
        unreadCount: (lounge['unreadCount'] as num?)?.toInt() ?? 0,
        mentionCount: (lounge['mentionCount'] as num?)?.toInt() ?? 0,
      ),
    _ => null,
  };

  /// A bridged channel's binding (`bridge`), null when it is not bridged.
  RaftChannelBridge? get bridge => switch (json['bridge']) {
    {'provider': final String _} && final Map bridge => RaftChannelBridge(
      Map<String, dynamic>.from(bridge),
    ),
    _ => null,
  };
}

/// `Channel.bridge` (web store/channelStore.ts at v1.24.0): the Slack binding
/// and, while Raft messages for Slack are held, why.
extension type RaftChannelBridge(Map<String, dynamic> json) {
  String get provider => json['provider'] as String? ?? '';
  String get providerConversationId =>
      json['providerConversationId'] as String? ?? '';

  /// `active`, `paused` or `quarantined`.
  String get state => json['state'] as String? ?? 'active';

  /// Why sync stopped; present only while the binding is not active.
  String? get stateReason => json['stateReason'] as String?;

  /// `waiting` or `stalled` while Raft messages for Slack are held, else null.
  String? get outboundStatus => switch (json['outbound']) {
    {'status': final String status} => status,
    _ => null,
  };

  /// While waiting: `connection`, `credentials`, `configuration`,
  /// `invite_app`, `reauthorize`, `unarchive` or `check_channel`.
  String? get outboundReason => switch (json['outbound']) {
    {'reason': final String reason} => reason,
    _ => null,
  };

  /// Why Raft cannot yet confirm the held message reached Slack.
  String? get outboundDetail => switch (json['outbound']) {
    {'detail': final String detail} => detail,
    _ => null,
  };
  DateTime? get outboundSince => switch (json['outbound']) {
    {'since': final String since} => DateTime.tryParse(since),
    _ => null,
  };

  /// The installation's state, present only while it is not active.
  String? get installState => json['installState'] as String?;
}

class RaftChannelJointServer extends RaftRecord {
  RaftChannelJointServer(super.value);

  String get serverId => string('serverId');
  String get serverName => string('serverName');
  String get serverSlug => string('serverSlug');
  String? get serverAvatarUrl => json['serverAvatarUrl'] as String?;
  String? get role => json['role'] as String?;
  String get status => string('status');
  bool? get isCurrentServer => json['isCurrentServer'] as bool?;
  String? get plan => json['plan'] as String?;
  String? get channelName => json['channelName'] as String?;
}

class RaftMessage extends RaftRecord {
  RaftMessage(super.value);
  String get channelId => string('channelId');
  String get content => string('content');
  String get author => string(
    'senderDisplayName',
    string('senderName', string('senderType', 'System')),
  );
  String get senderId => string('senderId');
  String? get threadId => json['threadId'] as String?;
  BigInt get seq => BigInt.tryParse(string('seq')) ?? BigInt.zero;
  DateTime? get createdAt => DateTime.tryParse(string('createdAt'));

  /// Absent from older servers.
  DateTime? get updatedAt => DateTime.tryParse(string('updatedAt'));

  /// When this message was last edited, else null (server 1.63,
  /// #proj-chat:#55; Web messageMutation.ts `editedAtOf`). An empty or
  /// unparseable value is no edit.
  DateTime? get editedAt => DateTime.tryParse(string('editedAt'));

  /// When this message was deleted, else null. RFC 077 set it when the owner
  /// retracted what their assistant sent; server 1.63 (#proj-chat:#55) sets it
  /// for an author's own delete too, with `deletedBy` saying which.
  DateTime? get deletedAt => DateTime.tryParse(string('deletedAt'));
  bool get retracted => switch (json['deletedAt']) {
    final String at => at.isNotEmpty,
    _ => false,
  };

  /// Who deleted this message, as the server says (`deletedBy`, server 1.63);
  /// null when it is not deleted or the server did not say.
  MessageDeletedBy? get deletedBy => retracted
      ? switch (json['deletedBy']) {
          'author' => MessageDeletedBy.author,
          'owner' => MessageDeletedBy.owner,
          _ => null,
        }
      : null;

  /// When the edit and delete window of this message closes, in server time
  /// (server 1.63 puts it on every row); null when the server sent none.
  DateTime? get mutableUntil => DateTime.tryParse(string('mutableUntil'));

  /// The body revision an author's edit or delete puts on the copies it sends
  /// (1 = never edited). Lists do not carry it, so null is "unknown", not 1.
  BigInt? get bodyRevision => readBodyRevision(json['bodyRevision']);

  /// This reader hid the message and it kept its place because its thread has
  /// replies (#proj-chat:#65, server #18123): the row is the server's
  /// placeholder, carrying only id, channelId, seq, threadId, createdAt and an
  /// empty content, so it has no sender of any kind. Older servers never send
  /// it.
  bool get hiddenForMe => json['hiddenForMe'] == true;

  /// The row shows one muted line in place of its body, because it was deleted
  /// ([retracted]) or this reader hid it ([hiddenForMe]) (Web MessageItem's
  /// own `retracted`).
  bool get deletedPlaceholder => retracted || hiddenForMe;
  List<Map<String, dynamic>> get attachments =>
      ((json['attachments'] as List?) ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
}

/// Who deleted a message: its author, or (RFC 077) the owner who retracted
/// what their assistant sent for them.
enum MessageDeletedBy { author, owner }

final _bodyRevisionText = RegExp(r'^[1-9][0-9]{0,18}$');

/// A message body revision as the server writes it: a positive whole number,
/// as a string of at most 19 digits or a plain integer (Web
/// `bodyRevisionOf`). Anything else is null.
BigInt? readBodyRevision(Object? value) => switch (value) {
  final int n when n > 0 => BigInt.from(n),
  final String s when _bodyRevisionText.hasMatch(s) => BigInt.parse(s),
  _ => null,
};

class Session {
  Session({
    required this.accessToken,
    required this.refreshToken,
    String? installationId,
    this.refreshAttemptId,
    this.cachedUser,
  }) : installationId =
           installationId ?? 'ari_${const Uuid().v4().replaceAll('-', '')}';
  final String accessToken;
  final String refreshToken;
  final String installationId;
  final String? refreshAttemptId;
  final Map<String, dynamic>? cachedUser;
  Session withAttempt(String attempt) => Session(
    accessToken: accessToken,
    refreshToken: refreshToken,
    installationId: installationId,
    refreshAttemptId: attempt,
    cachedUser: cachedUser,
  );

  /// A sign-in answer's session, or null when it carries no tokens (a
  /// two-step verification challenge, or a shape this client cannot read).
  static Session? tryFromJson(Map json) {
    final access = json['accessToken'], refresh = json['refreshToken'];
    if (access is! String || access.isEmpty) return null;
    if (refresh is! String || refresh.isEmpty) return null;
    return Session.fromJson(Map<String, dynamic>.from(json));
  }

  factory Session.fromJson(Map<String, dynamic> json) => Session(
    accessToken: json['accessToken'] as String,
    refreshToken: json['refreshToken'] as String,
    installationId: json['installationId'] as String?,
    refreshAttemptId: json['refreshAttemptId'] as String?,
    cachedUser: json['user'] is Map
        ? Map<String, dynamic>.from(json['user'])
        : null,
  );
  Map<String, dynamic> toJson() => {
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'installationId': installationId,
    if (refreshAttemptId != null) 'refreshAttemptId': refreshAttemptId,
    if (cachedUser != null) 'user': cachedUser,
  };
  @override
  String toString() => 'Session(redacted)';
}
