import '../data/workspace_controller.dart';

String? liveAgentDmPeerAvatarUrl(
  WorkspaceController w,
  Map<String, dynamic> dm,
) {
  final peerId = dm['peerId'];
  final live = peerId is String && peerId.isNotEmpty
      ? w.services.entityDirectory.agent(peerId)
      : null;
  final value = live == null ? dm['peerAvatarUrl'] : live['avatarUrl'];
  return value is String && value.isNotEmpty ? value : null;
}
