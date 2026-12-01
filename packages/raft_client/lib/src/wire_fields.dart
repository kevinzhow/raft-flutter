import 'wire_helpers.dart';

enum RaftNotificationLevel {
  byDefault('default'),
  all('all'),
  mentions('mentions'),
  none('none');

  const RaftNotificationLevel(this.wire);
  final String wire;
  static RaftNotificationLevel? parse(Object? v) =>
      byWire(values, (l) => l.wire, v);
}

extension type RaftCreatorSummary(Map<String, dynamic> json) {
  String get type => textOf(json['type']);
  String get id => textOf(json['id']);
  String get name => nonEmpty(json['displayName']) ?? textOf(json['name']);
  String? get avatarUrl => nonEmpty(json['avatarUrl']);
}

extension type RaftReadinessFact(Map<String, dynamic> json) {
  String get resourceKind => textOf(asMap(json['resource'])?['kind']);
  Map<String, dynamic> get resource => asMap(json['resource']) ?? const {};
  String get code => textOf(json['code']);
  String get behaviour => textOf(json['behaviour']);
  DateTime? get since => epochMs(json['since']);
  DateTime? get until => epochMs(json['until']);
  Map<String, dynamic> get params => asMap(json['params']) ?? const {};
}

extension type RaftReadiness(Map<String, dynamic> json) {
  static const behaviours = {'blocked', 'waiting', 'advisory'};
  String get state => oneOf(json['state'], behaviours) ?? 'ready';
  bool get ready => state == 'ready';
  RaftReadinessFact? get primary => switch (asMap(json['primary'])) {
    final f? => RaftReadinessFact(f),
    null => null,
  };
  String? get scope =>
      oneOf(json['scope'], const {'server', 'computer', 'agent'});
  String? get actor => oneOf(json['actor'], const {
    'server_admin',
    'computer_owner',
    'agent_owner',
  });
  String? get actorName => nonEmpty(json['actorName']);
  String? get action => oneOf(json['action'], const {
    'sign_in',
    'verify_account',
    'update_computer',
    'fix',
  });
  List<RaftReadinessFact> get also => [
    for (final f in mapList(json['also'])) RaftReadinessFact(f),
  ];
  Map<String, RaftReadiness> get runtimes => {
    for (final MapEntry(:key, :value)
        in (asMap(json['runtimes']) ?? const {}).entries)
      if (asMap(value) case final chain?) key: RaftReadiness(chain),
  };
}

extension type RaftAgentRuntimeError(Map<String, dynamic> json) {
  static const codes = {
    'usage_limit',
    'billing',
    'model_unavailable',
    'auth_required',
    'network_timeout',
    'input_too_large',
    'message_too_large',
  };
  String get message => textOf(json['message']);
  String? get code => oneOf(json['code'], codes);
  DateTime? get at => isoTime(json['at']);
  String? get launchId => nonEmpty(json['launchId']);
  bool get actionRequired => json['actionRequired'] == true;
  String? get requiredAction =>
      oneOf(json['requiredAction'], const {'user_reauth', 'user_model_access'});
  String? get occurrenceId => nonEmpty(json['occurrenceId']);
  String? get daemonInstanceId => nonEmpty(json['daemonInstanceId']);
  int? get clientSeq => intOf(json['clientSeq']);
  String? get recoveryLaunchId => nonEmpty(json['recoveryLaunchId']);
}

extension type RaftAgentFields(Map<String, dynamic> json) {
  String? get assistantOwnerUserId => nonEmpty(json['assistantOwnerUserId']);
  bool get personalAssistant => assistantOwnerUserId != null;
  DateTime? get assistantPausedAt => isoTime(json['assistantPausedAt']);
  ({String id, String name})? get assistantPausedBy => switch (asMap(
    json['assistantPausedBy'],
  )) {
    {'id': final String id, 'name': final String name} => (id: id, name: name),
    _ => null,
  };
  String? get blockedReason => nonEmpty(json['blockedReason']);
  RaftReadiness? get readiness => switch (asMap(json['readiness'])) {
    final v? => RaftReadiness(v),
    null => null,
  };
  bool? get modelDefaultsReported =>
      flagOf(asMap(json['modelLimits'])?['defaultsReported']);
  String? get managedByAppInstallId => nonEmpty(json['managedByAppInstallId']);
  ({
    String clientId,
    String name,
    String? logoUrl,
    String? description,
    String? botStatusText,
  })?
  get managedByApp => switch (asMap(json['managedByApp'])) {
    {'clientId': final String clientId, 'name': final String name} &&
        final app =>
      (
        clientId: clientId,
        name: name,
        logoUrl: nonEmpty(app['logoUrl']),
        description: nonEmpty(app['description']),
        botStatusText: nonEmpty(app['botStatusText']),
      ),
    _ => null,
  };
  bool get inMemberLists =>
      json['deletedAt'] == null &&
      json['inMemberLists'] != false &&
      !personalAssistant;
  RaftAgentRuntimeError? get lastRuntimeError =>
      switch (asMap(json['lastRuntimeError'])) {
        final e? => RaftAgentRuntimeError(e),
        null => null,
      };
}

extension type RaftChannelHumanFields(Map<String, dynamic> json) {
  String? get role => nonEmpty(json['role']);
  String? get serverRole => nonEmpty(json['serverRole']);
  String? get channelRole => nonEmpty(json['channelRole']);
  bool? get inViewerServer => flagOf(json['inViewerServer']);
  bool? get canRemoveFromChannel => flagOf(json['canRemoveFromChannel']);
}

extension type RaftServerMemberFields(Map<String, dynamic> json) {
  ({
    String? serverId,
    String? serverName,
    String? serverSlug,
    List<({String id, String name, String slug})> servers,
    bool? inViewerServer,
  })?
  get roster => switch (asMap(json['roster'])) {
    final r? => (
      serverId: nonEmpty(r['serverId']),
      serverName: nonEmpty(r['serverName']),
      serverSlug: nonEmpty(r['serverSlug']),
      servers: [
        for (final s in mapList(r['servers']))
          if (s case {
            'id': final String id,
            'name': final String name,
            'slug': final String slug,
          })
            (id: id, name: name, slug: slug),
      ],
      inViewerServer: flagOf(r['inViewerServer']),
    ),
    null => null,
  };
}

const raftThemeIds = {
  'raft',
  'boring',
  'bots',
  'critters',
  'space',
  'desk',
  'food',
  'quest',
  'weather',
  'plants',
  'spooky',
};

extension type RaftServerFields(Map<String, dynamic> json) {
  String? get theme => oneOf(json['theme'], raftThemeIds);
  bool get themeDecor => json['themeDecor'] == true;
}

typedef RaftShortcutCombo = ({
  String key,
  bool mod,
  bool ctrl,
  bool alt,
  bool shift,
});

extension type RaftUserFields(Map<String, dynamic> json) {
  String get composerSendKey =>
      json['composerSendKey'] == 'mod_enter' ? 'mod_enter' : 'enter';
  List<String>? get railTabOrder => strListOrNull(json['railTabOrder']);
  Map<String, List<RaftShortcutCombo>>? get shortcutOverrides =>
      switch (asMap(json['shortcutOverrides'])) {
        final overrides? => {
          for (final MapEntry(:key, :value) in overrides.entries)
            key: [
              for (final c in mapList(value))
                if (nonEmpty(c['key']) case final k?)
                  (
                    key: k,
                    mod: c['mod'] == true,
                    ctrl: c['ctrl'] == true,
                    alt: c['alt'] == true,
                    shift: c['shift'] == true,
                  ),
            ],
        },
        null => null,
      };
  String? get assistantOtterShortcut =>
      nonEmpty(json['assistantOtterShortcut']);
  bool get usedDesktopAppRecently => json['usedDesktopAppRecently'] == true;
}

extension type RaftTaskFields(Map<String, dynamic> json) {
  String? get sourceMessageId => nonEmpty(json['sourceMessageId']);
  bool? get sourceRecorded => flagOf(json['sourceRecorded']);
  String? get sourceSenderType => oneOf(json['sourceSenderType'], const {
    'user',
    'agent',
    'external_projection',
  });
  String? get sourceSenderId => nonEmpty(json['sourceSenderId']);
  int get conversationReplyCount => intOf(json['conversationReplyCount']) ?? 0;
  bool get conversationAnchored => json['conversationAnchored'] == true;
  String? get conversationChannelId => nonEmpty(json['conversationChannelId']);
  bool? get conversationFollowed => flagOf(json['conversationFollowed']);
  String? get hostMessageId => nonEmpty(json['hostMessageId']);
  DateTime? get lastActivityAt => isoTime(json['lastActivityAt']);
  DateTime? get activityAt =>
      isoTime(json['activityAt']) ??
      lastActivityAt ??
      isoTime(json['updatedAt']);
  String? get createdByHandle => nonEmpty(json['createdByHandle']);
}

extension type RaftFollowedThreadFields(Map<String, dynamic> json) {
  String get conversationKind =>
      json['conversationKind'] == 'task' ? 'task' : 'thread';
  RaftNotificationLevel? get notificationLevel =>
      RaftNotificationLevel.parse(json['notificationLevel']);
  bool? get parentInHistory => flagOf(json['parentInHistory']);
  bool? get repliesInHistory => flagOf(json['repliesInHistory']);
  String? get taskTitle => nonEmpty(json['taskTitle']);
  String? get sourceMessageId => nonEmpty(json['sourceMessageId']);
  DateTime? get sourceMessageCreatedAt =>
      isoTime(json['sourceMessageCreatedAt']);
}

extension type RaftActionCardFields(Map<String, dynamic> json) {
  String get actionType => textOf(asMap(json['action'])?['type']);
  String? get requesterUserId => nonEmpty(json['requesterUserId']);
  String? get requesterAgentId => nonEmpty(json['requesterAgentId']);
  String? get seatOutcomeKind => nonEmpty(asMap(json['seatOutcome'])?['kind']);
  Map<String, dynamic>? get seatOutcomeJson => asMap(json['seatOutcome']);
  DateTime? get expiresAt => isoTime(json['expiresAt']);
  DateTime? get withdrawnAt => isoTime(json['withdrawnAt']);
  Map<String, dynamic>? get presentationCard =>
      asMap(asMap(json['presentation'])?['card']);
}

extension type RaftExternalAuthorFields(Map<String, dynamic> json) {
  String get identityKind =>
      json['identityKind'] == 'anonymous' ? 'anonymous' : 'provider_actor';
  String? get profileDisplayName => nonEmpty(json['profileDisplayName']);
  String? get profileAvatarUrl => nonEmpty(json['profileAvatarUrl']);
  String? get appName => nonEmpty(json['appName']);
  bool get profileUnresolved => json['profileFallback'] == 'unresolved';
}

extension type RaftMachineFields(Map<String, dynamic> json) {
  String? get userId => nonEmpty(json['userId']);
  String? get ownerUserId => nonEmpty(json['ownerUserId']);
  RaftCreatorSummary? get owner => switch (asMap(json['owner'])) {
    final o? => RaftCreatorSummary(o),
    null => null,
  };
  String? get hostProvider => nonEmpty(json['hostProvider']);
  String? get osRelease => nonEmpty(json['osRelease']);
  String? get deviceClass => nonEmpty(json['deviceClass']);
  String? get sameMachineGroup => nonEmpty(json['sameMachineGroup']);
  DateTime? get credentialExposureFoundAt =>
      isoTime(json['credentialExposureFoundAt']);
  ({int availableBytes, int totalBytes})? get memoryStatus =>
      switch (asMap(json['memoryStatus'])) {
        {'availableBytes': final a, 'totalBytes': final t}
            when (intOf(a) ?? -1) >= 0 &&
                (intOf(t) ?? 0) > 0 &&
                intOf(a)! <= intOf(t)! =>
          (availableBytes: intOf(a)!, totalBytes: intOf(t)!),
        _ => null,
      };
  String? get installerRepairHint => oneOf(
    asMap(json['installerRepairHint'])?['reason'],
    const {'unrecovered_operation'},
  );
  ({String reason, String minVersion, DateTime? enforcedAt, bool enforced})?
  get versionGate => switch (asMap(json['versionGate'])) {
    {'reason': final String reason, 'minVersion': final String minVersion} &&
        final g =>
      (
        reason: reason,
        minVersion: minVersion,
        enforcedAt: isoTime(g['enforcedAt']),
        enforced: g['enforced'] == true,
      ),
    _ => null,
  };
  RaftReadiness? get readiness => switch (asMap(json['readiness'])) {
    final v? => RaftReadiness(v),
    null => null,
  };
  ({int count, int waitingAgents, DateTime? waitingUntil})? get attention =>
      switch (asMap(json['attention'])) {
        final a? => (
          count: intOf(a['count']) ?? 0,
          waitingAgents: intOf(a['waitingAgents']) ?? 0,
          waitingUntil: epochMs(a['waitingUntil']),
        ),
        null => null,
      };
}

extension type RaftBillingEntitlementFields(Map<String, dynamic> json) {
  String? get appsumoTier => nonEmpty(asMap(json['appsumo'])?['tier']);
  ({DateTime endsAt, DateTime graceEndsAt, bool inGrace, int seatQuantity})?
  get prepaid => switch (asMap(json['prepaid'])) {
    final p?
        when isoTime(p['endsAt']) != null &&
            isoTime(p['graceEndsAt']) != null =>
      (
        endsAt: isoTime(p['endsAt'])!,
        graceEndsAt: isoTime(p['graceEndsAt'])!,
        inGrace: p['inGrace'] == true,
        seatQuantity: intOf(p['seatQuantity']) ?? 0,
      ),
    _ => null,
  };
}
