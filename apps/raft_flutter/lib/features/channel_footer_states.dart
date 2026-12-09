import '../data/workspace_controller.dart';
import 'agent_lounge.dart' show isLoungeChannel;
import 'guest_shell.dart' show guestDisallowedChannel, isGuest;

enum ChannelFooterKind {
  composer,
  archived,
  externalFrozen,
  join,

  /// Nothing in the composer's place: a Guest outside the channel never
  /// joins one itself, so it gets no Join (Web ChatPanel `!isGuest`).
  none,

  /// An agent's Lounge the viewer may read but not post in (`canPost` false).
  loungeReadOnly,
}

DateTime? externalFreezeDeadline(Map<String, dynamic> channel) {
  final value = channel['externalFreezeAt'];
  return value is String ? DateTime.tryParse(value) : null;
}

bool externalFreezeActive(Map<String, dynamic> channel, DateTime now) {
  final deadline = externalFreezeDeadline(channel);
  return deadline != null && !now.isBefore(deadline);
}

/// The footer a regular (non-thread) channel conversation shows, or null when
/// membership is not hydrated or the viewer may not join (Web renders nothing).
ChannelFooterKind? channelFooterKind(WorkspaceController w, DateTime now) {
  final channel = w.channel;
  if (channel == null) return null;
  final guest = isGuest(w);
  if (guest && guestDisallowedChannel(channel)) return ChannelFooterKind.none;
  final json = channel.json;
  // Agent Lounge v0: like a DM there is nothing to join first (the first post
  // joins you, the server does it) and nothing to post where `canPost` is false.
  final lounge = isLoungeChannel(channel);
  if (lounge && !channel.canPost) return ChannelFooterKind.loungeReadOnly;
  if (channel.archived) return ChannelFooterKind.archived;
  if (externalFreezeActive(json, now)) return ChannelFooterKind.externalFrozen;
  final implicitlyJoined =
      lounge || const ['dm', 'thread'].contains(channel.type);
  final joined = implicitlyJoined ? true : channel.joined;
  if (joined) return ChannelFooterKind.composer;
  // A Guest posts in the one channel it reads, of any type, like a member
  // (shared canGuestPostToChannel = canGuestReadChannel); it never joins one.
  return guest ? ChannelFooterKind.none : ChannelFooterKind.join;
}
