import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_sync/raft_sync.dart'
    show AgentActivityStateEvent, UserProfileUpdatedEvent;

import '../features/agent_metadata_catalog.dart';
import 'agent_error_record_refresh.dart';
import 'computer_release_notes.dart';
import 'computer_restart_progress.dart';
import 'computer_upgrade_in_flight.dart';
import 'migration_error.dart' show migrationPhase;
import '../features/agent_tool_stuck_notice.dart' show toolStuckCarrier;
import 'runtime_error.dart'
    show activityStatusCarriers, spawnFailureCarrier, spawnLookupReason;
import 'workspace_agent_presence.dart';

enum WorkspaceEntityKind { agents, computers, members }

@immutable
class WorkspaceEntityScope {
  const WorkspaceEntityScope({
    required this.origin,
    required this.principal,
    required this.serverId,
    required this.generation,
    required this.role,
    required this.capabilities,
  });
  final String origin, principal, serverId, role;
  final int generation;
  final Set<WorkspaceEntityKind> capabilities;
  bool allows(WorkspaceEntityKind kind) => capabilities.contains(kind);
  @override
  bool operator ==(Object other) =>
      other is WorkspaceEntityScope &&
      origin == other.origin &&
      principal == other.principal &&
      serverId == other.serverId &&
      generation == other.generation &&
      role == other.role &&
      setEquals(capabilities, other.capabilities);
  @override
  int get hashCode => Object.hash(
    origin,
    principal,
    serverId,
    generation,
    role,
    Object.hashAllUnordered(capabilities),
  );
}

@immutable
class WorkspaceEntityLoadState {
  const WorkspaceEntityLoadState({
    this.loading = false,
    this.loaded = false,
    this.error,
  });
  final bool loading, loaded;
  final Object? error;
}

bool canRenderWorkspaceAgent(Map<String, dynamic>? row, String? serverId) {
  if (row == null ||
      row['id'] is! String ||
      row['name'] is! String ||
      row['status'] is! String) {
    return false;
  }
  final remote =
      row['serverId'] is String &&
      serverId != null &&
      row['serverId'] != serverId &&
      row.containsKey('displayName') &&
      (row['displayName'] == null || row['displayName'] is String) &&
      row.containsKey('avatarUrl') &&
      (row['avatarUrl'] == null || row['avatarUrl'] is String) &&
      ['active', 'inactive', 'stopped'].contains(row['status']);
  return remote ||
      row['profileProjection'] == 'channel_summary' ||
      (row['runtime'] is String && row['model'] is String);
}

bool canRenderWorkspaceComputer(Map<String, dynamic>? row) =>
    row != null &&
    row['id'] is String &&
    row['name'] is String &&
    row['status'] is String;

Map<String, dynamic> _copy(Map<String, dynamic> row) => {
  for (final entry in row.entries) entry.key: _copyValue(entry.value),
};
dynamic _copyValue(dynamic value) => value is Map
    ? _copy(Map<String, dynamic>.from(value))
    : value is List
    ? value.map(_copyValue).toList()
    : value;

typedef WorkspaceEntityDeviceRead = Future<dynamic> Function(
  WorkspaceEntityScope scope,
  WorkspaceEntityKind kind,
);

typedef WorkspaceEntityDeviceWrite = void Function(
  WorkspaceEntityScope scope,
  WorkspaceEntityKind kind,
  Map<String, dynamic>? record,
);

bool _sameActivityValue(Object? held, Object? next) =>
    held == next || (held is Map && next is Map && mapEquals(held, next));

class WorkspaceEntityDirectory extends ChangeNotifier {
  WorkspaceEntityDirectory({
    required WorkspaceEntityScope? Function() scope,
    required this.query,
    Stream<RaftEvent>? events,
    this.readDevice,
    this.writeDevice,
  }) : _readScope = scope {
    _subscription = events?.listen(receive);
  }
  final WorkspaceEntityScope? Function() _readScope;
  final Future<dynamic> Function(String path) query;
  final WorkspaceEntityDeviceRead? readDevice;
  final WorkspaceEntityDeviceWrite? writeDevice;

  static const deviceRecordVersion = 1;

  static const persistDelay = Duration(milliseconds: 500);
  WorkspaceEntityScope? _scope;
  final _rows = <WorkspaceEntityKind, Map<String, Map<String, dynamic>>>{};
  final _states = <WorkspaceEntityKind, WorkspaceEntityLoadState>{};
  final _pending = <WorkspaceEntityKind, Future<void>>{};
  final _agentReadUpdates = <Map<String, Map<String, dynamic>>>{};
  final _activityVersions = <String, int>{};
  final _activity = <String, Map<String, dynamic>>{};

  final _activitySeq = <String, BigInt>{};
  final _tickets = <WorkspaceEntityKind, int>{};

  final _tombstones = <String, Map<String, dynamic>>{};

  final _settled = <WorkspaceEntityKind>{};

  final _fromDevice = <WorkspaceEntityKind>{};

  final _denied = <WorkspaceEntityKind>{};

  final _requested = <WorkspaceEntityKind>{};
  final _persistDirty = <WorkspaceEntityKind>{};
  Timer? _persistTimer;
  Future<void> _restoring = Future.value();
  int _authorRevision = 0, _agentRevision = 0, _agentRequests = 0;
  int _computerRevision = 0;
  List<Map<String, dynamic>>? _authorAgents, _authorMembers;
  int _epoch = 0;
  bool _disposed = false;
  bool started = false;
  bool _connectedBefore = false;
  Timer? _refresh;

  DateTime Function() clock = DateTime.now;

  final _upgradeAccepted = <String, AcceptedComputerUpgrade>{};
  final _upgradeSubmitting = <String, String>{};
  late final computerRestartProgress = ComputerRestartProgressStore(
    onChange: () {
      if (_disposed) return;
      _computerRevision++;
      notifyListeners();
    },
  );
  final _offlineObservedAt = <String, int>{};

  final _offlineFromRefusal = <String>{};
  final _upgradeDeadlines = <String, int>{};
  Timer? _upgradeTimer;
  final _dirty = <WorkspaceEntityKind>{}, _queued = <WorkspaceEntityKind>{};
  final _presence = WorkspaceAgentPresenceCache();
  late final _errorRefresh = AgentErrorRecordRefresh(
    reread: _rereadAgentRecord,
  );
  StreamSubscription<RaftEvent>? _subscription;

  static const reloadDelay = Duration(milliseconds: 150);

  bool synchronize() {
    if (_disposed) return false;
    final next = _readScope();
    if (next == _scope) return false;
    _scope = next;
    _presence.invalidate();
    _connectedBefore = false;
    ++_epoch;
    _pending.clear();
    _agentReadUpdates.clear();
    _rows.clear();
    _states.clear();
    _activityVersions.clear();
    _activity.clear();
    _activitySeq.clear();
    _errorRefresh.clear();
    _tombstones.clear();
    _settled.clear();
    _latestComputerVersion = null;
    _latestComputerReleaseNotes = null;
    _upgradeAccepted.clear();
    _upgradeSubmitting.clear();
    computerRestartProgress.clearAll();
    _offlineObservedAt.clear();
    _offlineFromRefusal.clear();
    _upgradeDeadlines.clear();
    _upgradeTimer?.cancel();
    _upgradeTimer = null;
    _fromDevice.clear();
    _denied.clear();
    _requested.clear();
    _persistTimer?.cancel();
    _persistTimer = null;
    _persistDirty.clear();
    _authorAgents = _authorMembers = null;
    _authorRevision++;
    _agentRevision++;
    _computerRevision++;
    _refresh?.cancel();
    _refresh = null;
    _dirty.clear();
    _queued.clear();
    _restoring = next == null ? Future.value() : _restore(next, _epoch);
    return true;
  }

  int? computerOfflineObservedAtMs(String id) => _offlineObservedAt[id];

  bool computerOfflineFromRefusal(String id) =>
      _offlineFromRefusal.contains(id);

  void markComputerOfflineFromRefusal(String id) {
    final row = _rows[WorkspaceEntityKind.computers]?[id];
    if (_disposed || row == null || row['status'] != 'online') return;
    row['status'] = 'offline';
    _offlineFromRefusal.add(id);
    _computerRevision++;
    notifyListeners();
    _scheduleReload(const {WorkspaceEntityKind.computers});
  }

  ComputerUpgradeReconnect upgradeReconnect(Map<String, dynamic> machine) {
    synchronize();
    final id = machine['id'];
    if (id is! String) return ComputerUpgradeReconnect.none;
    final nowMs = clock().millisecondsSinceEpoch;
    final accepted = _upgradeAccepted[id];
    final result = computerUpgradeReconnect(
      machine,
      accepted: accepted,
      offlineObservedAtMs: _offlineObservedAt[id],
      nowMs: nowMs,
    );
    final deadline = [
      ?result.graceEndsAtMs,
      if (accepted != null && result.inFlight != null)
        accepted.acceptedAtMs + computerUpgradeRequestDeadline.inMilliseconds,
    ].fold<int?>(null, (a, b) => a == null || b < a ? b : a);
    if (deadline == null) {
      _upgradeDeadlines.remove(id);
    } else if (_upgradeDeadlines[id] != deadline) {
      _upgradeDeadlines[id] = deadline;
      _armUpgradeTimer();
    }
    return result;
  }

  void _armUpgradeTimer() {
    if (_disposed || _upgradeDeadlines.isEmpty) return;
    final next = _upgradeDeadlines.values.reduce((a, b) => a < b ? a : b);
    final wait = Duration(
      milliseconds: next - clock().millisecondsSinceEpoch + 1,
    );
    _upgradeTimer?.cancel();
    // ignore: raft_lints/avoid_unreviewed_idle_work -- One-shot at the earliest upgrade grace end; it re-arms only for a deadline still in the future and stops with the last one.
    _upgradeTimer = Timer(wait.isNegative ? Duration.zero : wait, () {
      _upgradeTimer = null;
      final now = clock().millisecondsSinceEpoch;
      _upgradeDeadlines.removeWhere((_, at) => at <= now);
      _computerRevision++;
      notifyListeners();
      _armUpgradeTimer();
    });
  }

  void acceptComputerUpgrade(String id, Map<String, dynamic> request) {
    synchronize();
    _upgradeAccepted[id] = AcceptedComputerUpgrade(
      Map<String, dynamic>.from(request),
      clock().millisecondsSinceEpoch,
    );
    _computerRevision++;
    notifyListeners();
  }

  String? upgradeSubmitting(String id) {
    synchronize();
    return _upgradeSubmitting[id];
  }

  void setUpgradeSubmitting(String id, String? targetVersion) {
    synchronize();
    if (_upgradeSubmitting[id] == targetVersion) return;
    if (targetVersion == null) {
      _upgradeSubmitting.remove(id);
    } else {
      _upgradeSubmitting[id] = targetVersion;
    }
    _computerRevision++;
    notifyListeners();
  }

  Future<void> get restored {
    synchronize();
    return _restoring;
  }

  bool fromDevice(WorkspaceEntityKind kind) {
    synchronize();
    return _fromDevice.contains(kind);
  }

  Future<void> _restore(WorkspaceEntityScope scope, int epoch) async {
    final read = readDevice, write = writeDevice;
    if (read == null) return;
    await Future.wait([
      for (final kind in WorkspaceEntityKind.values)
        if (scope.allows(kind))
          _restoreKind(scope, epoch, kind, read)
        else if (write != null)
          Future.sync(() => write(scope, kind, null)),
    ]);
  }

  Future<void> _restoreKind(
    WorkspaceEntityScope scope,
    int epoch,
    WorkspaceEntityKind kind,
    WorkspaceEntityDeviceRead read,
  ) async {
    dynamic value;
    try {
      value = await read(scope, kind);
    } catch (_) {
      return;
    }
    if (value == null || !_accepts(scope, epoch)) return;
    final record = _deviceRecord(scope, kind, value);
    if (record == null) {
      writeDevice?.call(scope, kind, null);
      return;
    }
    if (_rows.containsKey(kind) || _denied.contains(kind)) return;
    _rows[kind] = record.$1;
    if (kind == WorkspaceEntityKind.agents) {
      _tombstones
        ..clear()
        ..addAll(record.$2);
    }
    if (kind == WorkspaceEntityKind.computers) {
      final latest = value['latestComputerVersion'];
      _latestComputerVersion = latest is String ? latest : null;
      final notes = value['latestComputerReleaseNotes'];
      _latestComputerReleaseNotes = notes is Map
          ? normalizeComputerReleaseNotes(notes['version'], notes)
          : null;
    }
    _fromDevice.add(kind);
    _settled.add(kind);
    _states[kind] = WorkspaceEntityLoadState(
      loading: _pending.containsKey(kind),
      loaded: true,
      error: _states[kind]?.error,
    );
    _authorsChanged(kind);
    notifyListeners();
  }

  (Map<String, Map<String, dynamic>>, Map<String, Map<String, dynamic>>)?
  _deviceRecord(
    WorkspaceEntityScope scope,
    WorkspaceEntityKind kind,
    dynamic value,
  ) {
    if (value is! Map ||
        value['version'] != deviceRecordVersion ||
        value['kind'] != kind.name ||
        value['role'] != scope.role ||
        value['rows'] is! List) {
      return null;
    }
    final rows = <String, Map<String, dynamic>>{};
    for (final item in value['rows'] as List) {
      if (item is! Map) return null;
      final row = _copy(Map<String, dynamic>.from(item));
      final id = _id(kind, row);
      if (id == null ||
          (kind == WorkspaceEntityKind.agents && row['deletedAt'] != null)) {
        return null;
      }
      rows[id] = row;
    }
    final tombstones = <String, Map<String, dynamic>>{};
    if (kind == WorkspaceEntityKind.agents && value['tombstones'] is List) {
      for (final item in value['tombstones'] as List) {
        if (item is! Map) return null;
        final row = _copy(Map<String, dynamic>.from(item));
        final id = row['id'];
        if (id is! String || id.isEmpty || row['deletedAt'] == null) {
          return null;
        }
        tombstones[id] = row;
      }
    }
    return (rows, tombstones);
  }

  void _persist(WorkspaceEntityKind kind) {
    if (_disposed || writeDevice == null || _scope == null) return;
    _persistDirty.add(kind);
    _persistTimer ??= Timer(persistDelay, flushDevice);
  }

  void flushDevice() {
    _persistTimer?.cancel();
    _persistTimer = null;
    final write = writeDevice, scope = _scope;
    final kinds = Set.of(_persistDirty);
    _persistDirty.clear();
    if (_disposed || write == null || scope == null) return;
    if (scope != _readScope()) return;
    for (final kind in kinds) {
      if (!scope.allows(kind)) continue;
      final rows = _rows[kind];
      write(
        scope,
        kind,
        rows == null
            ? null
            : {
                'version': deviceRecordVersion,
                'kind': kind.name,
                'role': scope.role,
                'rows': [for (final row in rows.values) _copy(row)],
                if (kind == WorkspaceEntityKind.agents)
                  'tombstones': [
                    for (final row in _tombstones.values) _copy(row),
                  ],
                if (kind == WorkspaceEntityKind.computers)
                  'latestComputerVersion': _latestComputerVersion,
                if (kind == WorkspaceEntityKind.computers)
                  'latestComputerReleaseNotes': _latestComputerReleaseNotes
                      ?.toJson(),
              },
      );
    }
  }

  List<Map<String, dynamic>> get authorAgents {
    synchronize();
    if (_disposed || _scope?.allows(WorkspaceEntityKind.agents) != true) {
      return const [];
    }
    return _authorAgents ??= List.unmodifiable([
      for (final row in [
        ...?_rows[WorkspaceEntityKind.agents]?.values,
        ..._tombstones.values,
      ])
        Map<String, dynamic>.unmodifiable(_copy(row)),
    ]);
  }

  List<Map<String, dynamic>> get authorMembers {
    synchronize();
    if (_disposed || _scope?.allows(WorkspaceEntityKind.members) != true) {
      return const [];
    }
    return _authorMembers ??= List.unmodifiable([
      for (final row
          in _rows[WorkspaceEntityKind.members]?.values ??
              const <Map<String, dynamic>>[])
        Map<String, dynamic>.unmodifiable(_copy(row)),
    ]);
  }

  int get authorRevision {
    synchronize();
    return _authorRevision;
  }

  int get agentRevision {
    synchronize();
    return _agentRevision;
  }

  int get agentRequestRevision => _agentRequests;

  int get computerRevision {
    synchronize();
    return _computerRevision;
  }

  bool get authorsLoading {
    synchronize();
    final scope = _scope;
    if (_disposed || scope == null) return false;
    return [
      WorkspaceEntityKind.agents,
      WorkspaceEntityKind.members,
    ].any((kind) => scope.allows(kind) && !_settled.contains(kind));
  }

  void ensureAuthors() =>
      ensure(const [WorkspaceEntityKind.agents, WorkspaceEntityKind.members]);

  void ensure(Iterable<WorkspaceEntityKind> kinds, {bool retryFailed = false}) {
    synchronize();
    for (final kind in kinds) {
      if (_pending.containsKey(kind)) continue;
      if (!_settled.contains(kind) ||
          !_requested.contains(kind) ||
          (retryFailed && _states[kind]?.error != null)) {
        unawaited(refresh(kind));
      }
    }
  }

  bool settled(WorkspaceEntityKind kind) {
    synchronize();
    return _settled.contains(kind);
  }

  bool agentDeleted(String id) {
    synchronize();
    return !_disposed &&
        _scope?.allows(WorkspaceEntityKind.agents) == true &&
        _tombstones.containsKey(id);
  }

  void revalidateAuthors() {
    for (final kind in [
      WorkspaceEntityKind.agents,
      WorkspaceEntityKind.members,
    ]) {
      unawaited(refresh(kind, force: true));
    }
  }

  void revalidateLive() {
    for (final kind in WorkspaceEntityKind.values) {
      unawaited(refresh(kind, force: true));
    }
  }

  void revalidateStatus() {
    for (final kind in [
      WorkspaceEntityKind.agents,
      WorkspaceEntityKind.computers,
    ]) {
      unawaited(refresh(kind));
    }
  }

  void _authorsChanged(WorkspaceEntityKind kind, [String? id]) {
    if (kind == WorkspaceEntityKind.computers) {
      _computerRevision++;
    } else if (kind == WorkspaceEntityKind.agents) {
      _presence.invalidate(id);
      _authorAgents = null;
      _agentRevision++;
      _authorRevision++;
    } else if (kind == WorkspaceEntityKind.members) {
      _authorMembers = null;
      _authorRevision++;
    }
  }

  Map<String, dynamic>? _lookup(WorkspaceEntityKind kind, String id) {
    synchronize();
    if (_disposed || _scope?.allows(kind) != true) return null;
    final row = _rows[kind]?[id];
    return row == null ? null : _copy(row);
  }

  Map<String, dynamic>? agent(String id) =>
      _lookup(WorkspaceEntityKind.agents, id);

  ({int revision, String? id}) get agentPresenceChange {
    synchronize();
    return _presence.change;
  }

  WorkspaceAgentPresence? agentPresence(String id) {
    synchronize();
    if (_disposed || _scope?.allows(WorkspaceEntityKind.agents) != true) {
      return null;
    }
    final row = _rows[WorkspaceEntityKind.agents]?[id] ?? _tombstones[id];
    return row == null ? null : _presence.read(id, row);
  }

  Map<String, dynamic>? computer(String id) =>
      _lookup(WorkspaceEntityKind.computers, id);

  String? get latestComputerVersion {
    synchronize();
    return _scope?.allows(WorkspaceEntityKind.computers) == true
        ? _latestComputerVersion
        : null;
  }

  String? _latestComputerVersion;

  ComputerReleaseNotes? get latestComputerReleaseNotes {
    synchronize();
    return _scope?.allows(WorkspaceEntityKind.computers) == true
        ? _latestComputerReleaseNotes
        : null;
  }

  ComputerReleaseNotes? _latestComputerReleaseNotes;
  Map<String, dynamic>? member(String userId) =>
      _lookup(WorkspaceEntityKind.members, userId);
  List<Map<String, dynamic>> rows(WorkspaceEntityKind kind) {
    synchronize();
    if (_disposed || _scope?.allows(kind) != true) return [];
    return [
      for (final row in _rows[kind]?.values ?? <Map<String, dynamic>>[])
        _copy(row),
    ];
  }

  WorkspaceEntityLoadState state(WorkspaceEntityKind kind) {
    synchronize();
    return _states[kind] ?? const WorkspaceEntityLoadState();
  }

  Future<void> preload() async {
    started = true;
    synchronize();
    await Future.wait([
      for (final kind in WorkspaceEntityKind.values) refresh(kind),
    ]);
  }

  Future<void> refresh(WorkspaceEntityKind kind, {bool force = false}) {
    started = true;
    synchronize();
    final scope = _scope;
    if (_disposed || scope == null || !scope.allows(kind)) {
      return Future.value();
    }
    final existing = _pending[kind];
    if (existing != null && !force) return existing;
    final epoch = _epoch;
    _requested.add(kind);
    final ticket = _tickets[kind] = (_tickets[kind] ?? 0) + 1;
    if (kind == WorkspaceEntityKind.agents) _agentRequests++;
    bool current() => _accepts(scope, epoch) && _tickets[kind] == ticket;
    final versions = Map<String, int>.of(_activityVersions);
    final commandUpdates = <String, Map<String, dynamic>>{};
    if (kind == WorkspaceEntityKind.agents) {
      _agentReadUpdates.add(commandUpdates);
    }
    _states[kind] = WorkspaceEntityLoadState(
      loading: true,
      loaded: _states[kind]?.loaded == true,
    );
    // ignore: raft_lints/avoid_unreviewed_idle_work -- One-shot deferral out of a build or notification; the callback does not schedule another microtask itself.
    scheduleMicrotask(() {
      if (_accepts(scope, epoch)) notifyListeners();
    });
    late final Future<void> pending;
    pending = (() async {
      try {
        final value = await Future.sync(
          () => query(switch (kind) {
            WorkspaceEntityKind.agents => '/agents',
            WorkspaceEntityKind.computers =>
              '/servers/${scope.serverId}/machines',
            WorkspaceEntityKind.members => '/servers/${scope.serverId}/members',
          }),
        );
        if (!current()) return;
        final raw = kind == WorkspaceEntityKind.computers && value is Map
            ? value['machines']
            : value;
        if (raw is! List || raw.any((row) => row is! Map)) {
          throw const FormatException(
            'Invalid workspace entity directory response.',
          );
        }
        final accepted = <String, Map<String, dynamic>>{};
        final tombstones = <String, Map<String, dynamic>>{};
        for (final item in raw) {
          final row = Map<String, dynamic>.from(item as Map);
          if (kind == WorkspaceEntityKind.agents && row['deletedAt'] != null) {
            final id = row['id'];
            if (id is String && id.isNotEmpty) tombstones[id] = _copy(row);
            continue;
          }
          final id = _id(kind, row);
          if (id == null) {
            throw const FormatException('Invalid workspace entity record.');
          }
          if (kind == WorkspaceEntityKind.agents) {
            row.addAll(commandUpdates[id] ?? {});
          }
          if (kind == WorkspaceEntityKind.agents &&
              (_activityVersions[id] ?? 0) > (versions[id] ?? 0)) {
            row.addAll(_activity[id] ?? {});
          }
          final seen = _rows[kind]?[id]?['lastSeenAt'];
          if (kind == WorkspaceEntityKind.agents &&
              seen is String &&
              (row['lastSeenAt'] is! String ||
                  (DateTime.tryParse(seen)?.isAfter(
                        DateTime.tryParse(row['lastSeenAt'] as String) ??
                            DateTime(0),
                      ) ??
                      false))) {
            row['lastSeenAt'] = seen;
          }
          accepted[id] = _copy(row);
        }
        _rows[kind] = accepted;
        if (kind == WorkspaceEntityKind.computers) {
          final latest = value is Map ? value['latestComputerVersion'] : null;
          _latestComputerVersion = latest is String ? latest : null;
          _latestComputerReleaseNotes = computerReleaseNotesOf(value);
          _offlineFromRefusal.clear();
          _offlineObservedAt.removeWhere(
            (id, _) => accepted[id]?['status'] != 'offline',
          );
        }
        if (kind == WorkspaceEntityKind.agents) {
          _tombstones
            ..clear()
            ..addAll(tombstones);
        }
        _states[kind] = const WorkspaceEntityLoadState(loaded: true);
        _settled.add(kind);
        _fromDevice.remove(kind);
        _authorsChanged(kind);
        _persist(kind);
      } catch (error) {
        if (!current()) return;
        if (error is RaftApiException && [401, 403].contains(error.status)) {
          _rows.remove(kind);
          if (kind == WorkspaceEntityKind.agents) _tombstones.clear();
          _fromDevice.remove(kind);
          _denied.add(kind);
          _authorsChanged(kind);
          _persist(kind);
        }
        _states[kind] = WorkspaceEntityLoadState(
          loaded: _rows[kind]?.isNotEmpty == true,
          error: error,
        );
        _settled.add(kind);
      } finally {
        _agentReadUpdates.remove(commandUpdates);
        if (current() && identical(_pending[kind], pending)) {
          _pending.remove(kind);
          notifyListeners();
        }
      }
    })();
    _pending[kind] = pending;
    return pending;
  }

  bool _accepts(WorkspaceEntityScope scope, int epoch) =>
      !_disposed && epoch == _epoch && scope == _scope && scope == _readScope();
  String? _id(WorkspaceEntityKind kind, Map<String, dynamic> row) {
    final id = row[kind == WorkspaceEntityKind.members ? 'userId' : 'id'];
    return id is String && id.isNotEmpty && row['name'] is String ? id : null;
  }

  void receive(RaftEvent event) {
    synchronize();
    final scope = _scope;
    if (_disposed || scope == null) return;
    final payload = event.payload is Map
        ? Map<String, dynamic>.from(event.payload as Map)
        : const <String, dynamic>{};
    if (payload['serverId'] != null && payload['serverId'] != scope.serverId) {
      return;
    }
    if (event.name == 'connected') {
      _activitySeq.clear();
      if (started) {
        if (_connectedBefore) {
          revalidateLive();
        } else {
          for (final kind in WorkspaceEntityKind.values) {
            unawaited(refresh(kind));
          }
        }
      }
      _connectedBefore = true;
    }
    final agents = scope.allows(WorkspaceEntityKind.agents);
    final computers = scope.allows(WorkspaceEntityKind.computers);
    switch (event.name) {
      case 'agent:activity' when agents:
        final id = payload['agentId'];
        if (id is! String) return;
        final kind = payload['activityKind'] ?? payload['activity'];
        if (!sourceAgentActivities.contains(kind)) return;
        final seq = BigInt.tryParse('${payload['serverSeq'] ?? ''}');
        final last = _activitySeq[id];
        if (seq != null && last != null && seq <= last) return;
        if (seq != null) _activitySeq[id] = seq;
        final detailKind =
            sourceAgentDetailKinds.contains(payload['detailKind'])
            ? payload['detailKind']
            : 'other';
        final patch = <String, dynamic>{
          'activity': kind,
          'activityKind': kind,
          'activityDetail': payload['detail'] is String
              ? payload['detail']
              : '',
          'activityDetailKind': detailKind,
          'detailKind': detailKind,
          'spawnLookupReason': spawnLookupReason(
            detailKind,
            payload['spawnFailure'],
          ),
          'spawnFailure': spawnFailureCarrier(
            detailKind,
            payload['spawnFailure'],
          ),
          'toolStuck': toolStuckCarrier(payload['toolStuck']),
          ...activityStatusCarriers(
            activity: kind,
            detailKind: detailKind as String,
            payload: payload,
          ),
        };
        _activityVersions[id] = (_activityVersions[id] ?? 0) + 1;
        _activity[id] = patch;
        if (payload['isHeartbeat'] != true &&
            payload['isRefreshOnly'] != true) {
          final held = _rows[WorkspaceEntityKind.agents]?[id];
          final detail = patch['activityDetail'] as String;
          if (held != null &&
              AgentErrorRecordRefresh.stale(
                lastRuntimeError: held['lastRuntimeError'],
                activity: kind as String,
                detail: detail,
              )) {
            _errorRefresh.schedule(id, detail);
          }
        }
        final row = _rows[WorkspaceEntityKind.agents]?[id];
        if (row == null ||
            patch.entries.every(
              (entry) => _sameActivityValue(row[entry.key], entry.value),
            )) {
          return;
        }
        row.addAll(patch);
        _presence.invalidate(id);
        _persist(WorkspaceEntityKind.agents);
        notifyListeners();
      case 'agent:seen' when agents:
        final id = payload['agentId'], seen = payload['lastSeenAt'];
        if (id is! String || seen is! String) return;
        _patchAgent(id, (row) {
          final next = DateTime.tryParse(seen);
          final current = row['lastSeenAt'] is String
              ? DateTime.tryParse(row['lastSeenAt'] as String)
              : null;
          if (next == null || (current != null && !next.isAfter(current))) {
            return false;
          }
          row['lastSeenAt'] = seen;
          return true;
        });
      case 'agent:session' when agents:
        final id = payload['agentId'], session = payload['sessionId'];
        if (id is! String ||
            !payload.containsKey('sessionId') ||
            (session != null && session is! String)) {
          return;
        }
        _patchAgent(id, (row) {
          if (row.containsKey('sessionId') && row['sessionId'] == session) {
            return false;
          }
          row['sessionId'] = session;
          return true;
        });
      case 'agent:created' when agents:
        final row = payload['agent'];
        if (row is Map) {
          final value = Map<String, dynamic>.from(row);
          final id = _id(WorkspaceEntityKind.agents, value);
          final accepted = _rows[WorkspaceEntityKind.agents];
          if (id != null &&
              value['deletedAt'] == null &&
              accepted != null &&
              !accepted.containsKey(id)) {
            accepted[id] = _copy(value);
            _authorsChanged(WorkspaceEntityKind.agents, id);
            _persist(WorkspaceEntityKind.agents);
            notifyListeners();
          }
        }
        _scheduleReload(const {WorkspaceEntityKind.agents});
      case 'agent:deleted' when agents:
        final id = payload['agentId'] ?? payload['id'];
        if (id is! String) {
          _scheduleReload(const {WorkspaceEntityKind.agents});
          return;
        }
        final row = _rows[WorkspaceEntityKind.agents]?.remove(id);
        if (row != null) {
          _tombstones[id] = {
            ...row,
            'deletedAt': DateTime.now().toUtc().toIso8601String(),
          };
          _authorsChanged(WorkspaceEntityKind.agents, id);
          _persist(WorkspaceEntityKind.agents);
          notifyListeners();
        }
        _scheduleReload(const {WorkspaceEntityKind.agents});
      case 'agent:updated' when agents:
        _scheduleReload(const {WorkspaceEntityKind.agents});
      case 'agent:migration-updated' when agents:
        final phase = migrationPhase(payload['state'] as String?);
        if (phase == 'completed' || phase == 'failed' || phase == 'canceled') {
          _scheduleReload(const {WorkspaceEntityKind.agents});
        }
      case 'machine:status' || 'daemon:status' when computers:
        final daemonAlias = event.name == 'daemon:status';
        final id = payload[daemonAlias ? 'daemonId' : 'machineId'];
        final status = payload['status'];
        if (id is! String || status is! String) return;
        final version = payload['statusVersion'];
        final row = _rows[WorkspaceEntityKind.computers]?[id];
        if (row == null) {
          if (status == 'online' && !daemonAlias) {
            _scheduleReload(const {
              WorkspaceEntityKind.computers,
              WorkspaceEntityKind.agents,
            });
          }
          return;
        }
        final current = row['statusVersion'];
        if (version is int && current is int && version < current) return;
        if (row['status'] == status &&
            (version is! int || version == current)) {
          return;
        }
        final wasOnline = row['status'] == 'online';
        _offlineFromRefusal.remove(id);
        row['status'] = status;
        if (version is int) row['statusVersion'] = version;
        if (status == 'offline' && wasOnline) {
          _offlineObservedAt[id] = clock().millisecondsSinceEpoch;
        } else if (status == 'online') {
          _offlineObservedAt.remove(id);
        }
        _computerRevision++;
        _persist(WorkspaceEntityKind.computers);
        notifyListeners();
        if (!daemonAlias) {
          _scheduleReload(const {
            WorkspaceEntityKind.computers,
            WorkspaceEntityKind.agents,
          });
        }
      case 'machine:capabilities' when computers:
        final id = payload['machineId'];
        if (id is! String) return;
        final row = _rows[WorkspaceEntityKind.computers]?[id];
        if (row == null) return;
        final patch = <String, dynamic>{
          if (payload['runtimes'] is List)
            'runtimes': List<dynamic>.from(payload['runtimes'] as List),
          if (payload.containsKey('runtimeDetection'))
            'runtimeDetection': _copyValue(payload['runtimeDetection'])
          else if (payload['runtimes'] is List &&
              row['runtimeDetection'] != null)
            'runtimeDetection': null,
          for (final key in const [
            'runtimeVersions',
            'hostname',
            'os',
            'daemonVersion',
            'computerVersion',
            'hostProvider',
            'osRelease',
            'deviceClass',
            'versionGate',
          ])
            if (payload.containsKey(key)) key: _copyValue(payload[key]),
        };
        if (patch.entries.every(
          (entry) => _sameValue(row[entry.key], entry.value),
        )) {
          return;
        }
        row.addAll(patch);
        _computerRevision++;
        _persist(WorkspaceEntityKind.computers);
        notifyListeners();
      case 'machine:updated' ||
              'machine:upgrade-request' ||
              'machine:created' ||
              'machine:deleted'
          when computers:
        _scheduleReload(const {WorkspaceEntityKind.computers});
      case 'computer:restart:done' when computers:
        final machineId = payload['machineId'];
        if (machineId is String) {
          computerRestartProgress.complete(
            machineId,
            payload['requestId'] as String?,
            payload['ok'] == true,
            payload['error'] as String?,
          );
        }
        if (payload['ok'] == true) {
          _scheduleReload(const {WorkspaceEntityKind.computers});
        }
      case AgentActivityStateEvent.name when agents:
        final state = AgentActivityStateEvent.read(payload);
        if (state == null) return;
        receive(
          RaftEvent('agent:activity', {
            'agentId': state.agentId,
            'activity': state.activity,
            'serverSeq': ?state.serverSeq,
            'timestamp': ?state.timestamp,
          }),
        );
      case UserProfileUpdatedEvent.name
          when scope.allows(WorkspaceEntityKind.members):
        final update = UserProfileUpdatedEvent.read(payload);
        final members = _rows[WorkspaceEntityKind.members];
        final row = update == null ? null : members?[update.userId];
        if (update == null ||
            row == null ||
            update.profile.entries.every((e) => row[e.key] == e.value)) {
          return;
        }
        members![update.userId] = {...row, ...update.profile};
        _authorsChanged(WorkspaceEntityKind.members, update.userId);
        _persist(WorkspaceEntityKind.members);
        notifyListeners();
      case 'server:member-added' ||
              'server:member:left' ||
              'server:member-removed' ||
              'server:member-updated'
          when scope.allows(WorkspaceEntityKind.members):
        final server = payload['serverId'];
        if (server is String && server != scope.serverId) return;
        _scheduleReload(const {WorkspaceEntityKind.members});
    }
  }

  Future<void> _rereadAgentRecord(String id) async {
    if (_disposed || _rows[WorkspaceEntityKind.agents]?[id] == null) return;
    final receive = agentUpdateReceiver();
    try {
      final value = await Future.sync(() => query('/agents/$id'));
      if (value is! Map || value['id'] != id) return;
      final fresh = Map<String, dynamic>.from(value);
      for (final key in _activity[id]?.keys ?? const <String>[]) {
        fresh.remove(key);
      }
      receive(fresh);
    } catch (_) {}
  }

  void _patchAgent(String id, bool Function(Map<String, dynamic> row) patch) {
    final row = _rows[WorkspaceEntityKind.agents]?[id];
    if (row != null && patch(row)) {
      _presence.invalidate(id);
      _persist(WorkspaceEntityKind.agents);
      notifyListeners();
    }
  }

  void Function(Map<String, dynamic>) agentUpdateReceiver() {
    synchronize();
    final scope = _scope, epoch = _epoch;
    final activityVersions = Map<String, int>.of(_activityVersions);
    return (update) {
      if (scope == null || !_accepts(scope, epoch)) return;
      final id = update['id'];
      final rows = _rows[WorkspaceEntityKind.agents];
      final old = rows?[id];
      if (old == null) return;
      final patch = _copy(update);
      if ((_activityVersions[id] ?? 0) > (activityVersions[id] ?? 0)) {
        patch.addAll(_activity[id] ?? {});
      }
      for (final read in _agentReadUpdates) {
        read[id as String] = {...?read[id], ...patch};
      }
      final next = {...old, ...patch};
      if (_sameValue(old, next)) return;
      rows![id as String] = next;
      _authorsChanged(WorkspaceEntityKind.agents, id);
      _persist(WorkspaceEntityKind.agents);
      notifyListeners();
    };
  }

  void Function(String id, Map<String, dynamic> patch) computerPatchReceiver() {
    synchronize();
    final scope = _scope, epoch = _epoch;
    return (id, patch) {
      if (scope == null || !_accepts(scope, epoch)) return;
      final rows = _rows[WorkspaceEntityKind.computers];
      final old = rows?[id];
      if (old == null) return;
      final next = {...old, ..._copy(patch)};
      if (_sameValue(old, next)) return;
      rows![id] = next;
      _computerRevision++;
      _persist(WorkspaceEntityKind.computers);
      notifyListeners();
    };
  }

  static bool _sameValue(dynamic a, dynamic b) {
    if (a is List && b is List) {
      return a.length == b.length &&
          [for (var i = 0; i < a.length; i++) i]
              .every((i) => _sameValue(a[i], b[i]));
    }
    if (a is Map && b is Map) {
      return a.length == b.length &&
          a.keys.every(
            (key) => b.containsKey(key) && _sameValue(a[key], b[key]),
          );
    }
    return a == b;
  }

  void reloadAgents() => _scheduleReload(const {WorkspaceEntityKind.agents});

  void _scheduleReload(Set<WorkspaceEntityKind> kinds) {
    if (!started) return;
    _dirty.addAll(kinds);
    _refresh ??= Timer(reloadDelay, () {
      _refresh = null;
      if (_disposed) return;
      final dirty = Set.of(_dirty);
      _dirty.clear();
      dirty.forEach(_reloadAfterChange);
    });
  }

  void _reloadAfterChange(WorkspaceEntityKind kind) {
    final pending = _pending[kind];
    if (pending == null) {
      unawaited(refresh(kind));
      return;
    }
    if (!_queued.add(kind)) return;
    final epoch = _epoch;
    void again() {
      if (_disposed || epoch != _epoch) return;
      _queued.remove(kind);
      unawaited(refresh(kind));
    }

    unawaited(pending.then((_) => again(), onError: (_) => again()));
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _presence.invalidate();
    ++_epoch;
    _rows.clear();
    _tombstones.clear();
    _authorAgents = _authorMembers = null;
    _pending.clear();
    _agentReadUpdates.clear();
    _refresh?.cancel();
    _errorRefresh.clear();
    _upgradeTimer?.cancel();
    computerRestartProgress.dispose();
    _dirty.clear();
    _queued.clear();
    _persistTimer?.cancel();
    _persistDirty.clear();
    _subscription?.cancel();
    super.dispose();
  }
}

class WorkspaceEntitySelection extends ChangeNotifier {
  WorkspaceEntitySelection(this.directory, this.select)
    : _value = select(directory) {
    directory.addListener(_changed);
  }
  final WorkspaceEntityDirectory directory;
  final Object? Function(WorkspaceEntityDirectory directory) select;
  Object? _value;
  bool _disposed = false;

  void _changed() {
    if (_disposed) return;
    final next = select(directory);
    if (next == _value) return;
    _value = next;
    notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    directory.removeListener(_changed);
    super.dispose();
  }
}
