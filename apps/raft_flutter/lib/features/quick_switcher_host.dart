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
import '../platform/desktop_title_bar.dart' show DesktopTitleBarScope;
import 'artifacts/artifact_models.dart';
import 'artifacts/artifact_content_slot.dart' show artifactSlotQuery;
import 'list_detail_slot.dart' show showListDetail;
import 'private_route_guard.dart';
import 'quick_switcher.dart';
import 'quick_switcher_model.dart';
import 'rail_location_memory.dart';
import 'resource_search.dart';
import 'search_composer_handoff.dart';
import 'search_home.dart';
import 'search_sections.dart';
import 'task_content_slot.dart' show openTaskFromList;
import 'workspace_web_billing.dart';

/// Navigation the switcher asks of the workspace; each one mirrors what a
/// click on the same destination does elsewhere in the app.
class QuickSwitcherActions {
  const QuickSwitcherActions({
    required this.openConversation,
    required this.openDirectory,
    required this.openThread,
    required this.openMessage,
    required this.searchAll,
  });

  /// Sidebar-style entry into a known channel or DM.
  final Future<void> Function(RaftChannel channel) openConversation;

  /// Profile / computer detail (also the fallback when a DM cannot be made).
  final void Function(RaftRoute route, String id) openDirectory;
  final Future<void> Function({
    required String parentChannelId,
    required String parentMessageId,
    required String messageId,
    required String threadChannelId,
  })
  openThread;
  final Future<void> Function(String channelId, String? messageId) openMessage;

  /// The full Search page with the typed query; the host has saved the
  /// switcher's query and filters, which the page restores.
  final void Function(String query) searchAll;
}

/// How the switcher was opened (Source: `state.searchEntry`, the entry that
/// carried a `channelId`, and the plain Cmd/Ctrl+K navigation).
enum QuickSwitcherEntry {
  /// The rail's Search button: a fresh start; the saved query and filters
  /// are replaced by an empty state.
  rail,

  /// Cmd/Ctrl+K: restores the saved query and filters, query selected.
  shortcut,

  /// "Search this channel": that channel as the filter, results wait for a
  /// query.
  channel,
}

/// Owns everything the Cmd/Ctrl+K switcher needs between openings: the visit
/// history, the shared search memory, the memoized destination catalog and the
/// dialog route. Data comes from caches the workspace already holds, so the
/// switcher paints its results in the first frame and never waits for a
/// request. Recent visits are recorded as conversations open.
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

  /// Where each rail mode was last left (see [RailLocationMemory]); recorded
  /// with the visits, from the first frame.
  final railMemory = RailLocationMemory();
  final DateTime Function()? clock;
  final Rect? Function()? searchAnchor;

  /// The mounted header registers its search box here. Removing that header
  /// removes the context, so a later opening falls back to centered placement.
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

  /// Source useRecordRecentConversation: a conversation counts once it has
  /// resolved against the channel and DM lists, never a bogus id.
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

  // Identity of every input of the catalog; a notification that changed none
  // of them (a new message, an unread count) reuses the catalog and its
  // ranked results.
  QuickSwitcherCatalog? _catalog;
  Object? _channels, _dms, _agents, _members, _hidden;
  int _computerRevision = -1;
  bool _machines = false;
  String? _principal;
  List<Map<String, dynamic>> _computers = const [];

  QuickSwitcherData data({bool includeComputers = true}) {
    final directory = w.services.entityDirectory;
    final principal = w.client.user?.id;
    final machines = includeComputers && w.can('viewMachines');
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

  /// The saved state a new opening starts from.
  QuickSwitcherSeed seed(QuickSwitcherEntry entry, {String? channelId}) {
    final scope = memoryScope;
    switch (entry) {
      case QuickSwitcherEntry.rail:
        // Source: the empty /search URL replaces the saved state.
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

  /// Opens the switcher over the current page. A repeated open while it is
  /// already up leaves it open (the field keeps focus).
  void open(
    BuildContext context, {
    QuickSwitcherEntry entry = QuickSwitcherEntry.shortcut,
    String? channelId,
  }) {
    if (isOpen || w.server == null) return;
    final navigator = Navigator.of(context, rootNavigator: true);
    openedAuthority = directoryAuthority(w);
    final seeded = seed(entry, channelId: channelId);
    handoff.reset();
    // Conversations the server-level lists have not delivered yet start now;
    // settled kinds are reused as they are.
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
          // Web openAppHit from the overlay: the Search page, the hit open
          // beside its results at its address.
          onOpenArtifact: (card, query) {
            searchAll(query);
            showListDetail(w, artifactSlotQuery(ArtifactLinkTarget(card.id)));
          },
        ),
      ),
    );
    route = created;
    // A one-off lookup outside build, so no rebuild dependency.
    final holdWindow = context
        .getInheritedWidgetOfExactType<DesktopTitleBarScope>()
        ?.onHeaderTextEntry;
    holdWindow?.call(true);
    unawaited(
      navigator.push(created).whenComplete(() {
        // Every way out completes the push (pop, removeRoute, a pick).
        holdWindow?.call(false);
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

  /// The opened conversation's composer takes focus after the overlay.
  SearchComposerHandoff get handoff => SearchComposerHandoff.of(w);

  QuickSwitcherSnapshot? lastSearch;

  /// Source persistSearchState: the committed query and filters are the saved
  /// Search state, which the full page and the next Cmd/Ctrl+K restore.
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
    // The record is read before it is extended, so a first use never replaces
    // what the device already holds.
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

  /// Source rememberOpenedChannel: a channel by its id, a DM by its peer.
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
      // A channel core's search found that isn't loaded opens from its row.
      final channel =
          [
            ...w.channels,
            ...w.dms,
          ].where((c) => c.id == entity.id).firstOrNull ??
          (entity.status == null ? null : RaftChannel({...entity.row}));
      if (channel != null) {
        handoff.handOff(channel.id);
        await actions.openConversation(channel);
      }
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
      handoff.handOff(existing.id);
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
        handoff.handOff(result['id'] as String);
        await actions.openConversation(
          RaftChannel(Map<String, dynamic>.from(result)),
        );
        return;
      }
    } catch (_) {
      if (_disposed || authority != directoryAuthority(w)) return;
    }
    // Source falls back to the person's or agent's profile.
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
      // Web openResultInChat (nav.toThreadMessage): the thread opens in its
      // parent conversation, not over the one that was showing.
      final parent = [
        ...w.channels,
        ...w.dms,
      ].where((c) => c.id == parentChannel).firstOrNull;
      // The thread's own composer takes focus.
      handoff.handOff(channelId);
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
    handoff.handOff(channelId);
    await actions.openMessage(channelId, messageId);
  }

  void searchAll(String query) {
    close();
    unawaited(remember(query: query));
    actions.searchAll(query);
  }
}
