// The widget a regular channel conversation shows instead of its composer
// (Web ChatPanel `ConversationPanelFooter` chain; the state is decided in
// channel_footer_states.dart, the footer widgets live in raft_ui).
import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart' show RaftChannel;
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import 'agent_lounge.dart' show isLoungeChannel;
import 'channel_footer_states.dart';
import 'lounge_channel_presentation.dart' show unarchiveLounge;
import 'raftbench_service_notice.dart';
import 'workspace_web_billing.dart';

/// Null shows the composer. The RaftBench service agent's DM comes first: it
/// never replies, whatever else the footer chain would say.
Widget? channelFooterReplacement(
  BuildContext context,
  WorkspaceController w,
  DateTime now, {
  required VoidCallback? onOpenChannelSettings,
  required VoidCallback? onViewBilling,
  required Future<void> Function() onJoin,
}) {
  final channel = w.channel;
  if (channel == null) return null;
  if (isRaftbenchServiceDm(w)) return const RaftbenchServiceDmNotice();
  final guest = w.server?.string('role') == 'guest';
  return switch (channelFooterKind(w, now)) {
    null || ChannelFooterKind.composer => null,
    ChannelFooterKind.loungeReadOnly => const RaftChannelReadOnlyComposer(),
    ChannelFooterKind.archived => RaftChannelArchivedFooter(
      message: 'This channel is archived.',
      // A Lounge has no settings page: its banner unarchives in place.
      linkLabel:
          w.can('archiveChannels') &&
              (isLoungeChannel(channel) || onOpenChannelSettings != null)
          ? 'Unarchive'
          : null,
      onLink: isLoungeChannel(channel)
          ? () => unarchiveLounge(context, w)
          : onOpenChannelSettings,
    ),
    ChannelFooterKind.externalFrozen => _externalFrozenFooter(context, w),
    ChannelFooterKind.jointLocked => RaftChannelBannerFooter(
      message: "This Joint Channel is read-only because it has more than 2 free servers. It becomes writable again when one server's admin upgrades or a free server leaves.",
      linkLabel: onViewBilling == null ? null : 'View billing',
      onLink: onViewBilling,
    ),
    ChannelFooterKind.guestReadOnly => const RaftChannelBannerFooter(
      message: 'Guest access is read-only. You can read and follow updates, but you cannot post or react.',
    ),
    ChannelFooterKind.join => RaftChannelJoinFooter(
      channelName: channel.name,
      onJoin: onJoin,
      explanation: guest
          ? 'Joining adds this channel to your sidebar and follows its updates. It does not enable posting or reactions.'
          : null,
    ),
  };
}

/// Web useThreadParentChannel `parentJoined`: whether a reply in a thread of
/// [parent] needs no join first. A DM, and a Lounge the viewer may post in
/// (nobody is a member of a Lounge), take replies; a Lounge they may only read
/// is neither (null: the read-only composer, never a Join); otherwise the
/// row's membership.
bool? threadParentTakesReplies(RaftChannel parent) {
  final lounge = isLoungeChannel(parent);
  if (parent.type == 'dm' || lounge && parent.canPost) return true;
  if (lounge) return null;
  return parent.joined;
}

/// ThreadPanel's parent-channel policy, shared with the conversation footer
/// owner rather than retaining conversation state decisions in ChatView.
Widget? threadFooterReplacement(
  BuildContext context,
  WorkspaceController w,
  DateTime now, {
  required bool selectionActive,
  required VoidCallback? onViewBilling,
  required Future<void> Function() onJoin,
}) {
  final parent = w.messageDomain.threadSourceChannel;
  if (parent == null) return null;
  final guest = w.server?.string('role') == 'guest';
  final replies = threadParentTakesReplies(parent);
  final joined = replies == true;
  final guestJoinable = parent.json['guestJoinable'] == true;
  if (guest && !canBoundGuestPost(parent) && (joined || !guestJoinable)) {
    return const RaftChannelBannerFooter(
      message: 'Guest access is read-only. You can read and follow this thread, but you cannot reply or react.',
    );
  }
  if (selectionActive) return null;
  if (externalFreezeActive(parent.json, now)) {
    return _externalFrozenFooter(context, w);
  }
  if (jointChannelReadOnly(parent.json, now)) {
    return RaftChannelBannerFooter(
      message: "This Joint Channel is read-only because it has more than 2 free servers. It becomes writable again when one server's admin upgrades or a free server leaves.",
      linkLabel: onViewBilling == null ? null : 'View billing',
      onLink: onViewBilling,
    );
  }
  if (joined) return null;
  if (replies == null) return const RaftChannelReadOnlyComposer();
  return RaftChannelJoinFooter(
    channelName: parent.name,
    label: guest ? 'Join channel' : 'Join channel to reply',
    onJoin: onJoin,
    explanation: guest
        ? 'Joining follows the parent channel. Guest access remains read-only.'
        : null,
  );
}

Widget _externalFrozenFooter(BuildContext context, WorkspaceController w) {
  final role = w.server?.string('role');
  final manager = const {'owner', 'admin'}.contains(role);
  final free = w.server?.string('plan') == 'free';
  final title = raftFormat(
    context,
    "{server} can't post in external channels right now",
    {'server': w.server?.name ?? ''},
  );
  final body = raftText(
    context,
    manager
        ? 'Free allows 1 external channel. Upgrade, or leave the extra channels, to post again.'
        : 'Free allows 1 external channel. Ask an owner to upgrade.',
  );
  return RaftChannelBannerFooter(
    message: '$title\n$body',
    linkLabel: free
        ? (role == 'owner' ? 'Upgrade to Pro' : 'Ask owner')
        : 'View billing',
    onLink: () => openWebBillingOrToast(
      context,
      w,
      gate: WebBillingGate.externalChannelFrozen,
    ),
  );
}
