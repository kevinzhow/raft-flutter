import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import 'create_channel_dialog.dart';
import 'public_avatar_url.dart';

String? agentAvatarWithDirectory(Map? directory, String? rosterAvatarUrl) {
  final live = directory?['avatarUrl'];
  return live is String && live.isNotEmpty ? live : rosterAvatarUrl;
}

class ChannelCandidateAvatar extends StatelessWidget {
  const ChannelCandidateAvatar({
    super.key,
    required this.candidate,
    required this.avatarContext,
    this.humanPlaceholder = false,
    this.origin,
    this.presence,
    this.extent,
  });
  final ChannelMemberCandidate candidate;
  final RaftMountedAvatarContext avatarContext;
  final bool humanPlaceholder;
  final String? origin;
  final RaftAvatarPresence? presence;
  final double? extent;
  @override
  Widget build(BuildContext context) {
    final agent = candidate.kind == 'agent';
    final url = candidate.avatarUrl;
    final pixel = agent && url != null && url.startsWith('pixel:')
        ? url.substring(6)
        : null;
    final uploaded = pixel == null && origin != null
        ? raftPublicAvatarUrl(origin!, url)
        : null;
    return RaftMountedAvatarFrame(
      name: candidate.label,
      avatarContext: avatarContext,
      extent: extent,
      identity: agent
          ? RaftMountedAvatarIdentity.agent
          : RaftMountedAvatarIdentity.human,
      presence: presence,
      child: agent
          ? RaftAvatarContent(
              name: candidate.label,
              kind: RaftAvatarContentKind.agent,
              pixelKey: pixel,
              uploadedUrl: uploaded,
            )
          : !agent && !humanPlaceholder && uploaded != null
          ? RaftAvatarContent(name: candidate.label, uploadedUrl: uploaded)
          : null,
    );
  }
}
