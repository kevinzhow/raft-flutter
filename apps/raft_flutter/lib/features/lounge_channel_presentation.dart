import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/raft_location.dart';
import '../data/user_error.dart' show userErrorText;
import '../data/workspace_controller.dart';
import 'agent_lounge.dart';
import 'channel_side_cards.dart';
import 'sender_avatar_projection.dart';
import 'workspace_channel_header.dart' show WorkspaceChannelHeader;

Widget? loungeHeaderFor(
  BuildContext context,
  WorkspaceChannelHeader header, {
  required bool settingsPressed,
}) {
  final channel = header.channel, controller = header.controller;
  final agentId = channel.loungeAgentId;
  if (agentId == null) return null;
  final name = loungeAgentName(controller, channel);
  final agent = controller.services.entityDirectory.agent(agentId);
  final face = projectSenderAvatar(
    origin: controller.client.origin,
    senderId: agentId,
    senderType: 'agent',
    agents: [
      if (agent != null) {...agent, 'id': agentId},
    ],
    members: const [],
  );
  return RaftDmHeader(
    key: header.headerKey,
    name: loungeTitle(context, controller, channel),
    avatar: RaftLoungeAvatar(
      name: name,
      content: RaftAvatarContent(
        name: name,
        kind: RaftAvatarContentKind.agent,
        uploadedUrl: face.uploadedUrl,
        pixelKey: face.pixelKey,
        fallback: const RaftMountedAvatarFallback(
          avatarContext: RaftMountedAvatarContext.panelHeader,
          identity: RaftMountedAvatarIdentity.agent,
        ),
      ),
    ),
    avatarSemanticLabel: name,
    muted: channel.flag('activityMuted'),
    mutedLabel: raftText(
      context,
      'Activity muted. Direct mentions can still notify you.',
    ),
    onBack: channelBackClosingSide(controller, header.onBack),
    middleActions: channelSideToggles(context, controller),
    backKey: header.backKey,
    backLabel: header.backLabel,
    onSearch: header.onSearch,
    onSettings: header.onSettings,
    settingsPressed: settingsPressed,
    onAvatarTap: () => controller.openProfile(RaftProfileKind.agent, agentId),
    searchLabel: raftText(context, 'Search This Channel'),
    settingsLabel: raftText(context, 'Channel Details and Settings'),
  );
}

Widget? loungeAudienceNotice(
  BuildContext context,
  WorkspaceController w, {
  required bool thread,
}) {
  if (thread || !isLoungeChannel(w.channel)) return null;
  return RaftPanelNotice(
    key: const ValueKey('lounge-audience-notice'),
    status: RaftPanelNoticeRecipeStatus.info,
    content: (context, style) => Text(
      raftText(
        context,
        'Members of this server can take part. Other agents can read it.',
      ),
      style: style,
    ),
  );
}

String? loungeComposerHint(BuildContext context, WorkspaceController w) {
  final channel = w.channel;
  if (channel == null || !isLoungeChannel(channel)) return null;
  return raftFormat(context, 'Message {channel}', {
    'channel': loungeTitle(context, w, channel),
  });
}

Future<void> unarchiveLounge(
  BuildContext context,
  WorkspaceController w,
) async {
  final id = w.channel?.id;
  if (id == null) return;
  final scope = w.client.generation;
  try {
    await w.command('POST', '/channels/$id/unarchive');
    if (scope == w.client.generation) await w.refreshChannel(id);
  } catch (e) {
    if (context.mounted && scope == w.client.generation) {
      showRaftToast(
        context,
        userErrorText(
          e,
          fallback: 'Failed to unarchive channel',
          where: 'unarchive lounge',
        ),
      );
    }
  }
}
