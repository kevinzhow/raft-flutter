import 'package:flutter/foundation.dart';

import 'runtime_error.dart' show runningWorkersOf;

/// Immutable scalar fields used by message sender identity and presence.
/// Never borrows a directory row's mutable config, credentials or collections.
@immutable
class WorkspaceAgentPresence {
  WorkspaceAgentPresence(Map<String, dynamic> row)
    : id = row['id'] as String,
      status = row['status'] is String ? row['status'] as String : 'offline',
      runtime = row['runtime'] as String?,
      machineId = row['machineId'] as String?,
      model = row['model'] as String?,
      description = row['description'] as String?,
      external = row['external'] == true || row['runtime'] == 'external',
      deleted = row['deletedAt'] != null,
      hosted = row['hostedRuntime'] != null,
      lastSeenAt = row['lastSeenAt'] is String
          ? DateTime.tryParse(row['lastSeenAt'] as String)
          : null,
      activity = row['activity'] as String?,
      activityKind = row['activityKind'] as String?,
      detailKind = (row['activityDetailKind'] ?? row['detailKind']) as String?,
      detail = row['activityDetail'] is String
          ? row['activityDetail'] as String
          : '',
      runningWorkers = runningWorkersOf(row['runningWorkers']),
      deliveryHold = row['deliveryHold'] != null,
      credentialHold = row['credentialHold'] != null,
      assistantPaused = row['assistantPausedAt'] != null,
      blockedReason = row['blockedReason'] is String
          ? row['blockedReason'] as String
          : null,
      serverId = row['serverId'] is String ? row['serverId'] as String : null,
      channelSummary = row['profileProjection'] == 'channel_summary';

  final String id, status, detail;
  final String? runtime, machineId, model, description;
  final String? activity, activityKind, detailKind;
  final bool external, deleted, hosted;
  final DateTime? lastSeenAt;

  /// Web `displayRunningWorkers` inputs: how many of its Workers run, the
  /// holds that come first, and whose view it is (another server's agent or
  /// a `channel_summary` row knows only that some run).
  final int? runningWorkers;
  final bool deliveryHold, credentialHold, assistantPaused, channelSummary;
  final String? blockedReason, serverId;
}

/// Owned and fenced by WorkspaceEntityDirectory. A patch invalidates one
/// sender; a catalog/authority replacement invalidates all borrowed snapshots.
class WorkspaceAgentPresenceCache {
  final _rows = <String, WorkspaceAgentPresence>{};
  int _revision = 0;
  String? _changedId;

  ({int revision, String? id}) get change =>
      (revision: _revision, id: _changedId);

  WorkspaceAgentPresence read(String id, Map<String, dynamic> row) =>
      _rows.putIfAbsent(id, () => WorkspaceAgentPresence(row));

  void invalidate([String? id]) {
    if (id == null) {
      _rows.clear();
    } else {
      _rows.remove(id);
    }
    _changedId = id;
    _revision++;
  }
}
