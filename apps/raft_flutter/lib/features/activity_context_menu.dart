import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

const activityContextMenuPlacement = Size(184, 96);

enum ActivityContextAction { toggleRead, done, follow, unfollow, mute, unmute }

bool canToggleActivityRowRead(Map<String, dynamic> row) {
  if (row['kind'] == 'object') return ((row['unreadCount'] as num?) ?? 0) > 0;
  return row['kind'] != 'thread' || row['isFollowing'] != false;
}

bool canToggleActivityMute(RaftChannel? channel) {
  if (channel == null) return false;
  if (channel.type == 'dm') {
    return channel.json['activityMuteSupported'] == true ||
        channel.flag('activityMuted');
  }
  return const ['channel', 'private', 'joint'].contains(channel.type) &&
      channel.json['joined'] == true;
}

Widget buildActivityContextMenu(
  BuildContext context,
  Map<String, dynamic> row, {
  required VoidCallback onDismiss,
  required ValueChanged<ActivityContextAction> onAction,
  bool? unread,
  RaftChannel? muteChannel,
}) {
  final thread = row['kind'] == 'thread';
  final following = row['isFollowing'] != false;
  unread ??= (row['unreadCount'] as num? ?? 0) > 0;
  final mutable = row['kind'] == 'channel' || row['kind'] == 'dm';
  muteChannel = mutable ? muteChannel : null;
  final muted = muteChannel?.flag('activityMuted') == true;
  return RaftMessageContextMenu(
    width: activityContextMenuPlacement.width,
    onDismiss: onDismiss,
    sections: [
      [
        if (canToggleActivityRowRead(row))
          RaftMessageContextMenuItem(
            label: raftText(
              context,
              unread ? 'Mark as read' : 'Mark as unread',
            ),
            icon: raftMessageMenuIcon(
              unread
                  ? RaftGlyph.messageSquareCheck
                  : RaftGlyph.messageSquareDot,
            ),
            key: const ValueKey('activity-menu-toggle-read'),
            onPressed: () => onAction(ActivityContextAction.toggleRead),
          ),
        RaftMessageContextMenuItem(
          label: raftText(context, 'Mark as Done'),
          icon: raftMessageMenuIcon(RaftGlyph.check),
          key: const ValueKey('activity-menu-done'),
          onPressed: () => onAction(ActivityContextAction.done),
        ),
        if (thread)
          RaftMessageContextMenuItem(
            label: raftText(context, following ? 'Unfollow' : 'Follow'),
            icon: raftMessageMenuIcon(
              following ? RaftGlyph.unfollowThread : RaftGlyph.followThread,
            ),
            key: const ValueKey('activity-menu-follow'),
            onPressed: () => onAction(
              following
                  ? ActivityContextAction.unfollow
                  : ActivityContextAction.follow,
            ),
          ),
        if (canToggleActivityMute(muteChannel))
          RaftMessageContextMenuItem(
            label: raftText(
              context,
              muted ? 'Unmute Activity' : 'Mute Activity',
            ),
            icon: raftMessageMenuIcon(
              muted ? RaftGlyph.bell : RaftGlyph.bellOff,
            ),
            key: const ValueKey('activity-menu-mute'),
            onPressed: () => onAction(
              muted ? ActivityContextAction.unmute : ActivityContextAction.mute,
            ),
          ),
      ],
    ],
  );
}
