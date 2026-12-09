import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/channel_conversion_observations.dart';
import '../data/workspace_controller.dart';
import 'channel_joint_section_actions.dart';

/// `MAX_JOINT_CHANNEL_SERVERS` of @botiverse/raft-shared.
const maxJointChannelServers = 30;

/// The servers a joint channel row lists: `jointServers`, else the single
/// legacy peer (`jointPeer*`), else none.
List<Map<String, dynamic>> jointServerRows(RaftChannel channel) {
  final listed = channel.jointServers;
  if (listed != null && listed.isNotEmpty) {
    return [for (final row in listed) Map.of(row.json)];
  }
  final peerId = channel.string('jointPeerServerId');
  final peerSlug = channel.string('jointPeerServerSlug');
  if (peerId.isEmpty && peerSlug.isEmpty) return const [];
  return [
    {
      'serverId': peerId.isEmpty ? peerSlug : peerId,
      'serverName': channel.firstNonEmpty(const [
        'jointPeerServerName',
        'jointPeerServerSlug',
      ], 'Guest server'),
      'serverSlug': peerSlug,
      'status': channel.string('jointPeerStatus') == 'pending'
          ? 'pending'
          : 'active',
    },
  ];
}

Widget? privateChannelConnectRow(
  BuildContext context,
  WorkspaceController workspace,
  RaftChannel channel, {
  required bool disabled,
}) {
  if (channel.type != 'private' ||
      channelConversionUnsettled(
        workspace.client,
        workspace.server?.id,
        channel,
      )) {
    return null;
  }
  final choices = jointConnectRows(workspace, channel);
  if (!choices.any((row) => row.eligible)) return null;
  return RaftListRow(
    key: const ValueKey('channel-settings-other-servers'),
    variant: RaftListRowVariant.plain,
    interactive: false,
    children: [
      const RaftListRowBody(
        children: [
          RaftListRowTitle('Connect your servers'),
          RaftListRowDescription('Not connected', wrap: true),
        ],
      ),
      RaftButton(
        key: const ValueKey('channel-settings-other-servers-connect'),
        label: raftText(context, 'Connect'),
        uiSize: RaftButtonSize.md,
        uiVariant: RaftButtonVariant.outline,
        disabled: disabled,
        onPressed: () =>
            showJointConnectDialog(context, workspace, channel, choices),
      ),
    ],
  );
}

class ChannelJointSection extends StatelessWidget {
  const ChannelJointSection({
    super.key,
    required this.controller,
    required this.channelId,
  });

  final WorkspaceController controller;
  final String channelId;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final channel = controller.channels
          .where((row) => row.id == channelId)
          .firstOrNull;
      if (channel == null ||
          channel.type != 'joint' ||
          channelConversionUnsettled(
            controller.client,
            controller.server?.id,
            channel,
          )) {
        return const SizedBox.shrink();
      }
      final choices = jointConnectRows(controller, channel);
      final canConnect = choices.any((row) => row.eligible);
      final rows = jointServerRows(channel);
      final canDisconnect =
          jointHostExternal(channel) &&
          channel.jointServers?.isNotEmpty == true &&
          raftCanProjectedChannel(channel, 'federateChannels');
      return RaftChannelJointSectionView(
        servers: [
          for (final server in [
            ...rows.where((row) => row['role'] == 'host'),
            ...rows.where((row) => row['role'] != 'host'),
          ])
            RaftJointServerRow(
              name: '${server['serverName'] ?? ''}',
              slug: '${server['serverSlug'] ?? ''}',
              active: server['status'] == 'active',
              isCurrent:
                  server['isCurrentServer'] == true ||
                  server['serverId'] == controller.server?.id,
              role: server['role'] as String?,
              action:
                  canDisconnect &&
                      server['status'] == 'active' &&
                      server['role'] != 'host' &&
                      server['isCurrentServer'] != true &&
                      server['serverId'] is String &&
                      server['serverId'] != controller.server?.id
                  ? RaftButton(
                      key: ValueKey('joint-disconnect-${server['serverId']}'),
                      glyph: RaftGlyph.unplug,
                      uiSize: RaftButtonSize.iconMd,
                      uiVariant: RaftButtonVariant.ghost,
                      tooltip: raftText(context, 'Disconnect server'),
                      onPressed: () => confirmJointServerDisconnect(
                        context,
                        controller,
                        channel,
                        server['serverId'] as String,
                        '${server['serverName'] ?? server['serverSlug'] ?? ''}',
                      ),
                    )
                  : null,
            ),
        ],
        headerAction: canConnect
            ? JointConnectMenu(
                workspace: controller,
                channel: channel,
                rows: choices,
              )
            : null,
        maxServers: maxJointChannelServers,
      );
    },
  );
}
