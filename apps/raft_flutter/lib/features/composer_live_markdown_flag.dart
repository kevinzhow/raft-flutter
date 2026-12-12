import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart'
    show raftCanReadAdmittedConversation;

import '../data/feature_flag_client_facts.dart';
import '../data/workspace_controller.dart';
import 'server_rollout_flags.dart';

/// The scoped Web v1.45 rollout for the expanded Markdown editor.
class ComposerLiveMarkdownFlag extends ServerRolloutFlags
    implements ValueListenable<bool> {
  ComposerLiveMarkdownFlag._(super.w) : super(rememberOnDevice: false) {
    watchWorkspace();
  }

  static final _workspaces = Expando<ComposerLiveMarkdownFlag>();
  static ComposerLiveMarkdownFlag of(WorkspaceController workspace) =>
      _workspaces[workspace] ??= ComposerLiveMarkdownFlag._(workspace);

  static const _key = RaftFeatureFlags.composerLiveMarkdown;

  @override
  List<String> get rolloutKeys => const [_key];

  @override
  bool get canEvaluateRollouts =>
      !w.client.restoredOffline &&
      raftCanReadAdmittedConversation(w.server?.string('role'));

  @override
  bool get value => rolloutValue(_key) == true;
}
