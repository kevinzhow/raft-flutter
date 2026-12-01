import 'dart:convert';

import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';

bool serverTaskBelongs(
  WorkspaceController controller,
  Map<String, dynamic> task,
) {
  if (!raftTaskStatuses.contains(task['status'])) return false;
  final type = task['channelType'];
  if (type is String && !const {'channel', 'private', 'joint'}.contains(type)) {
    return false;
  }
  final channel = [
    ...controller.channels,
    ...controller.dms,
  ].where((item) => item.id == task['channelId']).firstOrNull;
  return channel == null || controller.can('viewChannel', resource: channel);
}

String? serverTaskChannelName(
  WorkspaceController controller,
  Object? channelId,
) {
  if (channelId is! String) return null;
  return [
    ...controller.channels,
    ...controller.dms,
  ].where((item) => item.id == channelId).firstOrNull?.name;
}

String serverTaskIdentity(WorkspaceController controller) => jsonEncode([
  controller.client.origin,
  controller.client.generation,
  controller.client.user?.id,
  controller.client.serverId,
  controller.server?.id,
  controller.server?.string('role'),
  'tasks',
  null,
]);
