// A Guest's shell (Web v1.45, #triage:#551): bound to one channel, a Guest
// has no navigation sidebar, and on a phone that channel is its Home tab's
// top-level page (Web guestShell.ts, shellRouteLayout.ts isGuestHomePath,
// MainLayout DefaultRoute).
import 'package:flutter/widgets.dart';

import '../data/raft_location.dart';
import '../data/raft_navigation_history.dart';
import '../data/workspace_controller.dart';
import 'workspace_history_controls.dart' show restoreAcceptedConversation;

/// The viewer is a Guest of the current server (Web `useIsGuest`).
bool isGuest(WorkspaceController w) => w.server?.string('role') == 'guest';

/// A Guest's Home on a phone: the channel its server's root opens (Web
/// DefaultRoute `rootLandingChannelId`: the first one not archived). Null for
/// a member, and until the Guest's channel has loaded.
RaftLocation? guestPhoneHome(WorkspaceController w) {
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

/// Opens a Guest's Home ([WorkspaceNavigation.guestHome]) in place of the
/// server's root; false when there is none.
bool openGuestHome(
  WorkspaceController w, {
  RaftNavigationKind kind = RaftNavigationKind.push,
}) {
  final home = w.navigation.guestHome;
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
