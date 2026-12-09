// A Guest's shell (Web v1.45, #triage:#551): bound to one channel, a Guest
// has no navigation sidebar, and on a phone that channel is its Home tab's
// top-level page (Web guestShell.ts, shellRouteLayout.ts isGuestHomePath,
// MainLayout DefaultRoute).
import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/raft_location.dart';
import '../data/raft_navigation_history.dart';
import '../data/workspace_controller.dart';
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
/// [home]) in place of the server's root; false when there is none.
bool openGuestHome(
  WorkspaceController w, {
  RaftNavigationKind kind = RaftNavigationKind.push,
  RaftLocation? home,
}) {
  home ??= w.navigation.guestHome;
  if (home == null || home.serverSlug != w.location.serverSlug) return false;
  w.navigation.navigate(home, kind: kind);
  // The server's root only held the channel for its draft: open it.
  restoreAcceptedConversation(w, home, routeChanged: true);
  // perf-allow: the location is the workspace's own state; the Home tab's page changes with it
  w.notifyListeners();
  return true;
}

/// A Guest's phone on its server's root (a cold start, a server switch, Back
/// to it) goes into its channel, replacing the root (Web DefaultRoute). A
/// thread or profile open over the root keeps it until it is closed.
void redirectGuestRoot(State host, WorkspaceController w) {
  bool onRoot() =>
      w.navigation.guestHome != null &&
      w.location.route == RaftRoute.home &&
      !w.location.hasOverlay;
  if (!onRoot()) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (host.mounted && onRoot()) {
      openGuestHome(w, kind: RaftNavigationKind.replace);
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
          ChannelArtifactPlace.of(w).forConversation(home.entityId) != null);
}

class _GuestHomeCoverChanges extends ChangeNotifier {
  _GuestHomeCoverChanges._(this._w)
    : _side = ChannelSideStore.of(_w),
      _artifacts = ChannelArtifactPlace.of(_w) {
    _side.addListener(_changed);
    _artifacts.addListener(_changed);
    _w.services.disposeWithSession(dispose);
  }

  static final _owners = Expando<_GuestHomeCoverChanges>();

  static Listenable of(WorkspaceController w) =>
      _owners[w] ??= _GuestHomeCoverChanges._(w);

  final WorkspaceController _w;
  final ChannelSideStore _side;
  final ChannelArtifactPlace _artifacts;

  void _changed() {
    if (_w.navigation.guestHome != null) notifyListeners();
  }

  @override
  void dispose() {
    _side.removeListener(_changed);
    _artifacts.removeListener(_changed);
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
    if (guestHomeOf(w) != null || !w.channelListsLoaded) {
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
