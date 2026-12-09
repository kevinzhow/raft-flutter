// A Guest's shell (Web v1.45, #triage:#551): bound to one channel, a Guest
// has no navigation sidebar, and on a phone that channel is its Home tab's
// top-level page (Web guestShell.ts, shellRouteLayout.ts isGuestHomePath,
// MainLayout DefaultRoute).
import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/channel_access_loss.dart';
import '../data/raft_location.dart';
import '../data/raft_navigation_history.dart';
import '../data/workspace_controller.dart';
import 'agent_context_view_store.dart';
import 'agent_lounge.dart' show isLoungeChannel;
import 'channel_artifact_place.dart';
import 'channel_side_cards.dart';
import 'channel_side_store.dart';
import 'workspace_history_controls.dart' show restoreAcceptedConversation;

/// The viewer is a Guest of the current server (Web `useIsGuest`).
bool isGuest(WorkspaceController w) => w.server?.string('role') == 'guest';

/// A channel kind a Guest can never read, post in, or react in on the server
/// (shared `canGuestReadChannel`: no DM, no Agent Lounge, no deleted channel).
bool guestDisallowedChannel(RaftChannel? channel) =>
    channel != null &&
    (channel.type == 'dm' ||
        isLoungeChannel(channel) ||
        channel.json['deletedAt'] != null);

/// A Guest's Home: the channel its server's root opens on any width (Web
/// DefaultRoute `rootLandingChannelId`: the first one not archived). Null for
/// a member, and until the Guest's channel has loaded.
RaftLocation? guestHomeOf(WorkspaceController w) {
  if (!isGuest(w)) return null;
  final channel = w.channels.where((c) => !c.archived).firstOrNull;
  return channel == null
      ? null
      : RaftLocation.at(
          serverSlug: w.location.serverSlug,
          route: RaftRoute.channel,
          entityId: channel.id,
        );
}

/// Opens a Guest's Home ([WorkspaceNavigation.guestHome] on a phone, or
/// [home]) in place of the server's root; with [fallbackToRoot] and no home,
/// lands on the server's root so [GuestRoot] shows [GuestNoChannel]. False
/// when nothing changed.
bool openGuestHome(
  WorkspaceController w, {
  RaftNavigationKind kind = RaftNavigationKind.push,
  RaftLocation? home,
  bool fallbackToRoot = false,
}) {
  home ??= w.navigation.guestHome;
  final target =
      home ??
      (fallbackToRoot
          ? RaftLocation.at(
              serverSlug: w.location.serverSlug,
              route: RaftRoute.home,
            )
          : null);
  if (target == null ||
      target.serverSlug != w.location.serverSlug ||
      w.navigation.redirects(target)) {
    return false;
  }
  if (target.route == RaftRoute.home) w.channel = null;
  w.navigation.navigate(target, kind: kind);
  if (target.route != RaftRoute.home) {
    // The server's root only held the channel for its draft: open it.
    restoreAcceptedConversation(w, target, routeChanged: true);
  }
  // perf-allow: the location is the workspace's own state; the Home tab's page changes with it
  w.notifyListeners();
  return true;
}

/// Whether [location] points at a conversation (channel, DM, channel-scoped
/// search, or Search/Activity conversation content slot) that a Guest cannot
/// read once its channel lists have loaded (Web guestShell.ts
/// `useGuestUnreadableRedirect`, NoConversation.tsx, MainLayout.tsx:899-901).
/// A channel the Guest was removed from while open (`isLost`) stays on its
/// lost page.
bool guestUnreadableLocation(WorkspaceController w, RaftLocation location) {
  if (!isGuest(w) || !w.channelListsLoaded) return false;
  final owner = w.presentationSource ?? w;
  final failure = owner.navigation.messageLinkFailure;
  if (failure != null &&
      failure.authority == owner.navigationAuthority &&
      failure.revision == owner.navigationRevision) {
    return false;
  }
  bool unreadable(String? id) =>
      id != null &&
      id.isNotEmpty &&
      !ChannelAccessLoss.of(w.client).isLost(id) &&
      !w.channels.any((c) => c.id == id) &&
      !w.dms.any((c) => c.id == id);
  final content = location.content;
  final slotId =
      content != null &&
          (content.kind == RaftContentKind.channel ||
              content.kind == RaftContentKind.dm)
      ? content.id
      : null;
  return switch (location.route) {
    RaftRoute.channel || RaftRoute.dm => unreadable(location.entityId),
    RaftRoute.search =>
      unreadable(location.query('channelId')) || unreadable(slotId),
    RaftRoute.activity => unreadable(slotId),
    _ => false,
  };
}

/// Whether the main area shows [GuestRoot] (server root with no channel, or a
/// pending redirect from an unreadable conversation or search).
bool guestShowsRoot(WorkspaceController w, String route, bool wide) =>
    (route == 'home' && isGuest(w) && (!wide || guestHomeOf(w) == null)) ||
    guestUnreadableLocation(w, w.location);

/// What `_MobileNavigationSelection` watches for a Guest's redirects.
Object guestNavigationKey(WorkspaceController w) =>
    (guestHomeOf(w)?.uri, guestUnreadableLocation(w, w.location));

/// Replaces a Guest's server root (on a phone) or an unreadable conversation
/// or channel-scoped search (at any width) with its bound channel, or the
/// server's root when it has none (Web DefaultRoute, NoConversation,
/// `useGuestUnreadableRedirect`).
void redirectGuestLocation(
  State host,
  WorkspaceController w, {
  VoidCallback? onRedirect,
}) {
  bool onRoot() =>
      w.navigation.guestHome != null &&
      w.location.route == RaftRoute.home &&
      !w.location.hasOverlay;
  final root = onRoot();
  final unreadable = !root && guestUnreadableLocation(w, w.location);
  if (!root && !unreadable) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!host.mounted) return;
    if (onRoot()) {
      openGuestHome(w, kind: RaftNavigationKind.replace);
    } else if (guestUnreadableLocation(w, w.location) &&
        openGuestHome(
          w,
          kind: RaftNavigationKind.replace,
          home: guestHomeOf(w),
          fallbackToRoot: true,
        )) {
      onRedirect?.call();
    }
  });
}

/// Something laid over a Guest's Home on a phone with its own Back: the Tasks
/// or Files card (or an old `?chatTab=` link) or an Artifact opened in that
/// channel (Web guestShell.ts useGuestHome `overlayOpen`). Pushed like a page,
/// it covers the tab bar until Back closes it.
bool guestHomeCovered(WorkspaceController w) {
  final home = w.navigation.guestHome;
  return home != null &&
      w.location.route == RaftRoute.channel &&
      w.location.entityId == home.entityId &&
      (ChannelSideCards.open(w).isNotEmpty ||
          ChannelArtifactPlace.of(w).forConversation(home.entityId) != null ||
          AgentContextViewStore.of(w).open != null);
}

class _GuestHomeCoverChanges extends ChangeNotifier {
  _GuestHomeCoverChanges._(this._w)
    : _side = ChannelSideStore.of(_w),
      _artifacts = ChannelArtifactPlace.of(_w),
      _contextView = AgentContextViewStore.of(_w) {
    _side.addListener(_changed);
    _artifacts.addListener(_changed);
    _contextView.addListener(_changed);
    _w.services.disposeWithSession(dispose);
  }

  static final _owners = Expando<_GuestHomeCoverChanges>();

  static Listenable of(WorkspaceController w) =>
      _owners[w] ??= _GuestHomeCoverChanges._(w);

  final WorkspaceController _w;
  final ChannelSideStore _side;
  final ChannelArtifactPlace _artifacts;
  final AgentContextViewStore _contextView;

  void _changed() {
    if (_w.navigation.guestHome != null) notifyListeners();
  }

  @override
  void dispose() {
    _side.removeListener(_changed);
    _artifacts.removeListener(_changed);
    _contextView.removeListener(_changed);
    super.dispose();
  }
}

/// Notifies when a phone Guest's covering layer (Tasks/Files card or Artifact)
/// changes; emits nothing on desktop or for members (`guestHome == null`).
Listenable guestHomeCoverChanges(WorkspaceController w) =>
    _GuestHomeCoverChanges.of(w);

/// A Guest's server root (Web MainLayout DefaultRoute): never the channel
/// list. Blank while it goes on into its channel or before its channel lists
/// have loaded; with no channel it can read, says so with the way to
/// Settings (NoConversation.tsx GuestNoChannel, Raft DS EmptyState).
class GuestRoot extends StatelessWidget {
  const GuestRoot({super.key, required this.w, required this.onOpenSettings});

  final WorkspaceController w;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    if (guestHomeOf(w) != null ||
        !w.channelListsLoaded ||
        guestUnreadableLocation(w, w.location)) {
      return const SizedBox.expand(key: Key('guest-root-pending'));
    }
    return Center(
      key: const Key('guest-no-channel'),
      child: SingleChildScrollView(
        child: RaftEmptyState(
          glyph: RaftGlyph.message,
          titleHeading: true,
          title: raftFormat(
            context,
            "You don't have access to any channel in {server}",
            {'server': w.server?.string('name') ?? ''},
          ),
          action: RaftButton(
            key: const Key('guest-no-channel-settings'),
            label: raftText(context, 'Open Settings'),
            uiVariant: RaftButtonVariant.primary,
            uiSize: RaftButtonSize.md,
            onPressed: onOpenSettings,
          ),
        ),
      ),
    );
  }
}
