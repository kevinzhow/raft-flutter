import 'dart:collection';

import 'package:uuid/uuid.dart';

import 'wire_fields.dart';
import 'wire_helpers.dart';

class RaftRecord {
  RaftRecord(Map<String, dynamic> value)
    : json = UnmodifiableMapView(Map.of(value));
  final Map<String, dynamic> json;
  String string(String key, [String fallback = '']) =>
      json[key]?.toString() ?? fallback;
  String get id => string('id');
  String firstNonEmpty(Iterable<String> keys, [String fallback = '']) {
    for (final k in keys) {
      final v = json[k]?.toString();
      if (v != null && v.isNotEmpty) return v;
    }
    return fallback;
  }

  String get name => firstNonEmpty(const ['displayName', 'name']);
  bool flag(String key) => json[key] == true;
}

class RaftChannel extends RaftRecord {
  RaftChannel(super.value);
  String get type => string('type', 'channel');
  String get description => string('description');
  bool get archived => json['archivedAt'] != null;
  String get peerLabel => firstNonEmpty(const [
    'peerDisplayName',
    'peerName',
    'displayName',
    'name',
  ]);
  String? get bridgeProvider => switch (json['bridge']) {
    {'provider': final String p} => p,
    _ => null,
  };
  bool get joined =>
      json['joined'] == true ||
      json['isJoined'] == true ||
      json['membership'] != null ||
      type == 'dm';
  RaftNotificationLevel? get notificationLevel =>
      RaftNotificationLevel.parse(json['notificationLevel']);
  bool get visitorVisible =>
      json['visitorVisible'] == true ||
      !json.containsKey('visitorVisible') && json['guestVisible'] == true;
  bool? get hasExternalRelation => flagOf(json['hasExternalRelation']);
  String? get loungeAgentId => nonEmpty(json['loungeAgentId']);
  bool get canPost => json['canPost'] != false;
  ({String channelId, bool joined, int unreadCount, int mentionCount})?
  get lounge => switch (json['lounge']) {
    {'channelId': final String id} && final Map l when id.isNotEmpty => (
      channelId: id,
      joined: l['joined'] == true,
      unreadCount: countOf(l['unreadCount']),
      mentionCount: countOf(l['mentionCount']),
    ),
    _ => null,
  };
  RaftChannelBridge? get bridge => switch (json['bridge']) {
    {'provider': final String _} && final Map b => RaftChannelBridge(
      Map.from(b),
    ),
    _ => null,
  };
}

extension type RaftChannelBridge(Map<String, dynamic> json) {
  String get provider => textOf(json['provider']);
  String get providerConversationId => textOf(json['providerConversationId']);
  String get state => str(json['state']) ?? 'active';
  String? get stateReason => str(json['stateReason']);
  Map? get _out => json['outbound'] is Map ? json['outbound'] as Map : null;
  String? get outboundStatus => str(_out?['status']);
  String? get outboundReason => str(_out?['reason']);
  String? get outboundDetail => str(_out?['detail']);
  DateTime? get outboundSince => isoTime(_out?['since']);
  String? get installState => str(json['installState']);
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
  String? get threadId => str(json['threadId']);
  BigInt get seq => BigInt.tryParse(string('seq')) ?? BigInt.zero;
  DateTime? get createdAt => DateTime.tryParse(string('createdAt'));
  DateTime? get updatedAt => DateTime.tryParse(string('updatedAt'));
  DateTime? get deletedAt => DateTime.tryParse(string('deletedAt'));
  bool get retracted => nonEmpty(json['deletedAt']) != null;
  List<Map<String, dynamic>> get attachments => mapList(json['attachments']);
}

class Session {
  Session({
    required this.accessToken,
    required this.refreshToken,
    String? installationId,
    this.refreshAttemptId,
    this.cachedUser,
  }) : installationId =
           installationId ?? 'ari_${const Uuid().v4().replaceAll('-', '')}';
  final String accessToken, refreshToken, installationId;
  final String? refreshAttemptId;
  final Map<String, dynamic>? cachedUser;

  Session withAttempt(String attempt) => Session(
    accessToken: accessToken,
    refreshToken: refreshToken,
    installationId: installationId,
    refreshAttemptId: attempt,
    cachedUser: cachedUser,
  );

  Session withCachedUser(Map<String, dynamic>? user) => Session(
    accessToken: accessToken,
    refreshToken: refreshToken,
    installationId: installationId,
    refreshAttemptId: refreshAttemptId,
    cachedUser: user,
  );

  static Session? tryFromJson(Map json) {
    final access = nonEmpty(json['accessToken']),
        refresh = nonEmpty(json['refreshToken']);
    if (access == null || refresh == null) return null;
    return Session.fromJson(Map<String, dynamic>.from(json));
  }

  factory Session.fromJson(Map<String, dynamic> json) => Session(
    accessToken: json['accessToken'] as String,
    refreshToken: json['refreshToken'] as String,
    installationId: json['installationId'] as String?,
    refreshAttemptId: json['refreshAttemptId'] as String?,
    cachedUser: asMap(json['user']),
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
