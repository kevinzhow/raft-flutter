// Web v1.71.2 Settings › IM bridges gate (components/settings/imBridgeProviders.ts
// + useIMBridgesSurfaceGate.ts): one flag read per provider; the page shows
// when any provider is on, and waits while none is on and some flag has not
// answered. Feishu is never offered to a guest (the server refuses guests its
// state), and an unknown role waits as a loading flag does.

import 'package:raft_client/raft_client.dart';

import 'feature_flag_client_facts.dart';

typedef ImBridgeProviderGate = ({bool resolved, bool enabled});

typedef ImBridgesSurfaceGate = ({
  bool resolved,
  bool enabled,
  List<String> providers,
});

const _providers = ['slack', 'feishu'];

/// Feishu's gate: its flag, and never for a guest.
ImBridgeProviderGate feishuBridgeGate(ImBridgeProviderGate flag, String? role) {
  if (role == null) return (resolved: false, enabled: false);
  if (role == 'guest') return (resolved: true, enabled: false);
  return flag;
}

ImBridgesSurfaceGate imBridgesSurfaceGate({
  required ImBridgeProviderGate slack,
  required ImBridgeProviderGate feishu,
}) {
  final gates = <String, ImBridgeProviderGate>{
    'slack': slack,
    'feishu': feishu,
  };
  final providers = [
    for (final id in _providers)
      if (gates[id]!.resolved && gates[id]!.enabled) id,
  ];
  final enabled = providers.isNotEmpty;
  return (
    resolved: enabled || _providers.every((id) => gates[id]!.resolved),
    enabled: enabled,
    providers: providers,
  );
}

/// Reads both flags for [serverId] and computes the page's gate.
Future<ImBridgesSurfaceGate> evaluateImBridgesSurfaceGate(
  RaftClient client, {
  required String? serverId,
  required String? role,
}) async {
  final data = await client.post(
    '/feature-flags/evaluate',
    data: featureFlagEvaluateBody(
      keys: const [RaftFeatureFlags.slackBridge, RaftFeatureFlags.feishuBridge],
      serverId: serverId,
    ),
  );
  final evaluations = switch (data) {
    {'evaluations': final List list} => list,
    _ => const <Object?>[],
  };
  ImBridgeProviderGate gateOf(String key) {
    final row = evaluations
        .whereType<Map>()
        .where((r) => r['key'] == key)
        .firstOrNull;
    final enabled = row?['enabled'];
    return enabled is bool
        ? (resolved: true, enabled: enabled)
        : (resolved: false, enabled: false);
  }

  return imBridgesSurfaceGate(
    slack: gateOf(RaftFeatureFlags.slackBridge),
    feishu: feishuBridgeGate(gateOf(RaftFeatureFlags.feishuBridge), role),
  );
}

/// The providers the IM bridges page lists, in display order.
List<String> get imBridgeSurfaceProviderIds => List.unmodifiable(_providers);

/// The workspace shell's Settings rail flags from a `/feature-flags/evaluate`
/// answer: Slack's flag, Feishu's, Labs, and whether Settings › IM bridges
/// shows (Web `useIMBridgesSurfaceGate`: Slack or Feishu, never a guest).
({bool slack, bool feishu, bool labs, bool bridge}) workspaceRailFlags(
  Object? result,
  String? role,
) {
  final rows = result is Map && result['evaluations'] is List
      ? result['evaluations'] as List
      : const [];
  bool flag(String key) =>
      rows.whereType<Map>().any((f) => f['key'] == key && f['enabled'] == true);
  final slack = flag(RaftFeatureFlags.slackBridge);
  final feishu = flag(RaftFeatureFlags.feishuBridge);
  return (
    slack: slack,
    feishu: feishu,
    labs: flag(RaftFeatureFlags.serverLabsUi),
    bridge:
        slack ||
        feishuBridgeGate((resolved: true, enabled: feishu), role).enabled,
  );
}
