import '../data/feature_flag_client_facts.dart';
import '../data/workspace_controller.dart';
import 'server_rollout_flags.dart';

/// The failed-turn notice's two server flags for one workspace (Web reads
/// both with `useServerFeatureFlag`): `failed_turn_notice` shows the line at
/// all (off: no reads, no listening), `quota_reset_auto_resume_v0` keeps a
/// quota notice the server will resume past its reset.
class FailedTurnFlags extends ServerRolloutFlags {
  FailedTurnFlags._(super.w) : super(includeRoleInAuthority: false) {
    watchWorkspace();
  }

  static final _owners = Expando<FailedTurnFlags>();

  /// The flags of [w] (created, and evaluated, on first use).
  static FailedTurnFlags of(WorkspaceController w) =>
      _owners[w] ??= FailedTurnFlags._(w);

  @override
  List<String> get rolloutKeys => const [
    RaftFeatureFlags.failedTurnNotice,
    RaftFeatureFlags.quotaResetAutoResume,
  ];

  bool get enabled => rolloutValue(RaftFeatureFlags.failedTurnNotice) ?? false;

  bool get autoResume =>
      rolloutValue(RaftFeatureFlags.quotaResetAutoResume) ?? false;
}
