import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/source_server_unread.dart';
import '../data/workspace_controller.dart';
import 'public_avatar_url.dart';
import 'workspace_desktop_window.dart';

List<RaftServerMenuRow> serverMenuRows(
  BuildContext context,
  WorkspaceController w, {
  required int? Function(String serverId) activityCountOf,
  required SourceServerUnreadStore serverUnread,
  required void Function(RaftRecord server) onSelect,
}) => [
  for (final server in w.servers)
    RaftServerMenuRow(
      id: server.id,
      name: server.name,
      slug: server.string('slug'),
      avatarUrl: raftPublicAvatarUrl(
        w.client.origin,
        server.json['avatarUrl'] as String?,
      ),
      current: server.id == w.server?.id,
      publicPageLive: server.json['publicPageLive'] == true,
      activityUnreadCount: activityCountOf(server.id),
      pushMuted: serverUnread[server.id]?.pushMuted ?? false,
      onSelected: () => onSelect(server),
      onAuxiliary: serverWindowAction(context, w, server),
      onOpenWindow: nativeServerWindowAction(context, w, server),
    ),
];

class ServerMenuActions {
  const ServerMenuActions({this.join, required this.choose, this.invite});
  final RaftMenuEntry? join;
  final RaftMenuEntry choose;
  final RaftServerMenuAction? invite;
  List<RaftMenuEntry> get all => [?join, choose, ?invite];
}

ServerMenuActions serverMenuActions(
  BuildContext context,
  WorkspaceController w, {
  required bool joiningCommunity,
  required VoidCallback onJoinCommunity,
  required VoidCallback? onChoose,
  required VoidCallback onInvite,
}) => ServerMenuActions(
  join: w.servers.any((server) => server.string('slug') == 'community')
      ? null
      : RaftMenuEntry(
          label: raftText(context, 'Join community'),
          glyph: RaftGlyph.plus,
          onPressed: joiningCommunity ? null : onJoinCommunity,
        ),
  choose: RaftMenuEntry(
    label: raftText(context, 'Switch or create server'),
    glyph: RaftGlyph.plus,
    onPressed: onChoose,
  ),
  invite: w.can('inviteMembers')
      ? RaftServerMenuAction(
          tone: RaftServerMenuActionTone.invite,
          label: raftText(context, 'Invite human'),
          glyph: RaftGlyph.userPlus,
          onPressed: onInvite,
        )
      : null,
);

bool otherServerUnread(
  WorkspaceController w,
  int? Function(String serverId) activityCountOf,
) => w.servers.any(
  (s) => s.id != w.server?.id && (activityCountOf(s.id) ?? 0) > 0,
);
