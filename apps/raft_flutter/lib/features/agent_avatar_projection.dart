import 'package:raft_ui/raft_ui.dart';

import 'agent_metadata_projection.dart';

/// Shared mounted avatar mapping; the caller owns current display authority.
RaftAvatarPresence? agentAvatarPresence(AgentAmbientDisplay? display) {
  if (display == null || !display.showPresence) return null;
  return RaftAvatarPresence(
    activity: agentAvatarActivity(display),
    online: display.online,
    external: display.external,
    label: display.detail.isEmpty ? null : display.detail,
  );
}

/// Presence of a directory row: the live `activity` (agent:activity event) or
/// the row's own activity, routed through [resolveAgentAmbientDisplay] so an
/// external agent is online only within 120 s of `lastSeenAt` (Web
/// resolveAgentDisplayState). [live] is a newer activity name.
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
  return RaftAvatarPresence(activity: agentAvatarActivity(display));
}

/// Web `activityPresence(...) === "busy"`: working, thinking, or online with
/// its Workers working. Wherever working agents are counted, such an agent
/// counts too.
bool agentIsBusy(AgentAmbientDisplay display) =>
    switch (agentAvatarActivity(display)) {
      RaftAvatarActivity.working || RaftAvatarActivity.thinking => true,
      _ => false,
    };

/// Web `isBusyThroughWorkers`: busy only through its Workers (its light is
/// the working one, its own activity is not working or thinking).
bool agentBusyThroughWorkers(AgentAmbientDisplay display) =>
    display.activity != 'working' &&
    display.activity != 'thinking' &&
    agentAvatarActivity(display) == RaftAvatarActivity.working;

/// Web `membersStatusWordActivity`: the activity a status word and its light
/// say. Working only through its Workers says "Working…" with the busy light
/// (the whole sentence, "Working through 2 Workers", is the title).
String agentStatusWordActivity(AgentAmbientDisplay display) =>
    agentBusyThroughWorkers(display) ? 'working' : display.activity;

/// Web `activityPresence`: online with its Workers working is busy.
RaftAvatarActivity agentAvatarActivity(AgentAmbientDisplay display) =>
    switch (display.activity) {
      'working' => RaftAvatarActivity.working,
      'thinking' => RaftAvatarActivity.thinking,
      'error' => RaftAvatarActivity.error,
      'offline' => RaftAvatarActivity.offline,
      _ when display.runningWorkers != null => RaftAvatarActivity.working,
      _ => RaftAvatarActivity.online,
    };
