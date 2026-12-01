import 'package:raft_ui/raft_ui.dart';

import 'agent_metadata_projection.dart';

RaftAvatarPresence? agentAvatarPresence(AgentAmbientDisplay? display) {
  if (display == null || !display.showPresence) return null;
  return RaftAvatarPresence(
    activity: switch (display.activity) {
      'working' => RaftAvatarActivity.working,
      'thinking' => RaftAvatarActivity.thinking,
      'error' => RaftAvatarActivity.error,
      'offline' => RaftAvatarActivity.offline,
      _ => RaftAvatarActivity.online,
    },
    online: display.online,
    external: display.external,
    label: display.detail.isEmpty ? null : display.detail,
  );
}

RaftAvatarPresence agentRowPresence(
  Map<String, dynamic> json, {
  String? live,
  DateTime? now,
}) {
  final display = agentRowAmbientDisplay(
    json,
    live: live == null ? null : {'activity': live},
    now: now,
  );
  return RaftAvatarPresence(
    activity: switch (display.activity) {
      'thinking' => RaftAvatarActivity.thinking,
      'working' => RaftAvatarActivity.working,
      'error' => RaftAvatarActivity.error,
      'offline' => RaftAvatarActivity.offline,
      _ => RaftAvatarActivity.online,
    },
  );
}
