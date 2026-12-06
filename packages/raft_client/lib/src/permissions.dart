import 'models.dart';

/// Raft shared serverPermissions.ts at the pinned reference revision.
const raftServerCapabilities = <String>{
  // v1.33 split the one create capability in two
  // (shared/src/serverPermissions.ts:178-205). `createChannels` stays as the
  // retired union of them, which is what the wire still carries for a reader
  // of the old key.
  'createPublicChannels',
  'createPrivateChannels',
  'createChannels',
  'editChannelMetadata',
  'archiveChannels',
  'deleteChannels',
  'changeChannelVisibility',
  'manageVisitorAccess',
  'federateChannels',
  'joinPublicChannels',
  'addChannelMembers',
  'removeChannelMembers',
  'changeChannelMemberRoles',
  'viewMembers',
  'inviteMembers',
  'removeMembers',
  'changeMemberRoles',
  'viewServerProfile',
  'viewServerSettings',
  'editServerSettings',
  'manageIntegrations',
  'manageExternalAuth',
  'rotateServerSecrets',
  'viewAgents',
  'createAgents',
  'editAgents',
  'controlAgentRuntime',
  'stopAgents',
  'resetAgentWorkspace',
  'deleteAgents',
  'migrateAgents',
  'issueAgentCredentials',
  'viewMachines',
  'registerMachines',
  'editMachines',
  'controlComputers',
  'removeMachines',
  'rotateMachineKeys',
  'assignTasks',
  'deleteAnyTask',
  'viewBilling',
  'manageBilling',
  'manageSso',
  // Exporting the server's public channels out of Raft: owner only, like
  // `manageSso`; an admin is not granted it.
  'exportServerData',
};
const _memberCapabilities = <String>{
  'viewServerProfile',
  'createPublicChannels',
  'createPrivateChannels',
  'createChannels',
  'joinPublicChannels',
  'addChannelMembers',
  'viewMembers',
  'viewAgents',
  'controlAgentRuntime',
  'viewMachines',
  'assignTasks',
};
const _channelManagementCapabilities = <String>{
  'editChannelMetadata',
  'archiveChannels',
  'deleteChannels',
  'changeChannelVisibility',
  'manageVisitorAccess',
  'federateChannels',
  'addChannelMembers',
  'removeChannelMembers',
  'changeChannelMemberRoles',
};
bool raftCan(
  String? role,
  String capability, {
  Map? channelCapabilities,
  String? channelType,
}) {
  if (!raftServerCapabilities.contains(capability)) return false;
  if (_channelManagementCapabilities.contains(capability)) {
    if (channelCapabilities != null) {
      return channelCapabilities[capability] == true;
    }
    if (channelType == 'joint' || channelType == 'dm') return false;
  }
  return switch (role) {
    'owner' => true,
    'admin' =>
      capability != 'manageBilling' &&
          capability != 'manageSso' &&
          capability != 'exportServerData',
    'member' => _memberCapabilities.contains(capability),
    _ => false,
  };
}

bool raftCanReadAdmittedConversation(String? role) =>
    const {'owner', 'admin', 'member', 'guest'}.contains(role);

bool raftCanInWorkspace(
  String? role,
  String capability, {
  RaftChannel? channel,
}) {
  if (capability == 'viewChannel') return raftCanReadAdmittedConversation(role);
  final projection = channel?.json['channelCapabilities'];
  return raftCan(
    role,
    capability,
    channelCapabilities: projection is Map ? projection : null,
    channelType: channel?.type,
  );
}

bool raftCanProjectedChannel(RaftChannel channel, String capability) {
  final projection = channel.json['channelCapabilities'];
  return _channelManagementCapabilities.contains(capability) &&
      projection is Map &&
      projection[capability] == true;
}

/// Web canWriteTasksInChannel (taskChannelWrite.ts): nobody is a member of an
/// Agent Lounge, so `canPost` alone decides there. No row is a "no": the
/// callers here pass null for a channel that is gone (deleted, or this account
/// removed from it); a row still loading is the caller's to wait for.
bool raftCanWriteTaskChannel(String? role, RaftChannel? channel) =>
    raftCanReadAdmittedConversation(role) &&
    channel != null &&
    _taskChannelWritable(role, channel);

bool _taskChannelWritable(String? role, RaftChannel channel) =>
    (channel.joined || channel.loungeAgentId != null) &&
    !channel.archived &&
    channel.json['deletedAt'] == null &&
    channel.canPost &&
    (role != 'guest' ||
        channel.name != 'all' &&
            (const {'channel', 'private'}.contains(channel.type) ||
                channel.type == 'joint' &&
                    channel.string('jointRole') == 'host'));

bool raftAuthorizeTaskWrite({
  required bool canWriteChannel,
  required Object? readOnlyReason,
}) => canWriteChannel && readOnlyReason == null;
