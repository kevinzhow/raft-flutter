import 'dart:async';
import 'dart:math';

import 'package:raft_client/raft_client.dart';
import 'package:raft_sync/raft_sync.dart';

import 'actor_directory.dart';
import 'channel_access_loss.dart';
import 'channel_roster_invalidations.dart';
import 'workspace_entity_directory.dart';
import 'workspace_session.dart';

class WorkspaceLiveSync {
  WorkspaceLiveSync._(this.client);
  final RaftClient client;

  static final _of = Expando<WorkspaceLiveSync>('workspace live sync');

  static WorkspaceLiveSync of(RaftClient client) =>
      _of[client] ??= WorkspaceLiveSync._(client);

  static const pullJitter = Duration(seconds: 2);
  static Random random = Random();

  Future<void> Function()? refreshFollowedThreads;

  SyncChangesSession? _sync;
  String? _scope;
  final _connected = <String>{};
  Timer? _pullTimer;

  bool bySync = false;

  SyncChangesSession? get syncSession => _sync;

  String? _currentScope() {
    final user = client.user?.id, server = client.serverId;
    return user == null || server == null
        ? null
        : '${client.origin}|${client.generation}|$user|$server';
  }

  void _synchronize(WorkspaceSession s) {
    final scope = _currentScope();
    if (scope == _scope) return;
    _scope = scope;
    _disposeSync();
    bySync = false;
    LiveGapFill.of(s.ledger).clear();
  }

  void _disposeSync() {
    _pullTimer?.cancel();
    _pullTimer = null;
    _sync?.dispose();
    _sync = null;
  }

  void receive(WorkspaceSession s, RaftEvent event) {
    _synchronize(s);
    final scope = _scope;
    if (scope == null) return;
    switch (event.name) {
      case 'connected':
        _onConnected(s, scope);
      case 'channel:updated':
        final p = event.payload;
        final row = p is Map && p.containsKey('channel') ? p['channel'] : p;
        if (row is Map &&
            row['joined'] == true &&
            row['id'] is String &&
            row['name'] is String) {
          ChannelAccessLoss.of(client).clear(row['id'] as String);
        }
    }
    switch (LiveEvent.read(event.name, event.payload)) {
      case SyncChangedEvent():
        final sync = _sync;
        if (sync != null && sync.hasCursor) _schedulePull(sync, Duration.zero);
      case ActorUpdatedEvent update:
        ActorDirectory.of(client).applyUpdated(update);
      case UserProfileUpdatedEvent update:
        final user = client.user;
        if (user != null &&
            user.id == update.userId &&
            update.profile.entries.any((e) => user.json[e.key] != e.value)) {
          client.user = RaftRecord({...user.json, ...update.profile});
          s.context.changed();
        }
      case AppearanceUpdatedEvent update:
        s.patchServerRows(
          (row) => row.id == update.serverId
              ? RaftRecord({...row.json, ...update.patch})
              : row,
        );
        s.context.changed();
      default:
    }
  }

  void _onConnected(WorkspaceSession s, String scope) {
    bySync = false;
    if (_connected.add(scope)) return;
    final sync = _ensureSync(s);
    bySync = true;
    if (sync.hasCursor) {
      _schedulePull(sync, pullJitter);
      return;
    }
    unawaited(
      sync.start().then((ok) {
        if (!identical(_sync, sync)) return;
        if (ok) {
          sync.resnapshotAll(SyncFetchReason.reconnect);
        } else {
          if (s.due('sidebar')) s.directory.loadSidebar();
          if (s.due('channels')) {
            unawaited(s.directory.refreshChannels(quietErrors: true));
          }
        }
      }),
    );
  }

  bool resumed(WorkspaceSession s) {
    _synchronize(s);
    final sync = _sync;
    if (sync == null || !sync.hasCursor) return false;
    _schedulePull(sync, pullJitter);
    return true;
  }

  void _schedulePull(SyncChangesSession sync, Duration max) {
    if (_pullTimer != null) return;
    // ignore: raft_lints/avoid_unreviewed_idle_work -- One-shot 0-2 s spread of a reconnect's sync pull (Web scheduleSyncPull); cancelled on scope change.
    _pullTimer = Timer(max * random.nextDouble(), () {
      _pullTimer = null;
      if (identical(_sync, sync)) unawaited(sync.pull());
    });
  }

  void _reloadAll(WorkspaceSession s) {
    s.directory.loadSidebar();
    unawaited(s.directory.refreshChannels(quietErrors: true));
    if (s.entityDirectory.started) s.entityDirectory.revalidateLive();
  }

  SyncChangesSession _ensureSync(WorkspaceSession s) {
    final current = _sync;
    final server = client.serverId!;
    if (current != null && current.serverId == server) return current;
    current?.dispose();
    final entities = s.entityDirectory;
    Future<void> refresh(WorkspaceEntityKind kind) =>
        entities.started ? entities.refresh(kind) : Future.value();
    return _sync = SyncChangesSession(
      serverId: server,
      fetch: (since) => client
          .getForServer(server, '/sync/changes', query: {'since': ?since})
          .timeout(syncChangesTimeout),
      isTransient: isTransientSyncError,
      loaders: {
        SyncListSnapshot.channels: SyncSnapshotLoader(
          load: (_) => s.directory.refreshChannels(quietErrors: true),
        ),
        SyncListSnapshot.channelMembers: SyncSnapshotLoader(
          load: (_) => s.directory.refreshChannels(quietErrors: true),
        ),
        SyncListSnapshot.serverMembers: SyncSnapshotLoader(
          load: (_) => refresh(WorkspaceEntityKind.members),
        ),
        SyncListSnapshot.agents: SyncSnapshotLoader(
          load: (_) => refresh(WorkspaceEntityKind.agents),
        ),
        SyncListSnapshot.machines: SyncSnapshotLoader(
          load: (_) => refresh(WorkspaceEntityKind.computers),
        ),
        SyncListSnapshot.inbox: SyncSnapshotLoader(
          load: (_) => s.activityUnreadIfBound?.refresh(),
        ),
        SyncListSnapshot.unread: SyncSnapshotLoader(
          load: (_) => s.directory.refreshUnread(),
        ),
        SyncListSnapshot.followedThreads: SyncSnapshotLoader(
          load: (_) => refreshFollowedThreads?.call(),
        ),
        SyncListSnapshot.sidebarOrder: SyncSnapshotLoader(
          load: (_) => s.directory.loadSidebar(),
        ),
        SyncListSnapshot.serverOrder: SyncSnapshotLoader(
          load: (_) =>
              s.entries.recoverMembership(coalesce: true, quietErrors: true),
        ),
      },
      refreshChannel: s.directory.refreshChannel,
      notifyChannelMembers: (id) {
        s.directory.channelRealtime('channel:members-updated', {
          'channelId': id,
        });
        ChannelRosterInvalidations.of(client).invalidate(id);
      },
      applyMessage: (row) {
        if (s.messages.consumeMessageEvent(RaftEvent('message:updated', row))) {
          s.context.changed();
        }
      },
      channelScopeChanged: (id, op) =>
          unawaited(ChannelAccessLoss.of(client).applyScopeChange(id, op)),
      onCursorDropped: () => _reloadAll(s),
    );
  }
}

bool isTransientSyncError(Object error) {
  if (error is TimeoutException) return true;
  if (error is FormatException) return false;
  if (error is! RaftApiException) return true;
  if (error.staleScope) return true;
  final status = error.status;
  return status == null || status >= 500 || status == 408 || status == 429;
}
