// The widget a regular channel conversation shows instead of its composer
// (Web ChatPanel `ConversationPanelFooter` chain; the state is decided in
// channel_footer_states.dart, the footer widgets live in raft_ui).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart' show RaftChannel;
import 'package:raft_ui/raft_ui.dart';

import '../data/source_time_formatter.dart';
import '../data/workspace_controller.dart';
import 'agent_lounge.dart' show isLoungeChannel;
import 'channel_footer_states.dart';
import 'guest_shell.dart' show guestDisallowedChannel, isGuest;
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
  required Future<void> Function() onJoin,
}) {
  final channel = w.channel;
  if (channel == null) return null;
  if (isRaftbenchServiceDm(w)) return const RaftbenchServiceDmNotice();
  return switch (channelFooterKind(w, now)) {
    null || ChannelFooterKind.composer => null,
    ChannelFooterKind.none => const SizedBox.shrink(),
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
    ChannelFooterKind.join => RaftChannelJoinFooter(
      channelName: channel.name,
      onJoin: onJoin,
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
  required Future<void> Function() onJoin,
}) {
  final parent = w.messageDomain.threadSourceChannel;
  if (parent == null) return null;
  if (selectionActive) return null;
  if (isGuest(w) && guestDisallowedChannel(parent)) {
    return const SizedBox.shrink();
  }
  final replies = threadParentTakesReplies(parent);
  final joined = replies == true;
  if (externalFreezeActive(parent.json, now)) {
    return _externalFrozenFooter(context, w);
  }
  if (joined) return null;
  if (replies == null) return const RaftChannelReadOnlyComposer();
  // A Guest replies in its own channel's threads like a member; it never
  // joins a channel itself, so it gets no Join (Web ThreadPanelComposer).
  if (isGuest(w)) return const SizedBox.shrink();
  return RaftChannelJoinFooter(
    channelName: parent.name,
    label: 'Join channel to reply',
    onJoin: onJoin,
  );
}

/// Repaints the conversation once at the projected freeze time.
class ExternalFreezeBoundary extends StatefulWidget {
  const ExternalFreezeBoundary({
    super.key,
    required this.deadline,
    required this.builder,
  });

  final DateTime? deadline;
  final WidgetBuilder builder;

  @override
  State<ExternalFreezeBoundary> createState() => _ExternalFreezeBoundaryState();
}

class _ExternalFreezeBoundaryState extends State<ExternalFreezeBoundary> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(ExternalFreezeBoundary oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.deadline != oldWidget.deadline) _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    final remaining = widget.deadline?.difference(sourceTimeNow());
    if (remaining != null && remaining > Duration.zero) {
      _timer = Timer(remaining, () {
        if (widget.deadline?.isAfter(sourceTimeNow()) == true) {
          _schedule();
        } else {
          setState(() {});
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}

/// Web ExternalFreezeNotice, above the still-writable channel composer.
Widget? externalFreezeNotice(
  BuildContext context,
  WorkspaceController w,
  DateTime now,
  SourceTimeFormatter time,
  VoidCallback? onViewBilling,
) {
  final channel = w.channel;
  if (channel == null ||
      channel.archived ||
      isGuest(w) && guestDisallowedChannel(channel)) {
    return null;
  }
  final deadline = externalFreezeDeadline(channel.json);
  if (deadline == null || !deadline.isAfter(now)) return null;
  final plan = w.server?.string('plan') ?? '';
  final paid = plan.isNotEmpty && plan != 'free';
  final label = paid
      ? 'View billing'
      : w.server?.string('role') == 'owner'
      ? 'Upgrade to Pro'
      : _askOwnerToUpgrade(context);
  return RaftChannelFreezeNotice(
    message: raftFormat(
      context,
      "This server is on the Free plan and shares more than one channel with people outside it. From {deadline}, it can't post in them. To keep posting, upgrade, or leave all but one of those channels.",
      {'deadline': time.mediumDateTime(deadline, followPreference: false)},
    ),
    linkLabel: label,
    onLink: paid && onViewBilling != null
        ? onViewBilling
        : () => openWebBillingOrToast(
            context,
            w,
            gate: paid ? null : WebBillingGate.externalChannelFrozen,
            freezeAt: paid ? null : deadline,
          ),
  );
}

String _askOwnerToUpgrade(BuildContext context) => raftTextKeyed(
  context,
  'Ask an owner to upgrade',
  'planBilling.upgrade.askOwner',
);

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
        ? (role == 'owner' ? 'Upgrade to Pro' : _askOwnerToUpgrade(context))
        : 'View billing',
    onLink: () => openWebBillingOrToast(
      context,
      w,
      gate: WebBillingGate.externalChannelFrozen,
    ),
  );
}
