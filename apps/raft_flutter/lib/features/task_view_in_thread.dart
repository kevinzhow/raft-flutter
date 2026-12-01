import 'dart:async';

import '../data/raft_location.dart';
import '../data/raft_navigation_history.dart';
import '../data/workspace_controller.dart';

bool taskHasThreadToView(WorkspaceController w, Map<String, dynamic> task) {
  final channelId = task['channelId'], messageId = task['messageId'];
  if (task['isLegacy'] == true ||
      channelId is! String ||
      channelId.isEmpty ||
      messageId is! String ||
      messageId.isEmpty) {
    return false;
  }
  final channel = [
    ...w.channels,
    ...w.dms,
  ].where((c) => c.id == channelId).firstOrNull;
  return (task['channelType'] ?? channel?.type) != 'thread';
}

Future<void> viewTaskInThread(
  WorkspaceController w,
  Map<String, dynamic> task, {
  required bool compact,
  required void Function() closeTask,
}) async {
  if (!taskHasThreadToView(w, task)) return;
  final channelId = task['channelId'] as String;
  final messageId = task['messageId'] as String;
  final threadChannelId = task['threadChannelId'];
  final channel = [
    ...w.channels,
    ...w.dms,
  ].where((c) => c.id == channelId).firstOrNull;
  if (channel == null || !w.can('viewChannel', resource: channel)) return;
  if (!compact) closeTask();
  w.navigation.navigate(
    RaftLocation.at(
      serverSlug: w.location.serverSlug,
      route: channel.type == 'dm' ? RaftRoute.dm : RaftRoute.channel,
      entityId: channelId,
      query: {'thread': '$channelId:$messageId', 'msg': messageId},
    ),
    kind: compact ? RaftNavigationKind.replace : RaftNavigationKind.push,
  );
  w.channel = channel;
  await Future.wait([
    w.openThreadIdentity(
      parentChannelId: channelId,
      parentMessageId: messageId,
      initialThreadChannelId: threadChannelId is String
          ? threadChannelId
          : null,
      navigate: false,
    ),
    w.selectChannel(channel, navigate: false, preserveThread: true),
  ]);
}
