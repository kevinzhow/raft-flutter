// The root inputs of `workspaceChanged()` lifted out of app_root.dart (a
// size-capped hotspot): a tuple that changes whenever the root must rebuild —
// the account, the server shown, the server selector, the server's theme look
// and the directory.
import 'package:raft_client/raft_client.dart';

import '../data/server_theme_look.dart';
import '../data/workspace_controller.dart';
import 'account_onboarding.dart';

Object? workspaceRootInputsFor({
  required WorkspaceController w,
  required RaftClient? client,
  required bool showServerSelector,
  required Uri? serverSwitchLocation,
  required bool directoryLoading,
}) => (
  identityHashCode(w),
  client?.generation,
  client?.user?.id,
  accountNeedsOnboarding(client?.user),
  showServerSelector,
  serverSwitchLocation,
  w.server?.id,
  // The server's theme look (Web appearance:updated / server switch): a
  // change repaints the app with the theme's pack.
  serverThemeLook(w.server),
  directoryLoading,
  showServerSelector ? (identityHashCode(w.servers), w.servers.length) : null,
);
