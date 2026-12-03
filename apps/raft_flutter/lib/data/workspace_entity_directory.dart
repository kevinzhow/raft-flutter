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

/// An accepted entity belongs to the owning authenticated workspace projection.
/// Generation alone does not fence same-generation principal/role adoption.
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

/// Source agentDetailAvailability.ts:21–42, including deliberate public
/// channel/remote projections. An id-only route is never an entity snapshot.
bool canRenderWorkspaceAgent(Map<String, dynamic>? row, String? serverId) {
  // An archived (deleted) agent still has a read-only profile.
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

/// Reads the record [WorkspaceEntityDirectory] last saved for [kind] under
/// the account/server of [scope] (null when nothing is on the device).
typedef WorkspaceEntityDeviceRead = Future<dynamic> Function(
  WorkspaceEntityScope scope,
  WorkspaceEntityKind kind,
);

/// Saves (or, for null, deletes) the record of [kind] under the
/// account/server of [scope].
typedef WorkspaceEntityDeviceWrite = void Function(
  WorkspaceEntityScope scope,
  WorkspaceEntityKind kind,
  Map<String, dynamic>? record,
);

/// An activity patch value equals the row's: typed carriers (`toolStuck`,
/// `spawnFailure`) are maps, so a heartbeat repeating one compares by content.
bool _sameActivityValue(Object? held, Object? next) =>
    held == next || (held is Map && next is Map && mapEquals(held, next));

/// Source store projection. Cold requests show a shell; refresh failures
/// preserve accepted rows and carry a separate error. Every response is
/// fenced by scope and request revision. Borrowed editors share this object.
///
/// With [readDevice]/[writeDevice] the accepted rows of each kind (agents
/// with their tombstones, members, computers) are also kept on the device,
/// one record per kind under (origin, principal, server), stamped with the
/// role they were accepted under. Each new scope paints that record before
/// any response ([restored]); it is never an authorization grant: it is only
/// adopted for a kind the scope allows, under the same role, while no fresher
/// facts were accepted, and it is always revalidated by the scope's own read.
/// A record for another role, or for a kind the scope no longer allows, is
/// deleted. Accepted reads and realtime patches are written back (debounced,
/// see [persistDelay]); a 401/403 deletes the kind.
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

  /// Version of the on-device record layout.
  static const deviceRecordVersion = 1;

  /// Window in which accepted reads and realtime patches are coalesced into
  /// one device write per kind.
  static const persistDelay = Duration(milliseconds: 500);
  WorkspaceEntityScope? _scope;
  final _rows = <WorkspaceEntityKind, Map<String, Map<String, dynamic>>>{};
  final _states = <WorkspaceEntityKind, WorkspaceEntityLoadState>{};
  final _pending = <WorkspaceEntityKind, Future<void>>{};
  // Command responses accepted during a list read win over that older read.
  // Each buffer lives only as long as its request; later reads are authoritative.
  final _agentReadUpdates = <Map<String, Map<String, dynamic>>>{};
  final _activityVersions = <String, int>{};
  final _activity = <String, Map<String, dynamic>>{};

  /// Highest accepted `agent:activity` serverSeq per agent (Web
  /// agentActivitySeq); cleared on scope change and reconnect (`reset-seq`).
  final _activitySeq = <String, BigInt>{};
  final _tickets = <WorkspaceEntityKind, int>{};

  /// Authorized agent tombstones. They are not live entities (lookups and
  /// [rows] never return them) but still identify historical message senders.
  final _tombstones = <String, Map<String, dynamic>>{};

  /// Kinds that settled (accepted or failed) at least once in this scope.
  final _settled = <WorkspaceEntityKind>{};

  /// Kinds whose rows came from the device and await this scope's read.
  final _fromDevice = <WorkspaceEntityKind>{};

  /// Kinds the server refused (401/403) in this scope: never restored.
  final _denied = <WorkspaceEntityKind>{};

  /// Kinds read (at least started) from the server in this scope. A kind
  /// painted from the device is settled but still read once.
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

  /// Client clock for the upgrade grace windows (tests move it).
  DateTime Function() clock = DateTime.now;

  /// Client-only copies of facts the server row does not carry (Web
  /// `machineStore`): the upgrade request this client saw accepted, an
  /// Upgrade click whose POST has not settled, and when a live online to
  /// offline transition was seen. Never persisted; cleared with the scope.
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

  /// Computers held offline only because the server refused a Start with
  /// `machine_offline` (Web `computerOfflineFromRefusal`): no "offline since"
  /// is known for them. Cleared by the next status event or computer list.
  final _offlineFromRefusal = <String>{};
  final _upgradeDeadlines = <String, int>{};
  Timer? _upgradeTimer;
  final _dirty = <WorkspaceEntityKind>{}, _queued = <WorkspaceEntityKind>{};
  final _presence = WorkspaceAgentPresenceCache();
  late final _errorRefresh = AgentErrorRecordRefresh(
    reread: _rereadAgentRecord,
  );
  StreamSubscription<RaftEvent>? _subscription;

  /// Window in which catalog events (created/deleted/updated, machine
  /// transitions, member changes) are coalesced into one read per kind.
  static const reloadDelay = Duration(milliseconds: 150);

  /// Called by the owner on authority notification; lookup also fences itself.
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
    // Unwritten changes belong to the previous scope, which may have been
    // revoked: they are dropped, never written under the new one.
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

  /// When this client saw the live online to offline change of Computer [id]
  /// (Web `computerOfflineObservedAt`); null when it did not see one.
  int? computerOfflineObservedAtMs(String id) => _offlineObservedAt[id];

  /// Whether Computer [id] is offline only on a refused Start's word.
  bool computerOfflineFromRefusal(String id) =>
      _offlineFromRefusal.contains(id);

  /// A Start the server refused with `machine_offline` (Web
  /// `markMachineOfflineFromRefusal`): the Computer reads offline until its next
  /// status event or list, so the status chip, the card and Start agree even
  /// when this client missed the offline push. No "offline since" is recorded.
  void markComputerOfflineFromRefusal(String id) {
    final row = _rows[WorkspaceEntityKind.computers]?[id];
    if (_disposed || row == null || row['status'] != 'online') return;
    row['status'] = 'offline';
    _offlineFromRefusal.add(id);
    _computerRevision++;
    notifyListeners();
    _scheduleReload(const {WorkspaceEntityKind.computers});
  }

  /// Whether [machine] is restarting for an upgrade (see
  /// [computerUpgradeReconnect]). The one answer for the sidebar rows and the
  /// detail page. The directory rebuilds its listeners when a grace window
  /// ends, so a reader needs no timer of its own.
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

  /// The server accepted this client's Upgrade click (Web
  /// `setComputerUpgradeAccepted`): the page says "upgrading" from this
  /// answer, not from whichever later refresh carries the pending row.
  void acceptComputerUpgrade(String id, Map<String, dynamic> request) {
    synchronize();
    _upgradeAccepted[id] = AcceptedComputerUpgrade(
      Map<String, dynamic>.from(request),
      clock().millisecondsSinceEpoch,
    );
    _computerRevision++;
    notifyListeners();
  }

  /// Target version of an Upgrade click whose POST has not settled.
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

  /// Completes once the device records of the current scope were read and,
  /// when still valid, painted. Server selection waits for it before its
  /// first workspace frame.
  Future<void> get restored {
    synchronize();
    return _restoring;
  }

  /// True while the rows of [kind] are the device copy and this scope's own
  /// read has not been accepted yet (they are being revalidated).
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
          // A permission downgrade retires what the old role saved.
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
      // Another role (or an unknown layout) never paints; it is retired.
      writeDevice?.call(scope, kind, null);
      return;
    }
    // Fresher facts of this scope (an accepted read, or a refusal) win.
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

  /// Schedules a device write of [kind]'s current rows (or its deletion when
  /// the scope holds none).
  void _persist(WorkspaceEntityKind kind) {
    if (_disposed || writeDevice == null || _scope == null) return;
    _persistDirty.add(kind);
    _persistTimer ??= Timer(persistDelay, flushDevice);
  }

  /// Writes every scheduled change now (the owner calls this before it
  /// flushes or closes its device cache).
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

  // Message-author directory: one server-scoped projection shared by every
  // mounted chat, thread, activity and saved surface. It is cleared only when
  // the server-level identity (principal, server, generation, role or
  // capabilities) changes. Revalidation keeps the accepted lists in place.

  /// Agents, including authorized tombstones, as immutable rows.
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

  /// Changes whenever [authorAgents] or [authorMembers] is replaced/cleared.
  int get authorRevision {
    synchronize();
    return _authorRevision;
  }

  /// Changes whenever [authorAgents] is replaced or cleared.
  int get agentRevision {
    synchronize();
    return _agentRevision;
  }

  /// Changes whenever an agents request starts.
  int get agentRequestRevision => _agentRequests;

  /// Changes whenever a computer row is accepted, patched (status,
  /// capabilities) or cleared. Agent presence patches never change it.
  int get computerRevision {
    synchronize();
    return _computerRevision;
  }

  /// True only while the current scope has no settled author data yet. A
  /// revalidation of accepted lists never reports loading.
  bool get authorsLoading {
    synchronize();
    final scope = _scope;
    if (_disposed || scope == null) return false;
    return [
      WorkspaceEntityKind.agents,
      WorkspaceEntityKind.members,
    ].any((kind) => scope.allows(kind) && !_settled.contains(kind));
  }

  /// Starts the author lists once per scope; accepted or in-flight lists are
  /// reused by every surface.
  void ensureAuthors() =>
      ensure(const [WorkspaceEntityKind.agents, WorkspaceEntityKind.members]);

  /// Starts each kind that has not settled (or was only painted from the
  /// device) in this scope. Accepted or in-flight lists are reused, so a
  /// revisited surface renders its rows at the first frame without a request. [retryFailed] also re-reads a kind whose
  /// last read failed (a surface the user explicitly opens again).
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

  /// True once [kind] was accepted or failed in the current scope. A
  /// revalidation of a settled kind never makes it unsettled again.
  bool settled(WorkspaceEntityKind kind) {
    synchronize();
    return _settled.contains(kind);
  }

  /// True when [id] is an authorized deleted agent (a tombstone).
  bool agentDeleted(String id) {
    synchronize();
    return !_disposed &&
        _scope?.allows(WorkspaceEntityKind.agents) == true &&
        _tombstones.containsKey(id);
  }

  /// Supersedes any in-flight author read (reconnect/conflict reconcile). The
  /// previous lists stay visible until the replacement is accepted.
  void revalidateAuthors() {
    for (final kind in [
      WorkspaceEntityKind.agents,
      WorkspaceEntityKind.members,
    ]) {
      unawaited(refresh(kind, force: true));
    }
  }

  /// Reconnect and foreground recovery share one list authority, including
  /// Computers whose edge events may have been missed while disconnected.
  void revalidateLive() {
    for (final kind in WorkspaceEntityKind.values) {
      unawaited(refresh(kind, force: true));
    }
  }

  /// Bounded status reconciliation; ordinary presence remains push-driven.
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

  /// The most recent admitted presence change. A null id replaces the catalog;
  /// a reader that missed several revisions must recheck its observed senders.
  ({int revision, String? id}) get agentPresenceChange {
    synchronize();
    return _presence.change;
  }

  /// Shared immutable sender fields, including historical deleted authors.
  /// Permission checks precede every lookup, including a cached one.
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

  /// Latest published Computer version from the machines read
  /// (`{machines, latestComputerVersion}`, Web machineStore.ts:280); the
  /// Computers rail and detail compare each row against it.
  String? get latestComputerVersion {
    synchronize();
    return _scope?.allows(WorkspaceEntityKind.computers) == true
        ? _latestComputerVersion
        : null;
  }

  String? _latestComputerVersion;

  /// Release notes of that latest version (`latestComputerReleaseNotes` on the
  /// same read, Web machineStore.ts:339); null when the server sent none.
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
    final revalidate = !_requested.add(kind) || force;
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
    // Defer notification: a mounted panel can start loading in initState while
    // the workspace is building. Its first frame reads state synchronously.
    // ignore: raft_lints/avoid_unreviewed_idle_work -- One-shot deferral out of a build or notification; the callback does not schedule another microtask itself.
    scheduleMicrotask(() {
      if (_accepts(scope, epoch)) notifyListeners();
    });
    late final Future<void> pending;
    pending = (() async {
      try {
        Future<dynamic> read() => query(switch (kind) {
          WorkspaceEntityKind.agents => '/agents',
          WorkspaceEntityKind.computers =>
            '/servers/${scope.serverId}/machines',
          WorkspaceEntityKind.members => '/servers/${scope.serverId}/members',
        });
        final value = await Future.sync(
          () => existing != null
              ? RaftClient.runFresh(read)
              : revalidate
              ? RaftClient.runRevalidating(read)
              : read(),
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
          // agent:seen is monotonic across an older list snapshot.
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

  /// Accept one transport frame into the shared, scope-fenced directory.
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
          // Initial selection may still be loading; share those reads.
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
      // Source socketBridge agentActivity -> agentStore.updateActivity.
      case 'agent:activity' when agents:
        final id = payload['agentId'];
        if (id is! String) return;
        // Web applySocketActivity: activityKind ?? activity must be a known
        // activity, and a serverSeq at or below the held one is stale.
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
          // Same key as the REST row's `activityDetailKind`.
          'activityDetailKind': detailKind,
          'detailKind': detailKind,
          // Web agentStore keeps the typed `spawnFailure` carrier only while
          // the state is the runtime_unavailable frame; the lookup reason it
          // carries decides the "not installed" wording.
          'spawnLookupReason': spawnLookupReason(
            detailKind,
            payload['spawnFailure'],
          ),
          // The whole carrier: the failed-start text is chosen by its
          // `reason`, `model` and `autoRestartPaused`.
          'spawnFailure': spawnFailureCarrier(
            detailKind,
            payload['spawnFailure'],
          ),
          // Web updateActivity keeps `toolStuck` only when the frame carries
          // one: a frame without it clears the stuck notice.
          'toolStuck': toolStuckCarrier(payload['toolStuck']),
          // Web v1.24 attachSocketTypedCarriers: held sign-in, error code,
          // delivery / wake counts (each only on its own state).
          ...activityStatusCarriers(
            activity: kind,
            detailKind: detailKind as String,
            payload: payload,
          ),
        };
        _activityVersions[id] = (_activityVersions[id] ?? 0) + 1;
        _activity[id] = patch;
        // Web observeAgentActivityForErrorRecord: a new fact showing an error
        // the record does not describe yet schedules one re-read; a heartbeat
        // or probe reply only restates the state.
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
        // A heartbeat repeating the accepted activity changes nothing.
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
      // Source agentStore.applyAgentSeen: monotonic, no request.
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
      // Source agentStore.updateAgentSession: identity-preserving no-op when
      // the session is unchanged, no request.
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
      // Source agent:created/deleted -> loadAgents; agent:updated ->
      // reloadAgentsAfterServerChange. Only the agent list is re-read; the
      // pushed row (or tombstone) is visible before that read lands.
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
      // A finished migration changes the agent's computer but broadcasts no
      // agent:updated; Web re-reads agents (loadAgents) when its migration
      // section watches the run end. Done here for every terminal state so
      // memory and the device record follow it whether or not the page is open.
      case 'agent:migration-updated' when agents:
        final phase = migrationPhase(payload['state'] as String?);
        if (phase == 'completed' || phase == 'failed' || phase == 'canceled') {
          _scheduleReload(const {WorkspaceEntityKind.agents});
        }
      // Source machineEvents applyStatus: statusVersion-gated patch. A stale or
      // duplicate frame is a no-op; an accepted transition (or an unknown
      // machine coming online) asks for the machines-and-agents recovery read.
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
      // Source machineEvents applyCapabilities: patch only.
      case 'machine:capabilities' when computers:
        final id = payload['machineId'];
        if (id is! String) return;
        final row = _rows[WorkspaceEntityKind.computers]?[id];
        if (row == null) return;
        final patch = <String, dynamic>{
          if (payload['runtimes'] is List)
            'runtimes': List<dynamic>.from(payload['runtimes'] as List),
          // Source applyCapabilities (task #1268): an explicit detection
          // state wins; an event that carries an inventory but no state is a
          // synchronous, authoritative inventory and ends an earlier
          // detecting / did-not-finish state; one without an inventory never
          // touches the list.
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
            // Web v1.24 applyCapabilities: the host facts and the floor verdict.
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
      // Source machine:updated / machine:upgrade-request / successful restart:
      // re-read the machine list only.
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
      // Web v1.24 agentActivityState: the coarse state of an agent this
      // socket gets no detailed push for takes the same path, no detail.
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
      // Web v1.24 userProfileUpdated.ts: patch that one member in place (no
      // member-list read); every other member keeps its object.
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
      // Source refreshMembersForServer: re-read members of the current server.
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

  /// Web `refreshAgentRecord`: re-reads one listed agent (`GET /agents/:id`)
  /// and replaces its row in place, keeping the live activity (the socket's is
  /// newer). For a field the server does not push, such as the stored
  /// `lastRuntimeError`.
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
    } catch (_) {
      // The next distinct error asks again.
    }
  }

  void _patchAgent(String id, bool Function(Map<String, dynamic> row) patch) {
    final row = _rows[WorkspaceEntityKind.agents]?[id];
    if (row != null && patch(row)) {
      _presence.invalidate(id);
      _persist(WorkspaceEntityKind.agents);
      notifyListeners();
    }
  }

  /// Accept a command response incrementally in the scope that issued it.
  /// The captured epoch also rejects a response after leaving and returning
  /// to an otherwise identical account/server/role.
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

  /// Accept a command's answer for one Computer incrementally, in the scope
  /// that issued it (Web machineStore `setMachineOwner`: merge the returned
  /// row, else patch locally). Returns the patch taker; a stale scope or a
  /// Computer that is gone is ignored.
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

  /// Re-reads the agent list through the same coalesced path as
  /// `agent:updated` (memory and device record both follow). For changes the
  /// server makes without broadcasting an agent update, such as a migration
  /// moving an agent to another computer.
  void reloadAgents() => _scheduleReload(const {WorkspaceEntityKind.agents});

  /// Coalesces a burst of catalog events into one read per affected kind.
  /// Nothing is read before the directory has been started by a surface.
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

  /// Source reloadAgentsAfterServerChange: a read already in flight may have
  /// been answered before the change, so wait for it and read once more.
  /// Several changes during the same wait share that one extra read.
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
    // Unflushed device writes are dropped: the owner flushes before closing.
    _persistTimer?.cancel();
    _persistDirty.clear();
    _subscription?.cancel();
    super.dispose();
  }
}

/// Follows one facet of a [WorkspaceEntityDirectory] (for example the
/// identity lists through [WorkspaceEntityDirectory.authorRevision]) and
/// notifies only when [select] returns a different value. Presence patches
/// (agent:activity/seen/session) then never reach a surface that does not
/// render them.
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
