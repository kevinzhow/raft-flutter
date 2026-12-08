import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';

import 'burst_reads.dart';
import 'resource_row_reconcile.dart' show rowDeepEquals;
import 'user_error.dart';
import 'workspace_domain_ports.dart';
import 'workspace_session_bindings.dart';
import 'workspace_session_context.dart';

/// Receiver-local server directory, membership and ordered server hydration.
/// Connection liveness and feature evaluation remain separate session owners.
class WorkspaceServerDirectory {
  WorkspaceServerDirectory({
    required this.context,
    required this.transport,
    required this.device,
    required this.entries,
    required this.directory,
    required this.presentation,
    required this.messages,
    required this.drafts,
    required this.revocations,
    required BurstReads burstReads,
    required this.clientOwnership,
    required this.ensureIdentity,
    required this.quietFailure,
    required this.staleScope,
  }) : _burstAt = burstReads;
  final WorkspaceSessionContext context;
  final WorkspaceTransportPort transport;
  final WorkspaceDevicePort device;
  final WorkspaceSessionEntries entries;
  final WorkspaceSessionChannels directory;
  final WorkspaceSessionPresentation presentation;
  final WorkspaceSessionMessages messages;
  final WorkspaceSessionDrafts drafts;
  final WorkspaceSessionRevocations revocations;
  final BurstReads _burstAt;
  final bool Function() clientOwnership;
  final VoidCallback ensureIdentity;
  final bool Function(Object) quietFailure, staleScope;
  List<RaftRecord> servers = [];
  RaftRecord? server;
  int _membershipRevision = 0, _membershipRequest = 0;
  int planRevision = 0;

  /// The server whose channel lists were last read from it, not the device
  /// cache (Web channelStore `loading` over): until then an empty list is
  /// not yet known to be empty.
  String? listedServerId;

  RaftClient get client => transport.client;
  List<RaftChannel> get channels => directory.channels;
  set channels(List<RaftChannel> value) => directory.assignChannels(value);
  List<RaftChannel> get dms => directory.dms;
  set dms(List<RaftChannel> value) => directory.assignDms(value);
  set unread(Map<String, int> value) => directory.assignUnread(value);
  RaftChannel? get channel => presentation.channel;
  set channel(RaftChannel? value) => presentation.setSelectedChannel(value);
  String get section => presentation.section;
  set section(String value) => presentation.assignSection(value);
  set error(String? value) => presentation.assignError(value);
  set loading(bool value) => presentation.assignLoading(value);
  Set<String> get revokedServers => revocations.revokedServers;
  void revokeChannel(String id) => context.transitions.revokeChannel(id);
  void patchServerRows(RaftRecord Function(RaftRecord) patch) {
    servers = servers.map(patch).toList();
    if (server != null) server = patch(server!);
  }

  bool can(String capability, {RaftChannel? resource}) =>
      raftCanInWorkspace(server?.string('role'), capability, channel: resource);

  Future<void> _saveServers(List<RaftRecord> rows) =>
      device.save('servers', '', [for (final s in rows) s.json], server: '');

  List<RaftRecord> _cachedServers(List cached) => [
    for (final row in cached)
      if (RaftRecord(Map<String, dynamic>.from(row)) case final s
          when !revokedServers.contains(s.id))
        s,
  ];

  ({
    bool Function() current,
    List<RaftRecord> Function(List<RaftRecord>) admit,
    void Function() syncGen,
  })
  _membershipRead({bool checkGen = true, bool checkPrincipal = true}) {
    var generation = client.generation;
    final principal = client.user?.id,
        request = ++_membershipRequest,
        revision = _membershipRevision,
        revokedBefore = {...revokedServers};
    return (
      current: () =>
          !context.disposed &&
          request == _membershipRequest &&
          revision == _membershipRevision &&
          (!checkGen || generation == client.generation) &&
          (!checkPrincipal ||
              (principal != null && principal == client.user?.id)),
      admit: (fetched) {
        final accepted = [
          for (final s in fetched)
            if (!revokedServers.contains(s.id) || revokedBefore.contains(s.id))
              s,
        ];
        revokedServers.removeAll(accepted.map((s) => s.id));
        return accepted;
      },
      syncGen: () => generation = client.generation,
    );
  }

  Future<bool> loadServerDirectory({
    bool cachedFirst = false,
    void Function()? onCacheMiss,
  }) => _burstAt.directoryRead(() async {
    if (!clientOwnership()) {
      throw StateError('A borrowed editor cannot load the server directory.');
    }
    if (client.user?.id == null) return false;
    final read = _membershipRead();
    if (client.restoredOffline || cachedFirst) {
      final cached = await device.read('servers', '', server: '');
      if (!read.current()) return false;
      if (cached is List && cached.isNotEmpty) {
        servers = _cachedServers(cached);
        context.changed();
        if (cachedFirst) unawaited(entries.revalidateServerDirectory());
        return true;
      }
    }
    onCacheMiss?.call();
    final fetched = await client.servers();
    if (!read.current()) return false;
    servers = read.admit(fetched);
    await _saveServers(servers);
    if (!read.current()) return false;
    context.changed();
    return true;
  });

  Future<List<RaftChannel>?> cachedChannelDirectory(String serverId) async {
    if (context.disposed || revokedServers.contains(serverId)) return null;
    final cached = await device.read('channels', '', server: serverId);
    if (cached is! Map ||
        context.disposed ||
        revokedServers.contains(serverId)) {
      return null;
    }
    try {
      return [
        for (final key in const ['channels', 'dms'])
          for (final row in cached[key] as List)
            RaftChannel(Map<String, dynamic>.from(row as Map)),
      ];
    } catch (_) {
      return null;
    }
  }

  Future<void> revalidateServerDirectory() => _burstAt.directoryRead(() async {
    final principal = client.user?.id;
    final read = _membershipRead(checkGen: false);
    await client.sessionValidated;
    if (!read.current() || client.restoredOffline) return;
    final List<RaftRecord> fetched;
    try {
      fetched = await client.accountServers();
    } catch (_) {
      return;
    }
    if (!read.current()) return;
    final accepted = read.admit(fetched);
    final ids = {for (final s in accepted) s.id};
    for (final held in [...servers]) {
      if (!ids.contains(held.id)) entries.revokeServer(held.id);
    }
    final selected = server;
    if (selected != null && !ids.contains(selected.id)) {
      entries.revokeServer(selected.id);
    }
    servers = accepted;
    _saveServers(accepted);
    final held = server;
    final fresh = held == null
        ? null
        : accepted.where((s) => s.id == held.id).firstOrNull;
    if (held != null && fresh != null) {
      final role = fresh.string('role');
      if (role != held.string('role')) {
        entries.applyMembershipRole({
          'userId': principal,
          'serverId': held.id,
          'role': role,
        });
        server = fresh;
        context.changed();
        await directory.refreshChannels(quietErrors: true);
        final open = channel;
        if (!context.disposed && open != null && server?.id == held.id) {
          unawaited(
            messages.selectChannel(
              open,
              navigate: false,
              preserveThread: true,
              autoRead: false,
            ),
          );
        }
        return;
      }
      if (!rowDeepEquals(fresh.json, held.json)) server = fresh;
    }
    context.changed();
  });

  Future<void> bootstrap() async {
    final source = entries.sessionSource;
    if (source != null) return source.bootstrap();
    if (!clientOwnership()) {
      throw StateError('A borrowed editor cannot bootstrap a session.');
    }
    final read = _membershipRead(checkPrincipal: client.user?.id != null);
    loading = true;
    error = null;
    context.changed();
    try {
      final cached = await device.read('servers', '', server: '');
      if (!read.current()) return;
      if (cached is List) servers = _cachedServers(cached);
      context.changed();
      if (servers.isNotEmpty && client.restoredOffline) {
        await entries.selectServer(servers.first);
        return;
      }
      final fetched = await client.servers();
      if (!read.current()) return;
      servers = read.admit(fetched);
      await _saveServers(servers);
      if (!read.current()) return;
      if (servers.isNotEmpty) await entries.selectServer(servers.first);
    } catch (e) {
      if (!staleScope(e) && read.current()) {
        error = userErrorText(e, where: 'load servers');
      }
    } finally {
      if (!context.disposed) {
        loading = false;
        context.changed();
      }
    }
  }

  Future<void> selectServer(
    RaftRecord next, {
    void Function()? onHydrated,
    void Function()? onCacheMiss,
  }) async {
    // A live mobile page presents the source's session; the source selects.
    final source = entries.sessionSource;
    if (source != null) {
      return source.selectServer(
        next,
        onHydrated: onHydrated,
        onCacheMiss: onCacheMiss,
      );
    }
    if (!clientOwnership()) {
      throw StateError('A borrowed editor cannot select a server.');
    }
    if (revokedServers.contains(next.id)) return;
    final selection = context.transitions.selectServer(next);
    final selectionAtStart = messages.channelGeneration,
        threadAtStart = messages.threadGeneration,
        navigationAtStart = presentation.navigationRevision;
    context.changed();
    final generation = client.generation;
    final replyIdentity = context.syncIdentity();
    final cached = await device.read('channels', '');
    await selection.restoredEntities;
    await selection.restoredTranslations;
    if (generation != client.generation) return;
    if (cached is Map) {
      channels = (cached['channels'] as List)
          .map((e) => RaftChannel(Map<String, dynamic>.from(e)))
          .toList();
      dms = (cached['dms'] as List)
          .map((e) => RaftChannel(Map<String, dynamic>.from(e)))
          .toList();
      final last = await device.read('selection', '');
      final initial =
          [...channels, ...dms].where((c) => c.id == last).firstOrNull ??
          channels.where((c) => c.joined && !c.archived).firstOrNull;
      if (initial != null) {
        channel = initial;
        // A principal/role change before this point retires its summaries.
        final replyAuthority = replyIdentity == context.syncIdentity()
            ? messages.replyToken(initial.id)
            : '';
        final request = messages.hydrationRequest(
          allowed: () => generation == client.generation,
        );
        final page = await device.read('window', initial.id);
        if (generation != client.generation) return;
        if (messages.restoreCachedTail(
          initial.id,
          page,
          request,
          replyAuthority: replyAuthority,
          replace: true,
        )) {
          await drafts.restoreDraft(initial.id);
        }
      }
      context.changed();
    }
    final cachedFrontiers = await device.read('read-frontiers', '');
    if (generation != client.generation) return;
    directory.readState.restore(
      cachedFrontiers,
      serverId: next.id,
      principalId: client.user!.id,
    );
    final cachedUnread = await device.read('unread', '');
    if (generation != client.generation) return;
    if (cachedUnread is Map) {
      unread = {
        for (final entry in cachedUnread.entries)
          if (entry.value is int && entry.value >= 0)
            '${entry.key}': entry.value,
      };
    }
    context.changed();
    if (cached is Map) {
      onHydrated?.call();
    } else {
      onCacheMiss?.call();
    }
    final readGeneration = directory.readState.generation;
    List<List<RaftChannel>> values;
    try {
      values = await Future.wait([
        client.channels(),
        client.channels(dm: true),
      ]);
    } catch (e) {
      if (isNotServerMember(e) && generation == client.generation) {
        entries.revokeServer(next.id);
        await entries.recoverMembership();
        loading = false;
        context.changed();
        return;
      }
      if (generation == client.generation) {
        error = userErrorText(e, where: 'load channels');
        listedServerId = next.id;
        loading = false;
        context.changed();
      }
      return;
    }
    if (generation != client.generation) return;
    final accessible = [...values[0], ...values[1]].map((c) => c.id).toSet();
    for (final old in [...channels, ...dms]) {
      if (!accessible.contains(old.id)) revokeChannel(old.id);
    }
    channels = values[0];
    dms = values[1];
    listedServerId = next.id;
    // A cached selection adopts its fresh row. When the fresh row changes
    // the window authority, the cached rows are not shown under it: the
    // selection is revalidated below (or by the newer selection in flight).
    final held = channel;
    final freshHeld = held == null
        ? null
        : [...channels, ...dms].where((c) => c.id == held.id).firstOrNull;
    var heldAuthorityChanged = false;
    if (held != null && freshHeld != null && !identical(held, freshHeld)) {
      final before = messages.windowAuthority();
      channel = freshHeld;
      heldAuthorityChanged = before != messages.windowAuthority();
    }
    // The cache-painted workspace is already on screen: show the fresh lists
    // (and any revocation) now, not after the unread read below.
    context.changed();
    await device.save('channels', '', {
      'channels': channels.map((c) => c.json).toList(),
      'dms': dms.map((c) => c.json).toList(),
    });
    // The cache write yields: a sign-out meanwhile clears `client.user`.
    if (generation != client.generation) return;
    final principalId = client.user?.id;
    if (principalId == null) return;
    for (final c in [...channels, ...dms]) {
      directory.readState.consumeSnapshot(
        c.json['readState'],
        serverId: next.id,
        principalId: principalId,
        scopeId: c.id,
        generationAtRequest: readGeneration,
      );
    }
    client.connect();
    await directory.refreshUnread();
    if (generation != client.generation) return;
    final joined = channels.where((c) => c.joined && !c.archived).toList();
    if (joined.isNotEmpty &&
        selectionAtStart == messages.channelGeneration &&
        threadAtStart == messages.threadGeneration) {
      final selected =
          joined.where((c) => c.id == channel?.id).firstOrNull ?? joined.first;
      if (presentation.mobileNavigation && section == 'home') {
        channel = selected;
        await drafts.restoreDraft(selected.id);
      } else {
        // A location the app root applied over the cache-painted workspace
        // (e.g. a remembered non-chat page) keeps its section.
        await messages.selectChannel(
          selected,
          navigate: navigationAtStart == presentation.navigationRevision,
        );
      }
    } else if (heldAuthorityChanged &&
        channel != null &&
        identical(channel, freshHeld)) {
      await messages.selectChannel(
        channel!,
        navigate: false,
        preserveThread: true,
        autoRead: false,
      );
    }
    context.changed();
  }

  void applyMembershipRole(dynamic payload) {
    if (payload is! Map ||
        payload['userId'] != client.user?.id ||
        payload['serverId'] is! String ||
        payload['role'] is! String) {
      return;
    }
    final id = payload['serverId'] as String, role = payload['role'] as String;
    if (!servers.any((s) => s.id == id) && server?.id != id) return;
    _membershipRevision++;
    _membershipRequest++;
    final roleChanged = server?.id == id && server?.string('role') != role;
    _patchServerField(id, 'role', role);
    if (server?.id == id) {
      if (roleChanged) {
        client.invalidateServerReads(id);
        messages.invalidateAllReplyAuthority();
      }
      ensureIdentity();
      entries.refreshMessageSyncFlag();
      if (!presentation.canVisitSection(section)) section = 'chat';
    }
    _saveServers(servers);
    context.changed();
  }

  void _patchServerField(String id, String key, Object? value) =>
      patchServerRows(
        (v) => v.id == id ? RaftRecord({...v.json, key: value}) : v,
      );

  void consumeServerPlanUpdated(dynamic payload) {
    final id = payload is Map ? payload['serverId'] : null;
    final plan = payload is Map ? payload['plan'] : null;
    if (id is String && id.isNotEmpty && plan is String) {
      _patchServerField(id, 'plan', plan);
      _saveServers(servers);
    } else {
      unawaited(entries.recoverMembership(quietErrors: true));
    }
    planRevision++;
    context.changed();
  }

  void applyServerAvatar(String serverId, String? avatarUrl) {
    if (entries.sessionSource != null) {
      unawaited(entries.recoverMembership(quietErrors: true));
      return;
    }
    if (context.disposed) return;
    _patchServerField(serverId, 'avatarUrl', avatarUrl);
    _saveServers(servers);
    context.changed();
  }

  Future<void> recoverMembership({
    bool coalesce = false,
    bool quietErrors = false,
  }) async {
    if (entries.sessionSource != null) {
      return entries.sessionSource!.recoverMembership(quietErrors: quietErrors);
    }
    if (!clientOwnership() || coalesce && _burstAt.directoryReading) return;
    final read = _membershipRead(checkPrincipal: false);
    // Quiet reads must not hide a later device-write or projection failure.
    var readCompleted = false;
    try {
      final fetched = await client.servers();
      readCompleted = true;
      if (!read.current()) return;
      final current = read.admit(fetched);
      servers = current;
      await _saveServers(current);
      if (!read.current()) return;
      if (server != null && !current.any((s) => s.id == server!.id)) {
        entries.revokeServer(server!.id);
        read.syncGen();
        await entries.flushCache();
        if (!read.current()) return;
      }
      if (server == null && current.isNotEmpty) {
        await entries.selectServer(current.first);
        return;
      }
      if (server != null) {
        final next = current.where((s) => s.id == server!.id).firstOrNull;
        final roleChanged =
            next != null && next.string('role') != server!.string('role');
        client.checkServerReadAuthority(server, next);
        server = next;
        if (roleChanged) {
          messages.invalidateAllReplyAuthority();
          ensureIdentity();
          entries.refreshMessageSyncFlag();
        }
        if (!presentation.canVisitSection(section)) section = 'chat';
      }
      context.changed();
    } catch (e) {
      // Superseded reads and retired server scopes cannot publish a failure.
      if (!quietFailure(e) &&
          (!quietErrors || readCompleted) &&
          read.current()) {
        // ignore: raft_lints/avoid_imperative_notice_state -- Raised only for the latest membership request on the current client generation and not for rate-limited or stale-scope failures.
        presentation.setError(userErrorText(e, where: 'refresh servers'));
      }
    }
  }

  static bool isNotServerMember(Object failure) =>
      failure is RaftApiException &&
      failure.status == 403 &&
      failure.message == 'Not a member of this server';
}
