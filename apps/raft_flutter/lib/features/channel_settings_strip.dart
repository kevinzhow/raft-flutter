import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import 'channel_form_fields.dart';
import 'create_channel_dialog.dart' show ChannelMemberCandidate;

String channelMembersSummary(
  BuildContext context, {
  required int humans,
  required int agents,
  int slack = 0,
}) {
  if (Localizations.localeOf(context).languageCode == 'zh') {
    return slack > 0
        ? raftFormat(
            context,
            '{humans} humans · {agents} agents · {slack} Slack',
            {'humans': humans, 'agents': agents, 'slack': slack},
          )
        : raftFormat(context, '{humans} humans · {agents} agents', {
            'humans': humans,
            'agents': agents,
          });
  }
  final base =
      '$humans ${humans == 1 ? 'human' : 'humans'} · '
      '$agents ${agents == 1 ? 'agent' : 'agents'}';
  return slack > 0 ? '$base · $slack Slack' : base;
}

RaftStripMember slackStripMember(
  BuildContext context,
  Map<String, dynamic> member, {
  String? origin,
  double? extent,
}) {
  final name = '${member['displayName'] ?? ''}';
  return RaftStripMember(
    label: raftFormat(context, '{name} (Slack)', {'name': name}),
    avatar: ChannelCandidateAvatar(
      candidate: ChannelMemberCandidate(
        kind: 'human',
        id: '${member['id']}',
        name: name,
        avatarUrl: member['avatarUrl'] as String?,
      ),
      avatarContext: RaftMountedAvatarContext.panelHeader,
      origin: origin,
      extent: extent,
    ),
  );
}
