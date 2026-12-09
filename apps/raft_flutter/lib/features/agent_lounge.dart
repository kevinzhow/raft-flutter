// Agent Lounge v0 (Web v1.24 components/agent/agentLounge.ts): the one public
// conversation per agent where the server's members talk with that agent. On
// the wire it is a public channel named `<agent>-lounge` that carries
// `loungeAgentId`; the app always names it after its agent: "{Name}'s
// Lounge", never the raw channel name.
//
// Everything here is gated by the server's `agent_lounge_v0` flag, and a Guest
// never gets it (the server answers 403 for them anyway).
import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/feature_flag_client_facts.dart';
import '../data/workspace_controller.dart';
import 'agent_metadata_projection.dart' show agentRowName;
import 'private_route_guard.dart' show workspaceAuthority;
import 'server_rollout_flags.dart';

/// `agent_lounge_v0`, evaluated once per server identity and remembered on the
/// device so the next launch's first frame already has its final layout
/// (Web `useServerFeatureFlag(AGENT_LOUNGE_FLAG_KEY)`: loading or unknown is
/// off). A transient failure keeps the accepted value; a 401/403 turns it off.
///
/// Web evaluates it once for the server in its flag store, not per panel: the
/// workspace shell calls [evaluate] once; every other reader (the profile, the
/// headers) only reads the remembered or evaluated value and sends nothing.
class AgentLoungeFlag extends ServerRolloutFlags {
  AgentLoungeFlag._(super.w)
    : super(evaluateImmediately: false, includeRoleInAuthority: false) {
    watchWorkspace();
  }

  static final _owners = Expando<AgentLoungeFlag>();

  /// The flag of [w]'s presentation (created on first use).
  static AgentLoungeFlag of(WorkspaceController w) =>
      _owners[w] ??= AgentLoungeFlag._(w);

  static const key = RaftFeatureFlags.agentLounge;

  @override
  void onAccepted(Map<String, bool> accepted, {required bool changed}) {
    if (changed && !w.services.isDisposed()) w.notifyListeners();
  }

  @override
  List<String> get rolloutKeys => const [key];

  @override
  bool rolloutValuesChanged(
    Map<String, bool> before,
    Map<String, bool> after,
  ) => (before[key] ?? false) != (after[key] ?? false);

  /// Starts evaluating the flag for the server (idempotent). Called by the
  /// workspace shell, the one place that owns the server's flags.
  void evaluate() => beginEvaluation();

  /// The server has Lounges on (Web `useServerFeatureFlag(...).enabled`).
  bool get flagEnabled => rolloutValue(key) ?? false;

  /// Flag on and the viewer is not a Guest (Web `useAgentLoungeEnabled`).
  bool get enabled => flagEnabled && w.server?.string('role') != 'guest';
}

/// Whether an agent offers a Lounge: not a deleted agent, and not someone's
/// personal assistant (it works for one person; a room for the whole server
/// makes no sense for it). Web `agentOffersLounge`.
bool agentOffersLounge(Map<String, dynamic> agent) =>
    agent['deletedAt'] == null && agent['assistantOwnerUserId'] == null;

/// The viewer may open [agent]'s Lounge from where it is shown: the server has
/// Lounges on, the viewer is not a Guest and the agent offers one.
bool canOpenAgentLounge(WorkspaceController w, Map<String, dynamic> agent) =>
    AgentLoungeFlag.of(w).enabled && agentOffersLounge(agent);

/// A channel row that is an agent's Lounge (Web `isLoungeChannel`).
bool isLoungeChannel(RaftChannel? channel) => channel?.loungeAgentId != null;

/// The Lounge's agent, even before the Lounge itself has been opened.
String? loungeAgentIdForChannel(WorkspaceController w, String channelId) {
  if (channelId.isEmpty) return null;
  final stored = w.channels
      .where((c) => c.id == channelId)
      .firstOrNull
      ?.loungeAgentId;
  if (stored != null) return stored;
  final dm = w.dms
      .where(
        (dm) =>
            dm.lounge?.channelId == channelId && dm.json['peerType'] == 'agent',
      )
      .firstOrNull;
  return switch (dm?.json['peerId']) {
    final String id when id.isNotEmpty => id,
    _ => null,
  };
}

/// A Lounge address uses its agent's current handle.
String? loungeRefAgentName(Map<String, dynamic>? agent) => switch (agent) {
  {'name': final String name}
      when agent['deletedAt'] == null && name.isNotEmpty =>
    name,
  _ => null,
};

/// A Lounge place label uses the current display name or the generic label
/// while the agent is loading. The reserved channel slug can outlive a rename.
String loungeTitleForAgent(BuildContext context, Map<String, dynamic>? agent) {
  final name = agent == null ? '' : agentRowName(agent);
  return name.isEmpty
      ? raftText(context, 'Lounge')
      : raftFormat(context, "{name}'s Lounge", {'name': name});
}

/// The agent's name from a Lounge's own row when the directory does not have
/// it (Web `agentNameFromLoungeChannel`): the channel is `<agent>-lounge`.
String _agentNameFromLoungeChannel(String channelName) =>
    channelName.replaceFirst(RegExp(r'-lounge$'), '');

/// The name a Lounge is shown under: its agent's display name, else the
/// agent's name from the channel name (Web `useLoungeAgentName`).
String loungeAgentName(WorkspaceController w, RaftChannel channel) {
  final agent = w.services.entityDirectory.agent(channel.loungeAgentId ?? '');
  if (agent != null) return agentRowName(agent);
  return _agentNameFromLoungeChannel(channel.name);
}

/// "{Name}'s Lounge" (`agent.lounge.title`).
String loungeTitle(
  BuildContext context,
  WorkspaceController w,
  RaftChannel channel,
) => raftFormat(context, "{name}'s Lounge", {
  'name': loungeAgentName(w, channel),
});

/// The channel row POST /agents/:id/lounge answers, as the workspace keeps it
/// (Web `openLounge`): the answer's own `joined` / `canPost` win over the row's,
/// and the row always names its agent, even from a server that left
/// `loungeAgentId` off it.
RaftChannel? loungeRowFromOpenAnswer(Object? answer, String agentId) {
  if (answer is! Map || answer['channel'] is! Map) return null;
  final row = Map<String, dynamic>.from(answer['channel'] as Map);
  if (row['id'] is! String || (row['id'] as String).isEmpty) return null;
  final joined = answer['joined'], canPost = answer['canPost'];
  return RaftChannel({
    ...row,
    'loungeAgentId': row['loungeAgentId'] ?? agentId,
    'joined': ?(joined is bool ? joined : null),
    'canPost': ?(canPost is bool ? canPost : null),
  });
}

final _opening = Expando<Map<String, Future<bool>>>();

/// Opens an agent's Lounge (POST /agents/:id/lounge makes it the first time)
/// and goes to it (Web `useOpenAgentLounge`). A failure says so in a toast and
/// stays where it is. Concurrent opens of one agent share one request.
Future<bool> openAgentLounge(
  BuildContext context,
  WorkspaceController w,
  String agentId,
) {
  final held = (_opening[w] ??= {});
  final pending = held[agentId];
  if (pending != null) return pending;
  final request = (() async {
    final scope = workspaceAuthority(w);
    final RaftChannel row;
    try {
      final row0 = loungeRowFromOpenAnswer(
        await w.client.post('/agents/$agentId/lounge'),
        agentId,
      );
      if (row0 == null) throw const RaftApiException('No Lounge in the answer');
      row = row0;
    } catch (_) {
      if (context.mounted && scope == workspaceAuthority(w)) {
        showRaftToast(context, "Couldn't open the Lounge. Try again.");
      }
      return false;
    }
    if (scope != workspaceAuthority(w)) return false;
    // The row lives with the workspace's own, joined to its realtime room.
    w.putSharedChannelRow(row);
    w.client.joinChannel(row.id);
    // A chat window on the agent's DM sends the Lounge to the main window
    // and keeps its own thread and profile (Web switches the window in
    // place, replaceChatWindow, which a window here cannot).
    if (w.navigation.redirectsConversation(row.id)) return true;
    w.closeProfile();
    w.closeThread();
    await w.jumpToMessage(row.id, null);
    return true;
  })();
  held[agentId] = request;
  return request.whenComplete(() => held.remove(agentId));
}
