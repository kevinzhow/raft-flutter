library;

bool isRemoteJointAgent(Map agent, String? currentServerId) {
  final serverId = agent['serverId'];
  return currentServerId != null &&
      currentServerId.isNotEmpty &&
      serverId is String &&
      serverId.isNotEmpty &&
      serverId != currentServerId;
}

bool isChannelSummaryAgent(Map agent) =>
    agent['profileProjection'] == 'channel_summary';

bool isBoundedPublicAgent(Map agent, String? currentServerId) =>
    isRemoteJointAgent(agent, currentServerId) || isChannelSummaryAgent(agent);

String? agentSourceServerLabel(Map agent, String? currentServerId) {
  if (!isRemoteJointAgent(agent, currentServerId)) return null;
  for (final key in const ['serverName', 'serverSlug']) {
    final value = agent[key];
    if (value is String && value.isNotEmpty) return value;
  }
  return null;
}

bool agentCreatorIsCurrentUser(Map agent, String? currentUserId) =>
    currentUserId != null &&
    currentUserId.isNotEmpty &&
    agent['creatorType'] == 'user' &&
    agent['creatorId'] == currentUserId;

bool canViewAgentPrivateSurfaces(
  Map agent,
  String? currentUserId,
  bool capability,
) => capability || agentCreatorIsCurrentUser(agent, currentUserId);

({bool canControlAgentRuntime, bool canStopAgent, bool canResetAgentWorkspace})
agentRuntimePermissions({
  required Map agent,
  required String? currentUserId,
  required bool controlAgentRuntime,
  required bool stopAgents,
  required bool resetAgentWorkspace,
  required bool external,
  bool boundedPublic = false,
}) {
  final managed = !boundedPublic && !external;
  final control =
      managed &&
      canViewAgentPrivateSurfaces(agent, currentUserId, controlAgentRuntime);
  return (
    canControlAgentRuntime: control,
    canStopAgent:
        control &&
        canViewAgentPrivateSurfaces(agent, currentUserId, stopAgents),
    canResetAgentWorkspace:
        managed &&
        canViewAgentPrivateSurfaces(agent, currentUserId, resetAgentWorkspace),
  );
}

({bool start, bool stop, bool restartReset}) agentRuntimeControls({
  required bool canControl,
  required bool canStop,
  required bool isOnline,
  required bool computerOffline,
  required bool stoppedByPerson,
}) => (
  start: canControl && !isOnline && !computerOffline,
  stop:
      canControl &&
      canStop &&
      (isOnline || (computerOffline && !stoppedByPerson)),
  restartReset: restartResetOffered(canControl, computerOffline),
);

bool restartResetOffered(bool canControl, bool computerOffline) =>
    canControl && !computerOffline;

bool isAgentComputerOffline(Map agent, List<Map>? machines) {
  final id = agent['machineId'];
  if (id is! String || id.isEmpty || machines == null) return false;
  return machines.where((m) => m['id'] == id).firstOrNull?['status'] ==
      'offline';
}

bool canStopThisAgentTurn({
  required Map agent,
  required String? currentUserId,
  required bool controlAgentRuntime,
  required bool boundedPublic,
  required bool external,
  bool isAssistant = false,
  bool isAssistantOwner = false,
  bool isServerAdmin = false,
}) {
  final hosted = agent['hostedRuntime'];
  final canStopTurn =
      !boundedPublic &&
      (!external || (hosted is Map && hosted['state'] == 'active')) &&
      canViewAgentPrivateSurfaces(agent, currentUserId, controlAgentRuntime);
  return canStopTurn && (!isAssistant || isAssistantOwner || isServerAdmin);
}

bool canStopSubagentsOf({
  required Map agent,
  required bool controlAgentRuntime,
}) =>
    controlAgentRuntime &&
    agent['deletedAt'] == null &&
    const {'codex', 'claude', 'kimi-sdk', 'qoder'}.contains(agent['runtime']);

class AgentProfileAccess {
  const AgentProfileAccess({
    required this.boundedPublic,
    required this.canManage,
    required this.canViewPrivate,
    required this.canControlRuntime,
    required this.sourceServerLabel,
    this.canStopHostedTurn = false,
    this.canStopAgent = false,
  });

  final bool boundedPublic;
  final bool canManage;
  final bool canViewPrivate;
  final bool canControlRuntime;

  final bool canStopAgent;

  final bool canStopHostedTurn;
  final String? sourceServerLabel;
}

AgentProfileAccess agentProfileAccess({
  required Map agent,
  required String? currentServerId,
  required String? currentUserId,
  required bool editAgents,
  required bool controlAgentRuntime,
  required bool external,
  bool stopAgents = false,
}) {
  final bounded = isBoundedPublicAgent(agent, currentServerId);
  final canManage =
      !bounded && canViewAgentPrivateSurfaces(agent, currentUserId, editAgents);
  final canViewPrivate =
      !bounded && canViewAgentPrivateSurfaces(agent, currentUserId, canManage);
  final permissions = agentRuntimePermissions(
    agent: agent,
    currentUserId: currentUserId,
    controlAgentRuntime: controlAgentRuntime,
    stopAgents: stopAgents,
    resetAgentWorkspace: false,
    external: external,
    boundedPublic: bounded,
  );
  final canControl = permissions.canControlAgentRuntime;
  return AgentProfileAccess(
    canStopAgent: permissions.canStopAgent,
    boundedPublic: bounded,
    canManage: canManage,
    canViewPrivate: canViewPrivate,
    canControlRuntime: canControl,
    canStopHostedTurn: canStopThisAgentTurn(
      agent: agent,
      currentUserId: currentUserId,
      controlAgentRuntime: controlAgentRuntime,
      boundedPublic: bounded,
      external: external,
    ),
    sourceServerLabel: agentSourceServerLabel(agent, currentServerId),
  );
}

bool isCustomAgentAvatar(String? avatarUrl) =>
    avatarUrl != null &&
    avatarUrl.isNotEmpty &&
    !avatarUrl.startsWith('pixel:');
