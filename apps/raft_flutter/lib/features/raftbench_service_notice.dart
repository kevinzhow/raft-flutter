import '../data/workspace_controller.dart';

bool isRaftbenchServiceDm(WorkspaceController w) {
  final channel = w.channel;
  if (channel == null || channel.type != 'dm') return false;
  final peer = channel.json['peerId'];
  return channel.json['peerType'] == 'agent' &&
      peer is String &&
      w.services.entityDirectory.agent(peer)?['raftbenchService'] == true;
}
