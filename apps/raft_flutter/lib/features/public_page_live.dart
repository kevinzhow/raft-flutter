import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';

bool serverPublicPageLive(WorkspaceController w) {
  final current = w.server;
  if (current == null) return false;
  final listed = w.servers.where((s) => s.id == current.id).firstOrNull;
  return (listed ?? current).json['publicPageLive'] == true;
}

bool channelOnPublicPage(WorkspaceController w, RaftChannel channel) =>
    channel.type == 'channel' &&
    channel.visitorVisible &&
    !channel.archived &&
    serverPublicPageLive(w);

Widget? channelPublicLeading(
  BuildContext context,
  WorkspaceController w,
  RaftChannel channel,
) {
  if (!channelOnPublicPage(w, channel)) return null;
  final t = RaftTokens.of(context);
  final selected = w.section == 'chat' && w.channel?.id == channel.id;
  final dimmed = !selected && !channel.joined;
  return RaftPublicChannelMark(
    size: 16,
    color: dimmed
        ? t.colors['foreground-placeholder']
        : t.colors['foreground-icon'],
  );
}
