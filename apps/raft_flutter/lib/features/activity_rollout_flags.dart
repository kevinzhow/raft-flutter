import '../data/inbox_in_place_unread.dart'
    show
        inboxReadInplaceFlagKey,
        inboxRowPositionFlagKey,
        peopleActivityRowsFlagKey;
import '../data/task_waiting_on_you.dart' show taskWaitingFlagKey;
import '../data/workspace_controller.dart';
import 'server_rollout_flags.dart';

/// The Web flags that gate Activity (`serverFeatureFlags.ts`): the Activity
/// in-place persisted read, targeted row reconciliation, and row movement. They
/// default off until evaluated. A missing or
/// invalid evaluation keeps the last accepted value instead of turning it off.
///
/// Web 1.24 no longer reads the other two this class evaluated:
/// followed-thread unread on the parent channel (`thread_unread_badge_v0`,
/// ChannelRow.tsx:63, ThreadUnreadJumpPill.tsx:95) and the sidebar "Mark All as
/// Read" (`sidebar_mark_all_read_v0`, SidebarReadToggleMenuItem.tsx:23; the
/// server's channels.ts:5735 no longer refuses) are on for everyone.
///
/// One evaluation per server identity, remembered on the device so the first
/// frame of the next launch already has the final layout. A transient failure
/// keeps the accepted value; a 401/403 turns the flags off.
class ActivityRolloutFlags extends ServerRolloutFlags {
  ActivityRolloutFlags._(super.w) : super(rememberMissingAsFalse: true) {
    watchWorkspace();
  }

  static final _owners = Expando<ActivityRolloutFlags>();

  /// The flags of [w]'s presentation (created on first use).
  static ActivityRolloutFlags of(WorkspaceController w) =>
      _owners[w] ??= ActivityRolloutFlags._(w);

  /// The flags of [w] when a parent already asked for them; null before that.
  /// The Activity page and sidebar each establish the shared owner before
  /// painting their rows. Child controls can read it without starting work.
  static ActivityRolloutFlags? peek(WorkspaceController w) => _owners[w];

  static const inboxReadInplaceKey = inboxReadInplaceFlagKey;
  static const keys = [
    inboxReadInplaceKey,
    inboxRowPositionFlagKey,
    taskWaitingFlagKey,
    peopleActivityRowsFlagKey,
  ];

  @override
  void onAccepted(Map<String, bool> accepted, {required bool changed}) {
    if (changed && !w.services.isDisposed()) w.notifyListeners();
  }

  @override
  List<String> get rolloutKeys => keys;

  /// The retired `activity_conversation_list_v0`: Web always draws the list
  /// form with no pinned-first sections, so this is never on. Kept only for
  /// the dead pinned-first helpers of activity_list_row.dart, which the row
  /// package deletes.
  bool get activityConversationList => false;

  /// Web step 3a (#244): a persisted read of a listed row that already shows
  /// the read sends no Activity re-read. Server-scoped, default off.
  bool get inboxReadInplace => rolloutValue(inboxReadInplaceKey) ?? false;

  bool get peopleActivityRows =>
      rolloutValue(peopleActivityRowsFlagKey) ?? false;
}
