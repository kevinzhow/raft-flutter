import 'package:flutter/foundation.dart';

import '../data/feature_flag_client_facts.dart';
import '../data/workspace_controller.dart';
import 'message_task_actions.dart' show TaskV2ConversationsFlag;
import 'server_rollout_flags.dart';

/// The two server flags that decide the side area (Web `serverRaftFeatureFlags.ts`):
/// `task_v2_conversations_v0` (Tasks and Files open as cards beside the chat)
/// and `web_preview_v0` (a web page opens in the side area). Both default off
/// until evaluated. A missing or invalid answer keeps the last accepted value
/// instead of turning it off; only a 401/403 does.
///
/// One request per server identity for both keys, remembered on the device so
/// the next launch already has its final layout on the first frame; re-evaluated
/// on `server:updated` / `connected` like [ActivityRolloutFlags].
///
/// Web reads one flag store. `message_task_actions.dart` already evaluates
/// `task_v2_conversations_v0` on demand ([TaskV2ConversationsFlag]); that owner
/// is kept in step instead of asking twice: a true answer here is handed to it
/// (its menus then send no request of their own), and its own true (the server
/// answered `task_v2_use_create`, which is fresher than any evaluation) turns
/// [taskV2] on here.
class ChannelSideFlags extends ServerRolloutFlags {
  ChannelSideFlags._(super.w) : _menus = TaskV2ConversationsFlag.of(w) {
    _menus.addListener(_menusChanged);
    watchWorkspace();
  }

  static final _owners = Expando<ChannelSideFlags>();

  /// The flags of [w]'s presentation (created on first use).
  static ChannelSideFlags of(WorkspaceController w) =>
      _owners[w] ??= ChannelSideFlags._(w);

  static ChannelSideFlags? existingOf(WorkspaceController w) => _owners[w];

  static const taskV2Key = RaftFeatureFlags.taskV2Conversations;
  static const webPreviewKey = RaftFeatureFlags.webPreview;
  static const desktopBrowserKey = RaftFeatureFlags.desktopWebPreviewView;
  static const keys = [taskV2Key, webPreviewKey];

  @override
  List<String> get rolloutKeys =>
      !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.macOS ||
              defaultTargetPlatform == TargetPlatform.windows ||
              defaultTargetPlatform == TargetPlatform.linux)
      ? const [...keys, desktopBrowserKey]
      : keys;

  final TaskV2ConversationsFlag _menus;

  /// Task v2: the channel's Tasks and Files open as cards beside the chat
  /// (and no Chat/Tasks/Files tab row). Off until evaluated.
  bool get taskV2 => rolloutValue(taskV2Key) ?? _menus.enabled;

  /// A web page may open in the side area. Off until evaluated.
  bool get webPreview => rolloutValue(webPreviewKey) ?? false;
  bool get desktopBrowser => rolloutValue(desktopBrowserKey) ?? false;

  @override
  void onAccepted(Map<String, bool> accepted, {required bool changed}) {
    if (accepted[taskV2Key] == true) _menus.markEnabled();
  }

  /// The menus' owner heard `task_v2_use_create`: the flag is on, whatever an
  /// older evaluation said.
  void _menusChanged() {
    if (isRetired || !_menus.enabled || rolloutValue(taskV2Key) == true) return;
    replaceRolloutValue(taskV2Key, true);
  }

  @override
  void onRetired() => _menus.removeListener(_menusChanged);
}
