// Web `#proj-runtime:#99` (`useSameComputerEnvVarCopySource` +
// `copyableSameComputerEnvVarAgents`): the other agents on the same Computer
// that the viewer may already edit and that have at least one user-defined
// env var valid for the target runtime. The menu itself lives in raft_ui
// (`RaftEnvVarsCopyMenu`); this file owns the workspace lookup.
import 'package:raft_ui/raft_ui.dart';

import '../data/runtime_config.dart';
import '../data/workspace_controller.dart';
import '../data/workspace_entity_directory.dart' show WorkspaceEntityKind;
import 'agent_runtime_catalog.dart' show isControlledRuntimeEnvKey;
import 'edit_agent_button.dart' show canEditAgentRuntimeConfig;

/// `INTERNAL_ENV_VAR_KEYS`: Raft's onboarding marker stored in envVars; never
/// offered as a user variable.
const internalEnvVarKeys = {'SLOCK_ONBOARDING_MEMORY_SEED'};

/// Web `copyableSameComputerEnvVarAgents`: agents on [machineId] that the
/// viewer can edit, each with its user-defined env vars for [targetRuntimeId]
/// (internal markers and keys the target runtime controls are dropped), sorted
/// by name. No extra secret rules: what the viewer can already read on the
/// source agent copies verbatim.
List<RaftEnvVarsCopyCandidate> copyableSameComputerEnvVarAgents({
  required List<Map<String, dynamic>> agents,
  required String? machineId,
  required String targetRuntimeId,
  String? excludeAgentId,
  required String? currentUserId,
  required String? currentServerId,
  required bool editAgents,
}) {
  if (machineId == null || machineId.isEmpty) return const [];
  final result = <RaftEnvVarsCopyCandidate>[];
  for (final agent in agents) {
    if (agent['machineId'] != machineId) continue;
    if (excludeAgentId != null && agent['id'] == excludeAgentId) continue;
    if (!canEditAgentRuntimeConfig(
      agent,
      currentUserId: currentUserId,
      currentServerId: currentServerId,
      editAgents: editAgents,
    )) {
      continue;
    }
    final rawEnv = RuntimeConfig.fromAgent(agent).envVarMap;
    if (rawEnv.isEmpty) continue;
    final entries = <RaftEnvVarEntry>[];
    final seen = <String>{};
    for (final entry in rawEnv.entries) {
      final key = entry.key.trim();
      if (key.isEmpty) continue;
      final upper = key.toUpperCase();
      if (internalEnvVarKeys.contains(upper)) continue;
      if (targetRuntimeId.isNotEmpty &&
          isControlledRuntimeEnvKey(targetRuntimeId, key)) {
        continue;
      }
      if (!seen.add(upper)) continue;
      entries.add(MapEntry(key, entry.value));
    }
    if (entries.isEmpty) continue;
    final display = agent['displayName'];
    final name = display is String && display.trim().isNotEmpty
        ? display.trim()
        : '${agent['name'] ?? ''}';
    final avatar = agent['avatarUrl'];
    result.add(
      RaftEnvVarsCopyCandidate(
        id: '${agent['id'] ?? ''}',
        name: name,
        avatarUrl: avatar is String && avatar.isNotEmpty ? avatar : null,
        entries: entries,
      ),
    );
  }
  result.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  return result;
}

/// Web `useSameComputerEnvVarCopySource`: the copy source for the agent
/// runtime editor / create dialog on [computerName], or null when no Computer
/// is chosen.
RaftEnvVarsCopySource? sameComputerEnvVarsCopySource({
  required WorkspaceController w,
  required String? machineId,
  required String? computerName,
  required String targetRuntimeId,
  String? excludeAgentId,
}) {
  if (machineId == null || machineId.isEmpty) return null;
  final candidates = copyableSameComputerEnvVarAgents(
    agents: w.entityDirectory.rows(WorkspaceEntityKind.agents),
    machineId: machineId,
    targetRuntimeId: targetRuntimeId,
    excludeAgentId: excludeAgentId,
    currentUserId: w.client.user?.id,
    currentServerId: w.server?.id,
    editAgents: w.can('editAgents'),
  );
  final fallbackName = w.entityDirectory.computer(machineId)?['name'];
  return RaftEnvVarsCopySource(
    candidates: candidates,
    computerName: computerName ?? (fallbackName is String ? fallbackName : ''),
    resetKey: '$machineId:$targetRuntimeId',
  );
}
