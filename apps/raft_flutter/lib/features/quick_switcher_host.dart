import 'dart:async';

import 'package:flutter/material.dart';

import 'workspace_host_scope.dart';

import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/raft_location.dart';
import '../data/recent_conversations.dart';
import '../data/search_memory.dart';
import '../data/workspace_controller.dart';
import '../data/workspace_entity_directory.dart';
import 'artifacts/artifact_models.dart';
import 'artifacts/artifact_viewer_page.dart' show openWorkspaceArtifact;
import 'private_route_guard.dart';
import 'quick_switcher.dart';
import 'quick_switcher_model.dart';
import 'rail_location_memory.dart';
import 'resource_search.dart';
import 'search_home.dart';
import 'search_sections.dart';
import 'task_content_slot.dart' show openTaskFromList;
import 'workspace_web_billing.dart';

class QuickSwitcherActions {
  const QuickSwitcherActions({
    required this.openConversation,
    required this.openDirectory,
    required this.openThread,
    required this.openMessage,
    required this.searchAll,
  });

  final Future<void> Function(RaftChannel channel) openConversation;

  final void Function(RaftRoute route, String id) openDirectory;
  final Future<void> Function({
    required String parentChannelId,
    required String parentMessageId,
    required String messageId,
    required String threadChannelId,
  })
  openThread;
  final Future<void> Function(String channelId, String? messageId) openMessage;

  final void Function(String query) searchAll;
}

enum QuickSwitcherEntry { rail, shortcut, channel }

class QuickSwitcherHost {
  QuickSwitcherHost({
    required WorkspaceController controller,
    required this.actions,
    RecentConversationStore? recents,
    SearchMemoryStore? searchMemory,
    this.clock,
    this.searchAnchor,
  }) : w = controller,
       recents = recents ?? RecentConversationStore(),
       searchMemory = searchMemory ?? SearchMemoryStore(clock: clock) {
    w.addListener(changed);
    changed();
  }

  WorkspaceController w;
  final QuickSwitcherActions actions;
  final RecentConversationStore recents;
  final SearchMemoryStore searchMemory;

  final railMemory = RailLocationMemory();
  final DateTime Function()? clock;
  final Rect? Function()? searchAnchor;

  final searchKey = GlobalKey();
  final searchTriggerFocus = FocusNode(debugLabel: 'Workspace search trigger');
  Rect? searchBarRect() {
    final context = searchKey.currentContext;
    if (context == null || !WorkspaceHostScope.showsTopBar(context)) {
      return null;
    }
    final box = context.findRenderObject() as RenderBox?;
    return box == null || !box.hasSize
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
  }

  RawDialogRoute<void>? route;
  String? openedAuthority, lastVisit, lastVisitScope;
  bool _disposed = false;

  void rebind(WorkspaceController controller) {
    if (identical(controller, w)) return;
    close();
    w.removeListener(changed);
    w = controller;
    lastVisit = lastVisitScope = null;
    _catalog = null;
    w.addListener(changed);
    changed();
  }

  void dispose() {
    _disposed = true;
    close();
    w.removeListener(changed);
    recents.dispose();
    searchTriggerFocus.dispose();
  }

  RecentConversationScope? get recentScope {
    final server = w.server?.id, principal = w.client.user?.id;
    return server == null || principal == null
        ? null
        : RecentConversationScope(w.client.origin, server, principal);
  }

  SearchMemoryScope? get memoryScope {
    final server = w.server?.id, principal = w.client.user?.id;
    return server == null || principal == null
        ? null
        : SearchMemoryScope(w.client.origin, server, principal);
  }

  void changed() {
    if (_disposed) return;
    if (route != null && openedAuthority != directoryAuthority(w)) close();
    recordVisit();
    railMemory.record(w);
  }

  void recordVisit() {
    final channel = w.section == 'chat' ? w.channel : null;
    final scope = recentScope;
    if (channel == null || scope == null || channel.type == 'thread') return;
    if (lastVisit == channel.id && lastVisitScope == scope.key) return;
    if (![...w.channels, ...w.dms].any((c) => c.id == channel.id)) return;
    lastVisit = channel.id;
    lastVisitScope = scope.key;
    recents.recordVisit(scope, channel.id);
  }

  QuickSwitcherCatalog? _catalog;
  Object? _channels, _dms, _agents, _members, _hidden;
  int _computerRevision = -1;
  bool _machines = false;
  String? _principal;
  List<Map<String, dynamic>> _computers = const [];

  QuickSwitcherData data() {
    final directory = w.services.entityDirectory;
    final principal = w.client.user?.id;
    final machines = w.can('viewMachines');
    if (machines) directory.ensure(const [WorkspaceEntityKind.computers]);
    final agents = directory.authorAgents, members = directory.authorMembers;
    final hidden = w.sidebarOrder['hiddenDmIds'];
    final computerRevision = machines ? directory.computerRevision : -1;
    if (_catalog == null ||
        !identical(_channels, w.channels) ||
        !identical(_dms, w.dms) ||
        !identical(_agents, agents) ||
        !identical(_members, members) ||
        !identical(_hidden, hidden) ||
        _computerRevision != computerRevision ||
        _machines != machines ||
        _principal != principal) {
      if (_computerRevision != computerRevision || _machines != machines) {
        _computers = machines
            ? directory.rows(WorkspaceEntityKind.computers)
            : const [];
      }
      _channels = w.channels;
      _dms = w.dms;
      _agents = agents;
      _members = members;
      _hidden = hidden;
      _computerRevision = computerRevision;
      _machines = machines;
      _principal = principal;
      _catalog = QuickSwitcherCatalog(
        channels: [for (final c in w.channels) c.json],
        dms: [for (final c in w.dms) c.json],
        computers: _computers,
        agents: agents,
        people: members,
        principal: principal,
        hiddenDmIds: hidden is List ? hidden.whereType<String>().toSet() : {},
      );
    }
    return QuickSwitcherData(
      catalog: _catalog!,
      visited: recents.idsFor(recentScope),
      excludeChannelId: w.section == 'chat' ? w.channel?.id : null,
      agents: agents,
      members: members,
      currentUser: w.client.user?.json,
      origin: w.client.origin,
      channels: [for (final c in w.channels) c.json],
      dms: [for (final c in w.dms) c.json],
      plan: w.server?.string('plan', 'free') ?? 'free',
    );
  }

  bool get isOpen => route?.isActive ?? false;

  QuickSwitcherSeed seed(QuickSwitcherEntry entry, {String? channelId}) {
    final scope = memoryScope;
    switch (entry) {
      case QuickSwitcherEntry.rail:
        if (scope != null) {
          searchMemory.saveState(scope, const SearchStateSnapshot());
        }
        return const QuickSwitcherSeed();
      case QuickSwitcherEntry.channel:
        final state = SearchStateSnapshot(channelId: channelId);
        if (scope != null) searchMemory.saveState(scope, state);
        return QuickSwitcherSeed(state: state, deferUntilQuery: true);
      case QuickSwitcherEntry.shortcut:
        final state = scope == null
            ? const SearchStateSnapshot()
            : searchMemory.loadSync(scope).state;
        return QuickSwitcherSeed(state: state, selectQuery: true);
    }
  }

  void open(
    BuildContext context, {
    QuickSwitcherEntry entry = QuickSwitcherEntry.shortcut,
    String? channelId,
  }) {
    if (isOpen || w.server == null) return;
    final navigator = Navigator.of(context, rootNavigator: true);
    openedAuthority = directoryAuthority(w);
    final seeded = seed(entry, channelId: channelId);
    w.services.entityDirectory.ensureAuthors();
    final created = RawDialogRoute<void>(
      barrierDismissible: true,
      barrierColor: RaftQuickSwitcherLayer.barrierColor,
      barrierLabel: 'Close search',
      transitionDuration: Duration.zero,
      pageBuilder: (_, _, _) => RaftQuickSwitcherLayer(
        child: QuickSwitcher(
          listenable: Listenable.merge([
            w,
            w.services.entityDirectory,
            recents,
          ]),
          data: data,
          clock: clock,
          searchAnchor: searchAnchor ?? searchBarRect,
          seed: seeded,
          authority: openedAuthority!,
          onStateChanged: saveState,
          snapshot: () => lastSearch,
          onSnapshot: (snapshot) => lastSearch = snapshot,
          onClose: dismiss,
          onOpenEntity: openEntity,
          onOpenMessage: openMessage,
          onSearchAll: searchAll,
          searchMessages: searchMessages,
          entityExpansion: SearchEntityExpansion.of(searchMemory),
          onUpgrade: () =>
              openWebBillingOrToast(context, w, gate: WebBillingGate.history),
          appSearchWorkspace: w,
          onOpenArtifact: (card, query) {
            close();
            unawaited(remember(query: query));
            unawaited(
              openWorkspaceArtifact(
                context,
                w,
                ArtifactLinkTarget(card.id),
                seed: card,
              ),
            );
          },
        ),
      ),
    );
    route = created;
    unawaited(
      navigator.push(created).whenComplete(() {
        if (identical(route, created)) {
          route = null;
          restoreTriggerFocus();
        }
      }),
    );
  }

  void dismiss() {
    close();
    restoreTriggerFocus();
  }

  void restoreTriggerFocus() {
    if (!_disposed && searchBarRect() != null) {
      searchTriggerFocus.requestFocus();
    }
  }

  void close() {
    final current = route;
    route = null;
    if (current != null && current.isActive) {
      current.navigator?.removeRoute(current);
    }
  }

  QuickSwitcherSnapshot? lastSearch;

  void saveState(SearchStateSnapshot state) {
    final scope = memoryScope;
    if (scope != null && !_disposed) searchMemory.saveState(scope, state);
  }

  Future<Object?> searchMessages(Map<String, dynamic> params) async {
    final authority = directoryAuthority(w);
    final value = await w.query('/messages/search', query: params);
    if (_disposed || authority != directoryAuthority(w)) return const [];
    return value;
  }

  Future<void> remember({
    SearchEntity? entity,
    String? channelId,
    required String query,
  }) async {
    final scope = memoryScope;
    if (scope == null) return;
    await searchMemory.load(scope);
    if (_disposed || memoryScope?.key != scope.key) return;
    if (query.trim().isNotEmpty) searchMemory.rememberQuery(scope, query);
    final key = entity != null
        ? searchUsageEntityKey(entity)
        : channelId == null
        ? null
        : usageKeyOfChannel(channelId);
    if (key != null) searchMemory.recordOpen(scope, key);
  }

  String? usageKeyOfChannel(String channelId) {
    final channel = [
      ...w.channels,
      ...w.dms,
    ].where((c) => c.id == channelId).firstOrNull;
    if (channel == null) return null;
    final peer = channel.json['peerId'];
    if (channel.type == 'dm') {
      if (peer is! String) return null;
      return switch (channel.json['peerType']) {
        'agent' => 'agent:$peer',
        'user' => 'human:$peer',
        _ => null,
      };
    }
    return 'channel:$channelId';
  }

  Future<void> openEntity(SearchEntity entity, String query) async {
    final authority = directoryAuthority(w);
    close();
    if (entity.kind == 'computer') {
      actions.openDirectory(RaftRoute.computer, entity.id);
      return;
    }
    unawaited(remember(entity: entity, query: query));
    if (entity.kind == 'channel') {
      final channel = [
        ...w.channels,
        ...w.dms,
      ].where((c) => c.id == entity.id).firstOrNull;
      if (channel != null) await actions.openConversation(channel);
      return;
    }
    await _openPeer(entity.id, entity.kind == 'agent', authority);
  }

  Future<void> _openPeer(String id, bool agent, String authority) async {
    final existing = w.dms
        .where(
          (c) =>
              c.json['peerId'] == id &&
              c.json['peerType'] == (agent ? 'agent' : 'user'),
        )
        .firstOrNull;
    if (existing != null) {
      await actions.openConversation(existing);
      return;
    }
    try {
      final result = await w.command(
        'POST',
        '/channels/dm',
        data: {agent ? 'agentId' : 'userId': id},
      );
      if (_disposed || authority != directoryAuthority(w)) return;
      if (result is Map && result['id'] is String) {
        await w.refreshChannels();
        if (_disposed || authority != directoryAuthority(w)) return;
        await actions.openConversation(
          RaftChannel(Map<String, dynamic>.from(result)),
        );
        return;
      }
    } catch (_) {
      if (_disposed || authority != directoryAuthority(w)) return;
    }
    actions.openDirectory(agent ? RaftRoute.agent : RaftRoute.human, id);
  }

  Future<void> openMessage(Map<String, dynamic> row, String query) async {
    close();
    final channelId = row['channelId'], messageId = row['id'];
    if (channelId is! String || messageId is! String) return;
    if (row['channelType'] == 'task' &&
        openTaskFromList(w, row, wide: false, focusedMessageId: messageId)) {
      unawaited(remember(query: query));
      return;
    }
    if (row['channelType'] == 'thread') {
      final parentChannel = row['parentChannelId'];
      final parentMessage = row['parentMessageId'];
      if (parentChannel is! String || parentMessage is! String) return;
      unawaited(remember(channelId: parentChannel, query: query));
      final parent = [
        ...w.channels,
        ...w.dms,
      ].where((c) => c.id == parentChannel).firstOrNull;
      if (parent != null && w.channel?.id != parent.id) {
        await actions.openConversation(parent);
      }
      await actions.openThread(
        parentChannelId: parentChannel,
        parentMessageId: parentMessage,
        messageId: messageId,
        threadChannelId: channelId,
      );
      return;
    }
    unawaited(remember(channelId: channelId, query: query));
    await actions.openMessage(channelId, messageId);
  }

  void searchAll(String query) {
    close();
    unawaited(remember(query: query));
    actions.searchAll(query);
  }
}
