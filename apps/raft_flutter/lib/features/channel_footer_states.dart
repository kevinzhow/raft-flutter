import 'package:raft_client/raft_client.dart';

import '../data/workspace_controller.dart';
import 'agent_lounge.dart' show isLoungeChannel;

enum ChannelFooterKind {
  composer,
  archived,
  jointLocked,
  externalFrozen,
  guestReadOnly,
  join,

  loungeReadOnly,
}

bool externalFreezeActive(Map<String, dynamic> channel, DateTime now) {
  final value = channel['externalFreezeAt'];
  final deadline = value is String ? DateTime.tryParse(value) : null;
  return deadline != null && !now.isBefore(deadline);
}

bool jointChannelReadOnly(Map<String, dynamic> channel, DateTime now) {
  if (externalFreezeActive(channel, now)) return true;
  if (channel['type'] != 'joint') return false;
  if (channel['jointBillingLocked'] == true) return true;
  final deadline = DateTime.tryParse('${channel['jointOverLimitGraceEndsAt']}');
  return deadline != null && !now.isBefore(deadline);
}

String? jointChannelGraceEndsAt(Map<String, dynamic> channel, DateTime now) {
  if (channel['type'] != 'joint' || channel['externalFreezeAt'] != null) {
    return null;
  }
  final ends = channel['jointOverLimitGraceEndsAt'];
  if (ends is! String || ends.isEmpty) return null;
  return jointChannelReadOnly(channel, now) ? null : ends;
}

ChannelFooterKind? channelFooterKind(WorkspaceController w, DateTime now) {
  final channel = w.channel;
  if (channel == null) return null;
  final json = channel.json;
  final lounge = isLoungeChannel(channel);
  if (lounge && !channel.canPost) return ChannelFooterKind.loungeReadOnly;
  if (channel.archived) return ChannelFooterKind.archived;
  if (externalFreezeActive(json, now)) return ChannelFooterKind.externalFrozen;
  if (jointChannelReadOnly(json, now)) return ChannelFooterKind.jointLocked;
  final guest = w.server?.string('role') == 'guest';
  final implicitlyJoined =
      lounge || const ['dm', 'thread'].contains(channel.type);
  final joined = implicitlyJoined ? true : channel.joined;
  final guestJoinable = json['guestJoinable'] == true;
  if (guest && !canBoundGuestPost(channel) && (joined || !guestJoinable)) {
    return ChannelFooterKind.guestReadOnly;
  }
  if (joined) return ChannelFooterKind.composer;
  return ChannelFooterKind.join;
}

bool canBoundGuestPost(RaftChannel channel) =>
    channel.joined && const {'private', 'joint'}.contains(channel.type);
