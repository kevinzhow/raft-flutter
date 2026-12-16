import 'package:flutter/foundation.dart';

import '../data/feature_flag_client_facts.dart';
import '../data/workspace_controller.dart';
import '../features/server_rollout_flags.dart';
import '../features/attachment_preview_gate.dart';
import '../features/attachment_preview_dialog.dart' show attachmentPreviewKind;
import 'object_modules.dart';
import 'open_object.dart';
import 'workspace_panes.dart';

export 'open_object.dart';
export 'workspace_panes.dart' show ObjectRef;

/// Temporary developer gate until the shell can render the recorded tabs.
/// Production builds cannot consume an open without presenting its content.
const _developerTabs =
    kDebugMode &&
    bool.fromEnvironment('RAFT_WORKSPACE_TABS', defaultValue: false);

class WorkspaceObjectRouting extends ServerRolloutFlags {
  WorkspaceObjectRouting._(super.w) {
    watchWorkspace();
  }
  static final _owners = Expando<WorkspaceObjectRouting>();
  static WorkspaceObjectRouting of(WorkspaceController w) =>
      _owners[w] ??= WorkspaceObjectRouting._(w);
  @override
  List<String> get rolloutKeys => const [RaftFeatureFlags.workspaceTabs];
  @override
  bool get canEvaluateRollouts => _developerTabs;

  OpenObjectRouter? _router;
  String? _authority;

  /// Re-evaluate authority synchronously before every open. Old anchors are
  /// never reused on server/account switch, even before a flag request ends.
  OpenObjectRouter get router {
    final authority =
        '${w.client.origin}\n${w.client.user?.id}\n${w.server?.id}';
    if (_authority != authority) {
      _authority = authority;
      _router = OpenObjectRouter(WorkspacePanes(workspaceObjectModules()));
    }
    _router!.setAuthority(authority);
    _router!.fileCanTab = (ref, asTab) {
      if (knownAttachmentPreviewGate(w) != true) return false;
      final file = ref.fields['file'];
      if (file is! Map<String, dynamic>) return false;
      final kind = attachmentPreviewKind(file);
      final html =
          '${file['mimeType']}'.split(';').first.trim().toLowerCase() ==
          'text/html';
      return html || kind == 'pdf' || (asTab && kind != null);
    };
    return _router!
      ..anchor = workspaceAnchorOf(w.location.uri.path)
      ..enabled =
          _developerTabs &&
          (rolloutValue(RaftFeatureFlags.workspaceTabs) ?? false)
      ..registered = _developerTabs;
  }

  /// Same fallback contract as Web openObjectInShell: the call site's legacy
  /// body runs unchanged if the mounted router declines the open.
  static bool open(WorkspaceController w, ObjectRef ref, OpenOptions options) =>
      _developerTabs && of(w).router.openInShell(ref, options);
}
