// Web `copyableSameComputerEnvVarAgents`: same-Computer agents the viewer may
// edit, with their user-defined env vars valid for the target runtime.
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/runtime_env_copy.dart';
import 'package:raft_ui/raft_ui.dart';

Map<String, dynamic> _agent({
  required String id,
  required String name,
  String machineId = 'm1',
  String runtime = 'codex',
  Map<String, String>? envVars,
  String? displayName,
  Map<String, dynamic>? extra,
}) => {
  'id': id,
  'name': name,
  'displayName': ?displayName,
  'machineId': machineId,
  'runtime': runtime,
  'envVars': ?envVars,
  ...?extra,
};

List<RaftEnvVarsCopyCandidate> _copy(
  List<Map<String, dynamic>> agents, {
  String targetRuntimeId = 'codex',
  String? excludeAgentId,
  String? currentUserId = 'alice',
  bool editAgents = true,
}) => copyableSameComputerEnvVarAgents(
  agents: agents,
  machineId: 'm1',
  targetRuntimeId: targetRuntimeId,
  excludeAgentId: excludeAgentId,
  currentUserId: currentUserId,
  currentServerId: 's',
  editAgents: editAgents,
);

List<String> _pairs(List<RaftEnvVarEntry> rows) => [
  for (final row in rows) '${row.key}=${row.value}',
];

void main() {
  test('keeps same-Computer editable agents, sorted by name', () {
    final agents = [
      _agent(
        id: 'a1',
        name: 'zeta',
        displayName: ' Zebra ',
        envVars: {'A': '1'},
      ),
      _agent(id: 'a2', name: 'alpha', envVars: {'B': '2'}),
      // Another Computer: not a candidate.
      _agent(id: 'a3', name: 'other', machineId: 'm2', envVars: {'C': '3'}),
      // No user-defined env vars.
      _agent(id: 'a4', name: 'empty', envVars: {}),
      // Deleted agents cannot be edited.
      _agent(
        id: 'a5',
        name: 'gone',
        envVars: {'D': '4'},
        extra: {'deletedAt': '2026-01-01T00:00:00Z'},
      ),
      // External runtimes cannot be edited.
      _agent(id: 'a6', name: 'ext', runtime: 'external', envVars: {'E': '5'}),
    ];
    final got = _copy(agents);
    expect(got.map((c) => c.name), ['alpha', 'Zebra']);
    expect(_pairs(got.first.entries), ['B=2']);
    expect(got.last.id, 'a1');
  });

  test('drops internal markers and keys the target runtime controls', () {
    final got = _copy([
      _agent(
        id: 'a1',
        name: 'alpha',
        envVars: {
          'KEEP': '1',
          'SLOCK_ONBOARDING_MEMORY_SEED': 'seed',
          'OPENAI_BASE_URL': 'https://proxy.invalid',
        },
      ),
    ]);
    expect(_pairs(got.single.entries), ['KEEP=1']);
  });

  test('dedupes keys case-insensitively, keeping the first spelling', () {
    final got = _copy([
      _agent(
        id: 'a1',
        name: 'alpha',
        envVars: {'Key': 'first', 'key': 'second'},
      ),
    ]);
    expect(_pairs(got.single.entries), ['Key=first']);
  });

  test('the agent being edited and uneditable viewers get no candidate', () {
    final agents = [
      _agent(id: 'a1', name: 'alpha', envVars: {'A': '1'}),
      _agent(id: 'a2', name: 'beta', envVars: {'B': '2'}),
    ];
    expect(_copy(agents, excludeAgentId: 'a1').map((c) => c.id), ['a2']);
    expect(_copy(agents, editAgents: false), isEmpty);
    expect(_copy(agents, editAgents: false, currentUserId: null), isEmpty);
  });

  test('uses displayName trimmed, else name, and carries the avatar', () {
    final got = _copy([
      _agent(
        id: 'a1',
        name: 'alpha',
        displayName: ' Alpha ',
        envVars: {'A': '1'},
        extra: {'avatarUrl': 'pixel:cat'},
      ),
      _agent(id: 'a2', name: 'beta', displayName: '   ', envVars: {'B': '2'}),
    ]);
    expect(got.map((c) => c.name), ['Alpha', 'beta']);
    expect(got.first.avatarUrl, 'pixel:cat');
    expect(got.last.avatarUrl, isNull);
  });
}
