// The external side of the channel overflow members strip
// (ChannelOverflowMenu.tsx `MembersStrip`): the count line and the avatar
// tiles for the bridge participants that are shown beside, never inside, the
// Raft roster.
import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import 'channel_form_fields.dart';
import 'create_channel_dialog.dart' show ChannelMemberCandidate;

/// Web `ExternalMembersWording`: a bridged channel's external members are
/// named by the chat app they come from. Slack keeps its words, Feishu gets
/// its own, and anything else — a provider Raft does not name, or a roster
/// that somehow mixes two — reads as external.
enum ExternalMembersWording { slack, feishu, external }

/// Web `externalMembersWording`: the provider the server attached to each
/// member. A channel is bridged to one chat app, so its members agree; if they
/// ever don't, the wording stays neutral.
ExternalMembersWording externalMembersWording(
  Iterable<Map<String, dynamic>> members,
) {
  final providers = {for (final m in members) '${m['provider'] ?? ''}'};
  if (providers.length != 1) return ExternalMembersWording.external;
  return switch (providers.single) {
    'slack' => ExternalMembersWording.slack,
    'feishu' => ExternalMembersWording.feishu,
    _ => ExternalMembersWording.external,
  };
}

/// Web `EXTERNAL_MEMBERS_SUMMARY_ID`. Slack's line keeps the `{slack}` slot it
/// was written with and the other two read `{external}`, exactly as upstream's
/// do, so the summary passes both names with the same count the way
/// `MembersStrip` does.
const _externalSummaries = {
  ExternalMembersWording.slack:
      '{humans} humans · {agents} agents · {slack} Slack',
  ExternalMembersWording.feishu:
      '{humans} humans · {agents} agents · {external} Feishu',
  ExternalMembersWording.external:
      '{humans} humans · {agents} agents · {external} external',
};

/// `message.chatPanel.overflow.membersSummary` / `...membersSummaryWith*`.
/// The external clause appears only when the channel has such participants.
String channelMembersSummary(
  BuildContext context, {
  required int humans,
  required int agents,
  int external = 0,
  ExternalMembersWording wording = ExternalMembersWording.slack,
}) {
  if (Localizations.localeOf(context).languageCode == 'zh') {
    return external > 0
        ? raftFormat(context, _externalSummaries[wording]!, {
            'humans': humans,
            'agents': agents,
            'slack': external,
            'external': external,
          })
        : raftFormat(context, '{humans} humans · {agents} agents', {
            'humans': humans,
            'agents': agents,
          });
  }
  final base =
      '$humans ${humans == 1 ? 'human' : 'humans'} · '
      '$agents ${agents == 1 ? 'agent' : 'agents'}';
  if (external == 0) return base;
  final word = switch (wording) {
    ExternalMembersWording.slack => 'Slack',
    ExternalMembersWording.feishu => 'Feishu',
    ExternalMembersWording.external => 'external',
  };
  return '$base · $external $word';
}

/// Web `EXTERNAL_MEMBER_LABEL_ID`: one external participant's name, by that
/// member's own chat app, so a roster of two still names each tile. Upstream
/// keys this table by the provider type, which is slack or feishu and has no
/// neutral entry; anything else keeps the words Slack had while it was the
/// only bridge, as the @ picker's `?? "slack"` does.
String externalStripMemberLabel(
  BuildContext context,
  String? provider,
  String name,
) => raftFormat(
  context,
  provider == 'feishu' ? '{name} (Feishu)' : '{name} (Slack)',
  {'name': name},
);

/// One external participant tile: the human avatar slot with the
/// `message.chatPanel.overflow.*MemberLabel` name ("{name} (Slack)").
RaftStripMember externalStripMember(
  BuildContext context,
  Map<String, dynamic> member, {
  String? origin,
  double? extent,
}) {
  final name = '${member['displayName'] ?? ''}';
  return RaftStripMember(
    label: externalStripMemberLabel(
      context,
      member['provider'] as String?,
      name,
    ),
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
