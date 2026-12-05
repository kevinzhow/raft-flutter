import 'package:flutter/foundation.dart';

import '../data/feature_flag_client_facts.dart';
import '../data/workspace_controller.dart';
import 'server_rollout_flags.dart';

/// The server flag that decides the side area (Web `serverRaftFeatureFlags.ts`):
/// `web_preview_v0` (a web page opens in the side area). Off until evaluated.
/// A missing or invalid answer keeps the last accepted value instead of turning
/// it off; only a 401/403 does.
///
/// One request per server identity, remembered on the device so the next launch
/// already has its final layout on the first frame; re-evaluated on
/// `server:updated` / `connected` like [ActivityRolloutFlags].
class ChannelSideFlags extends ServerRolloutFlags {
  ChannelSideFlags._(super.w) {
    watchWorkspace();
  }

  static final _owners = Expando<ChannelSideFlags>();

  /// The flags of [w]'s presentation (created on first use).
  static ChannelSideFlags of(WorkspaceController w) =>
      _owners[w] ??= ChannelSideFlags._(w);

  static ChannelSideFlags? existingOf(WorkspaceController w) => _owners[w];

  static const webPreviewKey = RaftFeatureFlags.webPreview;
  static const desktopBrowserKey = RaftFeatureFlags.desktopWebPreviewView;
  static const keys = [webPreviewKey];

  @override
  List<String> get rolloutKeys =>
      !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.macOS ||
              defaultTargetPlatform == TargetPlatform.windows ||
              defaultTargetPlatform == TargetPlatform.linux)
      ? const [...keys, desktopBrowserKey]
      : keys;

  /// A web page may open in the side area. Off until evaluated.
  bool get webPreview => rolloutValue(webPreviewKey) ?? false;
  bool get desktopBrowser => rolloutValue(desktopBrowserKey) ?? false;
}
