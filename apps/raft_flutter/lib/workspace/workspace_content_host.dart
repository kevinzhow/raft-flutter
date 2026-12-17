import 'dart:async';

import 'package:flutter/widgets.dart';

import '../data/source_task_bucket.dart';
import '../data/workspace_controller.dart';
import '../features/artifacts/artifact_models.dart';
import '../features/artifacts/artifact_session.dart';
import '../features/artifacts/artifact_viewer_page.dart';
import '../features/chat_view.dart';
import '../features/task_content_slot.dart';
import '../features/task_surface.dart';
import '../features/task_surface_controller.dart';
import '../features/workspace_channel_access.dart';
import 'workspace_panes.dart';
import 'workspace_object_routing.dart';
import 'workspace_auxiliary_host.dart';

/// Real object bodies for the shell. The shell owns visibility and mounting;
/// each mounted host owns its task or thread presentation until tab removal.
class WorkspaceContentHost extends StatefulWidget {
  const WorkspaceContentHost({
    super.key,
    required this.workspace,
    required this.state,
    required this.onClose,
    this.router,
  });
  final WorkspaceController workspace;
  final WorkspaceTabState state;
  final VoidCallback onClose;
  final OpenObjectRouter? router;
  @override
  State<WorkspaceContentHost> createState() => _WorkspaceContentHostState();
}

class _WorkspaceContentHostState extends State<WorkspaceContentHost> {
  TaskSurfaceController? task;
  WorkspaceController? thread;
  int? consumed, threadFocusSeq;
  final presentation = Object();
  ObjectRef get ref => widget.state.tab.ref;
  String? field(String key) => ref.fields[key] as String?;

  @override
  void initState() {
    super.initState();
    widget.workspace.foregroundChanges.addListener(updatePresentation);
    consume();
    updatePresentation();
  }

  void updatePresentation() {
    thread?.setConversationPresentation(
      presentation,
      main: false,
      thread: widget.state.visible,
    );
    thread?.setForeground(widget.workspace.foreground && widget.state.visible);
  }

  @override
  void didUpdateWidget(WorkspaceContentHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.workspace != widget.workspace) {
      oldWidget.workspace.foregroundChanges.removeListener(updatePresentation);
      widget.workspace.foregroundChanges.addListener(updatePresentation);
    }
    consume();
    updatePresentation();
  }

  void consume() {
    final seq = widget.state.tab.openSeq;
    final focus = field('focusedMessageId');
    if (consumed == seq &&
        !(ref.kind == 'thread' &&
            widget.state.visible &&
            focus != null &&
            threadFocusSeq != seq)) {
      return;
    }
    consumed = seq;
    final w = widget.workspace;
    if (ref.kind == 'task') {
      task ??= TaskSurfaceController(
        parent: w,
        row: {'channelId': field('channelId')},
        taskKeyed: true,
        hydrateParent: true,
        valid: () => mounted,
        resolveTask: (parent) async {
          final response = await readSourceTaskBucket(
            w,
            field('channelId')!,
            parentMetadata: parent,
          );
          return (response['tasks'] as List)
              .whereType<Map>()
              .where((row) => row['id'] == field('taskId'))
              .map((row) => Map<String, dynamic>.from(row))
              .firstOrNull;
        },
      )..start();
    } else if (ref.kind == 'thread') {
      if (thread != null && (focus == null || !widget.state.visible)) return;
      if (widget.state.visible) threadFocusSeq = seq;
      thread ??=
          WorkspaceController(
              w.client,
              ownsClient: false,
              entityDirectory: w.services.entityDirectory,
              followedThreads: w.services.followedThreads,
              composer: w.composer,
              cache: w.deviceStore.cache,
            )
            ..server = w.server
            ..servers = [...w.servers]
            ..channels = [...w.channels]
            ..dms = [...w.dms]
            ..channel = [
              ...w.channels,
              ...w.dms,
            ].where((c) => c.id == field('channelId')).firstOrNull;
      thread!.messageDomain.ledger.switchServer(w.server!.id);
      thread!.setConversationPresentation(
        presentation,
        main: false,
        thread: widget.state.visible,
      );
      thread!.setForeground(w.foreground && widget.state.visible);
      unawaited(
        thread!.openThreadIdentity(
          parentChannelId: field('channelId')!,
          parentMessageId: field('messageId') ?? field('parentMessageId')!,
          initialThreadChannelId:
              field('threadChannelId') ?? thread!.threadChannelId,
          focusedMessageId: widget.state.visible ? focus : null,
          navigate: false,
        ),
      );
    }
  }

  @override
  void dispose() {
    widget.workspace.foregroundChanges.removeListener(updatePresentation);
    thread?.releaseConversationPresentation(presentation);
    task?.dispose();
    thread?.dispose();
    super.dispose();
  }

  /// A task card in a tab's conversation opens the task as another tab, as
  /// Web's openObject does from a shell pane.
  void openTask(Map<String, dynamic> row, Future<void> Function() refresh) =>
      routeTaskOpen(widget.workspace, row, source: OpenSource.conversation);

  /// As the workspace view's own billing entries: the section switch checks
  /// [WorkspaceController.canVisitSection] and notifies the view.
  void viewBilling() => widget.workspace.setSection('billing');

  @override
  Widget build(BuildContext context) {
    if (task != null) {
      return SourceTaskSurface(
        owner: task!,
        onClose: widget.onClose,
        onTask: openTask,
        onViewBilling: viewBilling,
        page: true,
        inPlace: true,
        presented: widget.state.visible,
      );
    }
    if (thread != null) {
      return ListenableBuilder(
        listenable: thread!,
        builder: (context, _) {
          final access = WorkspaceChannelAccess.forChannel(
            thread!,
            field('channelId'),
          );
          if (access != null) {
            return WorkspaceChannelAccessPage(
              workspace: thread!,
              access: access,
              wide: widget.state.layout != TabLayout.phone,
            );
          }
          return RaftChatView(
            controller: thread!,
            thread: true,
            onTask: openTask,
            onViewBilling: viewBilling,
          );
        },
      );
    }
    if (ref.kind == 'artifact') {
      return ArtifactWorkspaceViewer(
        session: ArtifactSession.of(widget.workspace),
        target: ArtifactLinkTarget.activity(
          field('artifactId')!,
          ref.fields['version'] as int?,
          commentId: field('commentId'),
        ),
        page: true,
        openSequence: consumed!,
        presented: widget.state.visible,
        onClose: widget.onClose,
      );
    }
    return WorkspaceAuxiliaryHost(
      workspace: widget.workspace,
      state: widget.state,
      router:
          widget.router ?? WorkspaceObjectRouting.of(widget.workspace).router,
      onClose: widget.onClose,
    );
  }
}
