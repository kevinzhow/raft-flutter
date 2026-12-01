import 'user_error.dart';

const agentArchiveUpdatedEvent = 'agent:archive:updated';

enum AgentArchiveWorkspaceChoice { keep, delete }

enum AgentArchiveWorkspaceState { onComputer, deleted, unknown }

AgentArchiveWorkspaceState _workspaceState(Object? value) => switch (value) {
  'on_computer' => AgentArchiveWorkspaceState.onComputer,
  'deleted' => AgentArchiveWorkspaceState.deleted,
  _ => AgentArchiveWorkspaceState.unknown,
};

String? _string(Object? value) =>
    value is String && value.isNotEmpty ? value : null;

class AgentArchiveView {
  const AgentArchiveView({
    required this.agentId,
    required this.archivedAt,
    this.archivedByUserId,
    this.machineId,
    this.machineName,
    this.workspaceState = AgentArchiveWorkspaceState.unknown,
    this.pendingDelete = false,
    this.waitingForComputer = false,
    this.lastErrorCode,
  });

  factory AgentArchiveView.fromJson(Map<dynamic, dynamic> json) =>
      AgentArchiveView(
        agentId: '${json['agentId'] ?? ''}',
        archivedAt: '${json['archivedAt'] ?? ''}',
        archivedByUserId: _string(json['archivedByUserId']),
        machineId: _string(json['machineId']),
        machineName: _string(json['machineName']),
        workspaceState: _workspaceState(json['workspaceState']),
        pendingDelete: json['pendingOp'] == 'delete',
        waitingForComputer: json['waitingForComputer'] == true,
        lastErrorCode: _string(json['lastErrorCode']),
      );

  final String agentId, archivedAt;
  final String? archivedByUserId, machineId, machineName, lastErrorCode;
  final AgentArchiveWorkspaceState workspaceState;

  final bool pendingDelete;

  final bool waitingForComputer;

  bool get canDeleteWorkspace =>
      !pendingDelete && workspaceState == AgentArchiveWorkspaceState.onComputer;
}

class ArchivedAgentEntry {
  const ArchivedAgentEntry({
    required this.agentId,
    required this.name,
    this.displayName,
    this.avatarUrl,
    required this.archivedAt,
    this.workspaceState = AgentArchiveWorkspaceState.unknown,
    this.pendingDelete = false,
    this.machineName,
  });

  static ArchivedAgentEntry? tryParse(Object? json) {
    if (json is! Map) return null;
    final id = _string(json['agentId']);
    if (id == null) return null;
    return ArchivedAgentEntry(
      agentId: id,
      name: '${json['name'] ?? ''}',
      displayName: _string(json['displayName']),
      avatarUrl: _string(json['avatarUrl']),
      archivedAt: '${json['archivedAt'] ?? ''}',
      workspaceState: _workspaceState(json['workspaceState']),
      pendingDelete: json['pendingOp'] == 'delete',
      machineName: _string(json['machineName']),
    );
  }

  final String agentId, name, archivedAt;
  final String? displayName, avatarUrl, machineName;
  final AgentArchiveWorkspaceState workspaceState;
  final bool pendingDelete;

  String get title => displayName ?? name;

  bool get browsable => workspaceState == AgentArchiveWorkspaceState.onComputer;
}

String archiveRequestErrorText(
  Object? error, {
  String fallback = 'Failed to archive the agent',
}) => userErrorText(
  error,
  fallback: fallback,
  codeText: const {
    'archive_migration_active': 'This agent is being migrated. Wait for the migration to finish or cancel it, then archive it.',
  },
  where: 'agent archive',
);

String archiveWorkspaceErrorText(String code) => switch (code) {
  'ARCHIVE_WORKSPACE_MISSING' => 'The workspace was not found on the Computer.',
  'ARCHIVE_DELETE_UNCONFIRMED' => 'The Computer took too long to confirm the delete. It may still be deleting, or may be done: delete the workspace again to check.',
  _ => 'The last workspace operation failed. Try again.',
};
