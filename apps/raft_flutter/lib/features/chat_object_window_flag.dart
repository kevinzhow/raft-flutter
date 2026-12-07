import 'package:flutter/foundation.dart';

import '../data/feature_flag_client_facts.dart';
import '../data/workspace_controller.dart';
import '../platform/desktop_object_windows.dart';
import '../platform/desktop_windows.dart';
import 'server_rollout_flags.dart';

/// `chat_object_window_v0` (Web chatObjectWindowFlag.ts): off while it loads
/// or can't be read.
class ChatObjectWindowFlag extends ServerRolloutFlags {
  ChatObjectWindowFlag._(super.w) : super(includeRoleInAuthority: false) {
    watchWorkspace();
  }

  static final _owners = Expando<ChatObjectWindowFlag>();

  static ChatObjectWindowFlag of(WorkspaceController w) =>
      _owners[w] ??= ChatObjectWindowFlag._(w);

  static const key = RaftFeatureFlags.chatObjectWindow;

  @override
  List<String> get rolloutKeys => const [key];

  bool get enabled => rolloutValue(key) ?? false;

  @visibleForTesting
  void debugSetEnabled(bool enabled) => replaceRolloutValue(key, enabled);
}

/// Web canUseChatObjectWindow: this engine opens object windows (the
/// primary desktop window) and [w]'s server has them on. The flag is only
/// evaluated where object windows exist.
bool chatObjectWindowsAvailable(
  DesktopWindows? windows,
  WorkspaceController w,
) => windows is DesktopObjectWindowHost && ChatObjectWindowFlag.of(w).enabled;
