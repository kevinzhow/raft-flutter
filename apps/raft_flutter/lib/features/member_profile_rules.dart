library;

import 'member_server_badges.dart';

String? humanDepartureLabel(Object? membershipStatus) =>
    switch (membershipStatus) {
      'left' => 'Left',
      'removed' => 'Removed',
      _ => null,
    };

String humanDisplayName(Map? row) {
  final display = row?['displayName'];
  if (display is String && display.isNotEmpty) return display;
  final name = row?['name'];
  return name == null ? '' : '$name';
}

bool isRemoteJointHuman(Map profile, String? currentServerId) {
  final serverId = profile['serverId'];
  return currentServerId != null &&
      currentServerId.isNotEmpty &&
      serverId is String &&
      serverId.isNotEmpty &&
      serverId != currentServerId;
}

bool isChannelSummaryHuman(Map profile) =>
    profile['profileProjection'] == 'channel_summary';

String? humanSourceServerLabel(Map profile, String? currentServerId) {
  final labels = memberServerBadgeLabels(profile, currentServerId);
  return labels.isEmpty ? null : labels.join(', ');
}

bool isActiveMembership(Object? membershipStatus) =>
    membershipStatus == null || membershipStatus == 'active';

List<String> editableHumanServerRoles({
  required String? actorRole,
  required String? targetRole,
  required bool isSelf,
  required int ownerCount,
  required bool serverGuestEnabled,
}) {
  if (targetRole == null || targetRole.isEmpty) return const [];
  if (!serverGuestEnabled && targetRole == 'guest') return const [];
  bool can(String next) {
    if (actorRole == null || actorRole.isEmpty || targetRole == next) {
      return false;
    }
    if (actorRole == 'owner') {
      return !(targetRole == 'owner' && next != 'owner' && ownerCount <= 1);
    }
    if (actorRole == 'admin') {
      return !isSelf &&
          targetRole != 'owner' &&
          targetRole != 'admin' &&
          next != 'owner' &&
          (targetRole == 'member' || targetRole == 'guest');
    }
    return false;
  }

  return [
    for (final r in const ['owner', 'admin', 'member', 'guest'])
      if ((serverGuestEnabled || r != 'guest') && can(r)) r,
  ];
}

bool canEditHumanRole({
  required Object? membershipStatus,
  required bool remoteJoint,
  required bool hasChangeMemberRoles,
  required List<String> editableRoles,
}) =>
    isActiveMembership(membershipStatus) &&
    !remoteJoint &&
    hasChangeMemberRoles &&
    editableRoles.isNotEmpty;

bool canRemoveHuman({
  required Object? membershipStatus,
  required bool remoteJoint,
  required bool hasRemoveMembers,
  required bool isSelf,
  required String? targetRole,
  required String? actorRole,
  required int ownerCount,
}) =>
    isActiveMembership(membershipStatus) &&
    !remoteJoint &&
    hasRemoveMembers &&
    !isSelf &&
    (targetRole == 'owner'
        ? actorRole == 'owner' && ownerCount > 1
        : actorRole == 'owner' || targetRole == 'member');

bool canMessageHuman({
  required Object? membershipStatus,
  required bool remoteJoint,
  required String? actorRole,
  required String? targetRole,
  bool hasExistingDm = false,
}) =>
    isActiveMembership(membershipStatus) &&
    !remoteJoint &&
    ((actorRole != 'guest' && targetRole != 'guest') || hasExistingDm);
