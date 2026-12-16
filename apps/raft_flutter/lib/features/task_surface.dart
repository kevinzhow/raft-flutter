import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_client/raft_client.dart';

import '../data/source_time_formatter.dart';
import 'artifacts/artifact_dialog_cover.dart';
import '../data/workspace_controller.dart';
import '../data/workspace_entity_directory.dart';
import 'chat_navigation.dart';
import 'chat_view.dart';
import 'mobile_route_gate.dart';
import 'panel_width_store.dart';
import 'profile_side_panel.dart';
import 'task_content_slot.dart' show TasksPageDetailFocus;
import 'task_conversation_facts.dart';
import 'task_conversation_surface.dart';
import 'task_surface_controller.dart';

/// App adapter: the shared task surface receives facts and callbacks, never
/// session or API ownership. The borrowed discussion has its own identity.
class SourceTaskSurface extends StatefulWidget {
  const SourceTaskSurface({
    super.key,
    required this.owner,
    required this.onClose,
    required this.onTask,
    required this.onViewBilling,
    this.onCleanupDelete,
    this.onBack,
    this.onViewInThread,
    this.legacyPresentation = RaftLegacyTaskPresentation.modal,
    this.page = false,
    this.compact = false,
    this.inPlace = false,
    this.tasksPage = false,
    this.presented = true,
  });
  final TaskSurfaceController owner;

  /// A phone page (leaving for the channel replaces the task's entry).
  final bool compact;
  final VoidCallback onClose;

  /// Opens another task from an in-body `#N` reference of the discussion (Web
  /// swaps the modal's task); null when the host has no task slot.
  final ChatTaskOpener? onTask;

  /// The discussion's plan banner "View billing" link; null hides it.
  final VoidCallback? onViewBilling;
  final VoidCallback? onCleanupDelete;
  final VoidCallback? onBack;

  /// "View in thread" of the task bar; null when the task has no thread.
  final VoidCallback? onViewInThread;
  final RaftLegacyTaskPresentation legacyPresentation;
  final bool page;

  /// Beside a list (Web TaskContentSlot): the dialog's frameless page.
  final bool inPlace, tasksPage;
  final bool presented;
  @override
  State<SourceTaskSurface> createState() => _SourceTaskSurfaceState();
}

class _SourceTaskSurfaceState extends State<SourceTaskSurface> {
  TaskSurfaceController get o => widget.owner;
  late final facts = TaskConversationFacts(o.parent)..addListener(_facts);
  void _facts() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    o.parent.foregroundChanges.addListener(presentationChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => presentationChanged());
  }

  @override
  void didUpdateWidget(SourceTaskSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    presentationChanged();
  }

  void presentationChanged() {
    if (!mounted || !o.current) return;
    final c = o.discussion;
    c?.setConversationPresentation(
      o.presentationOwner,
      main: false,
      thread: widget.presented,
    );
    c?.setForeground(o.parent.foreground && widget.presented);
  }

  @override
  void dispose() {
    facts.dispose();
    o.parent.foregroundChanges.removeListener(presentationChanged);
    // Route removal may complete the owner's Future before widget disposal.
    // The owner has already retired/disposed its borrowed controller then.
    if (o.current) {
      final c = o.discussion;
      c?.setForeground(false);
      c?.setConversationPresentation(
        o.presentationOwner,
        main: false,
        thread: false,
      );
    }
    super.dispose();
  }

  /// Web TaskProperties resolves creator/assignee display names from the
  /// channel members; the workspace directory carries the same names.
  String? displayName(String type, String id) {
    final directory = o.parent.services.entityDirectory;
    final row = type == 'agent'
        ? directory
              .rows(WorkspaceEntityKind.agents)
              .where((r) => r['id'] == id)
              .firstOrNull
        : directory.member(id);
    final name = row?['displayName'] ?? row?['name'];
    return name is String && name.isNotEmpty ? name : null;
  }

  Widget discussionWithProfile(
    WorkspaceController profiles,
    Widget conversation,
  ) => ListenableBuilder(
    listenable: profiles,
    child: conversation,
    builder: (context, child) {
      final profile = profiles.location.profile;
      return LayoutBuilder(
        builder: (context, constraints) {
          final docked = constraints.maxWidth >= 720;
          final cover = profile != null && !docked;
          final panelWidth = docked
              ? profilePanelWidth.value.clamp(
                  profilePanelWidth.min,
                  constraints.maxWidth - profilePanelWidth.min,
                )
              : 0.0;
          return Stack(
            children: [
              PositionedDirectional(
                start: 0,
                end: profile != null ? panelWidth : 0,
                top: 0,
                bottom: 0,
                child: Offstage(
                  offstage: cover,
                  child: ExcludeFocus(
                    excluding: cover,
                    child: TickerMode(enabled: !cover, child: child!),
                  ),
                ),
              ),
              if (profile != null)
                PositionedDirectional(
                  end: 0,
                  start: docked ? null : 0,
                  width: docked ? panelWidth : null,
                  top: 0,
                  bottom: 0,
                  child: PopScope(
                    canPop: false,
                    onPopInvokedWithResult: (didPop, _) {
                      if (!didPop) profiles.closeProfile();
                    },
                    child: RaftDismissScope(
                      onDismiss: profiles.closeProfile,
                      takeFocus: true,
                      child: RaftSidePanelFrame(
                        placement: docked
                            ? RaftSidePanelPlacement.docked
                            : RaftSidePanelPlacement.overlay,
                        child: ProfileSidePanel(
                          controller: o.parent,
                          profileHost: profiles,
                          profile: profile,
                          agentTab: profiles.location.agentTab,
                          onClose: profiles.closeProfile,
                          onBack: RaftAdaptiveWorkspace.compactOf(context)
                              ? profiles.closeProfile
                              : null,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      );
    },
  );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: o,
    builder: (context, _) {
      if (o.deleted ||
          o.parentReady &&
              o.hydrated &&
              o.error is RaftApiException &&
              (o.error as RaftApiException).status == 404) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && o.current) widget.onClose();
        });
      }
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => presentationChanged(),
      );
      final user = o.parent.client.user;
      final formatter = SourceTimeFormatter(
        locale: Localizations.localeOf(context).toLanguageTag(),
        preferredTimezone:
            user?.string('preferredTimezone') ?? user?.string('timezone'),
        preferredTimeFormat: sourceTimeFormatPreference(
          user?.string('preferredTimeFormat') ?? user?.string('timeFormat'),
        ),
        systemTimeFormat: MediaQuery.alwaysUse24HourFormatOf(context)
            ? SourceTimeFormat.twentyFourHour
            : null,
      );
      final discussion = o.discussion;
      final covered = MobileRouteGate.coveredReader(context);
      final navigation = discussion == null
          ? null
          : ChatNavigation(
              workspace: o.parent,
              profiles: widget.inPlace ? o.parent : discussion,
              current: () =>
                  mounted &&
                  o.current &&
                  identical(discussion, o.discussion) &&
                  !covered(),
              onConversationOpened: widget.onClose,
              taskReplyWritable: () => o.discussionIsConversation && o.writable,
            );
      final v2 = o.conversation && o.hydrated
          ? taskConversation(
              context,
              o,
              facts,
              formatter,
              compact: widget.compact || widget.page,
              tasksPage: widget.tasksPage,
              onLeave: widget.onClose,
              navigation: navigation,
            )
          : null;
      void close() {
        if (!widget.inPlace && discussion?.location.profile != null) {
          discussion!.closeProfile();
        } else {
          widget.onClose();
        }
      }

      Widget timeline({Widget? header}) => ChatNavigationScope(
        navigation: navigation!,
        child: RaftChatView(
          controller: discussion!,
          thread: true,
          hideThreadParent: header != null,
          threadParentSlot: v2 == null || header == null
              ? header
              : taskDiscussionSubject(
                  context,
                  o.task,
                  header,
                  access: o.discussionAccess,
                ),
          onTask: widget.onTask,
          onViewBilling: widget.onViewBilling,
        ),
      );

      return RaftTaskSurface(
        conversation: v2,
        page: widget.page,
        inPlace: widget.inPlace,
        tasksPage: widget.tasksPage && v2 != null,
        focusMode: TasksPageDetailFocus.maybeOf(context),
        task: o.task,
        history: o.history,
        assignees: o.assignees,
        legacy: o.legacy,
        legacyPresentation: widget.legacyPresentation,
        displayNameFor: displayName,
        loading: o.loading,
        historyLoading: o.historyLoading,
        busy: o.busy,
        canStatus: o.canStatus,
        canAssign: o.canAssign,
        canCleanupDelete: o.canCleanupDelete,
        statusOptions: o.statusOptions,
        error: o.error,
        historyError: o.historyError,
        onClose: close,
        panelBuilder: discussion == null || widget.inPlace
            ? null
            : (conversation) => ArtifactDialogCover(
                child: discussionWithProfile(discussion, conversation),
              ),
        onBack: widget.onBack,
        onViewInThread: widget.onViewInThread,
        onRetry: o.parentReady ? o.refresh : o.start,
        onLoadAssignees: o.loadAssignees,
        onUpdate: o.update,
        onUpdateWithReason: (field, value, reason) =>
            updateWithReason(o, field, value, reason),
        viewerId: o.parent.client.user?.id,
        onCleanupDelete: widget.onCleanupDelete,
        formatTime: (value) => value == null
            ? raftText(context, 'Unknown')
            : formatter.shortDateTime(value),
        unresolvedBody: o.parentReady && o.hydrated || o.legacy
            ? null
            : o.discussion == null
            ? RaftThreadResolutionBody(
                loadingLabel: raftText(context, 'Loading thread…'),
                errorTitle: o.parentError == null && o.error == null
                    ? null
                    : raftText(context, "Couldn't load this thread"),
                errorBody: raftText(
                  context,
                  "The thread couldn't be opened. If this channel recently became public, try again.",
                ),
                retryLabel: raftText(context, 'Retry'),
                onRetry: o.parentRemoved ? null : o.start,
              )
            : timeline(),
        discussionBuilder: discussion == null
            ? null
            : (head) => timeline(header: head),
      );
    },
  );
}
