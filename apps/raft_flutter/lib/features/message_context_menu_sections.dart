import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/agent_context_view_api.dart';
import '../data/user_error.dart';
import '../data/workspace_controller.dart';
import 'agent_context_view_store.dart';
import 'copy_message_link.dart';
import 'message_menu_targets.dart';
import 'message_task_actions.dart';
import 'workspace_offline_notice.dart';

/// The message context menu's content (Web v1.24 MessageItem context menu,
/// MessageItem.tsx:4777-5000): the reaction row, then the sections by what
/// the action does. Keep going here: Reply in thread, Follow, Mark thread as
/// unread, the task entry. Take it elsewhere: Copy link, Copy Markdown,
/// Select text (touch), Forward, Select message. Just for me: Save,
/// Translate, Mark the channel or DM as unread. [pick] receives the chosen
/// entry's id; the caller runs it after the menu closes.
///
/// [translate] is null when manual translation is not offered, else whether
/// it is pending. [follow] is null when the thread cannot be followed here,
/// else whether it is followed. For eligible agent messages, probes
/// [AgentContextViewStore.loadStatus] while the menu is open and appends the
/// View context (or Retry view context) section once settled.
Widget messageContextMenu(
  BuildContext menuContext,
  WorkspaceController w, {
  required ValueChanged<String> pick,
  required ValueChanged<String>? onReact,
  required bool taskItems,
  required Map<String, dynamic>? task,
  required bool? translate,
  required bool select,
  required bool thread,
  required bool saved,
  required bool quote,
  required bool? follow,
  required MessageMenuTargets targets,
}) {
  final offline = w.client.restoredOffline;
  RaftMessageContextMenuItem item(String value, String label, Widget icon) =>
      RaftMessageContextMenuItem(
        key: ValueKey('message-menu-$value'),
        label: raftText(menuContext, label),
        icon: icon,
        onPressed: () => pick(value),
      );
  final unreadIcon = raftMessageMenuIcon(RaftGlyph.messageSquareDot);
  final baseSections = <List<RaftMessageContextMenuItem>>[
    [
      if (thread && !offline)
        item(
          'thread',
          'Reply in thread',
          Builder(
            builder: (c) => RaftMessageThreadGlyph(
              size: 14,
              color: DefaultTextStyle.of(c).style.color,
            ),
          ),
        ),
      if (follow != null && !offline)
        follow
            ? item(
                'unfollow',
                'Unfollow thread',
                raftMessageMenuIcon(RaftGlyph.messageCircleOff),
              )
            : item(
                'follow',
                'Follow thread',
                raftMessageMenuIcon(RaftGlyph.messageCirclePlus),
              ),
      if (targets.markThread != null && !offline)
        item('mark-thread-unread', 'Mark thread as unread', unreadIcon),
      if (taskItems && !offline)
        task == null
            ? messageTaskMenuItem(item)
            : task['status'] == 'done'
            ? item(
                'task-reopen',
                'Reopen task',
                raftMessageMenuIcon(RaftGlyph.rotateCcw),
              )
            : item(
                'task-done',
                'Mark as Done',
                raftMessageMenuIcon(RaftGlyph.checkCircle),
              ),
    ],
    [
      if (quote && !offline)
        item('quote', 'Quote', raftMessageMenuIcon(RaftGlyph.textQuote)),
      item('copy-link', 'Copy link', raftMessageMenuIcon(RaftGlyph.link)),
      item(
        'copy-markdown',
        'Copy Markdown',
        raftMessageMenuIcon(RaftGlyph.copy),
      ),
      if (targets.selectText)
        item(
          'select-text',
          'Select text',
          raftMessageMenuIcon(RaftGlyph.squareDashedText),
        ),
      if (targets.forward && !offline)
        item('forward', 'Forward', raftMessageMenuIcon(RaftGlyph.forward)),
      if (select)
        item(
          'select',
          'Select message',
          raftMessageMenuIcon(RaftGlyph.listChecks),
        ),
    ],
    [
      if (!offline)
        item(
          'save',
          saved ? 'Remove from Saved' : 'Save',
          raftMessageMenuIcon(
            saved ? RaftGlyph.bookmarkMinus : RaftGlyph.bookmark,
          ),
        ),
      // Translating… while the request is pending.
      if (translate != null && !offline)
        RaftMessageContextMenuItem(
          key: const ValueKey('message-menu-translate'),
          label: raftText(
            menuContext,
            translate ? 'Translating…' : 'Translate',
          ),
          icon: raftMessageMenuIcon(RaftGlyph.languages),
          onPressed: translate ? null : () => pick('translate'),
        ),
      if (targets.markConversation != null && !offline)
        item(
          'mark-conversation-unread',
          targets.dm ? 'Mark DM as unread' : 'Mark channel as unread',
          unreadIcon,
        ),
    ],
    // Web: Edit and Delete's own last group, before View Context; not red,
    // since the confirm is the next step.
    [
      if (targets.edit != null)
        item('edit', 'Edit', raftMessageMenuIcon(RaftGlyph.pencil)),
      if (targets.delete != null)
        item('delete', 'Delete', raftMessageMenuIcon(RaftGlyph.trash2)),
    ],
  ];

  RaftMessageContextMenu buildMenu(
    List<RaftMessageContextMenuItem>? extraSection,
  ) => RaftMessageContextMenu(
    onDismiss: () => Navigator.of(menuContext).pop(),
    reactionLabel: (emoji) =>
        raftFormat(menuContext, 'React with {emoji}', {'emoji': emoji}),
    onReact: onReact,
    sections: [
      ...baseSections,
      if (extraSection != null && extraSection.isNotEmpty) extraSection,
    ],
  );

  final viewContext = targets.viewContext;
  if (viewContext == null || offline) {
    return buildMenu(null);
  }
  return _ViewContextMenuProbe(
    workspace: w,
    agentId: viewContext.agentId,
    pick: pick,
    buildMenu: buildMenu,
  );
}

class _ViewContextMenuProbe extends StatefulWidget {
  const _ViewContextMenuProbe({
    required this.workspace,
    required this.agentId,
    required this.pick,
    required this.buildMenu,
  });

  final WorkspaceController workspace;
  final String agentId;
  final ValueChanged<String> pick;
  final RaftMessageContextMenu Function(
    List<RaftMessageContextMenuItem>? extraSection,
  )
  buildMenu;

  @override
  State<_ViewContextMenuProbe> createState() => _ViewContextMenuProbeState();
}

class _ViewContextMenuProbeState extends State<_ViewContextMenuProbe> {
  late AgentContextViewStore _store;

  @override
  void initState() {
    super.initState();
    _store = AgentContextViewStore.of(widget.workspace);
    _store.addListener(_onStoreChanged);
    _scheduleLoad();
  }

  @override
  void didUpdateWidget(_ViewContextMenuProbe oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.workspace != widget.workspace) {
      _store.removeListener(_onStoreChanged);
      _store = AgentContextViewStore.of(widget.workspace);
      _store.addListener(_onStoreChanged);
      _scheduleLoad();
    } else if (oldWidget.agentId != widget.agentId) {
      _scheduleLoad();
    }
  }

  @override
  void dispose() {
    _store.removeListener(_onStoreChanged);
    super.dispose();
  }

  void _onStoreChanged() {
    if (mounted) setState(() {});
  }

  void _scheduleLoad() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_store.loadStatus(widget.agentId));
    });
  }

  List<RaftMessageContextMenuItem>? _extraSection(BuildContext context) {
    final fetch = _store.statusFetchFor(widget.agentId);
    final retrying = _store.isStatusPending(widget.agentId);
    switch (fetch) {
      case AgentContextViewStatusLoaded(:final status):
        if (status is AgentContextViewStatusUnavailable &&
            status.reason == AgentContextViewStatusReason.unsupportedRuntime) {
          return null;
        }
        return [
          RaftMessageContextMenuItem(
            key: const ValueKey('message-menu-view-context'),
            label: raftText(context, 'View context'),
            icon: raftMessageMenuIcon(RaftGlyph.scanText),
            onPressed: () => widget.pick('view-context'),
          ),
        ];
      case AgentContextViewStatusFailed():
        return [
          RaftMessageContextMenuItem(
            key: const ValueKey('message-menu-view-context-retry'),
            label: raftText(context, 'Retry view context'),
            hint: raftText(context, "Couldn't check"),
            icon: retrying
                ? const Center(child: RaftSpinner(size: 14))
                : raftMessageMenuIcon(RaftGlyph.refreshCw),
            onPressed: retrying
                ? null
                : () =>
                      unawaited(_store.loadStatus(widget.agentId, force: true)),
          ),
        ];
      case AgentContextViewStatusGone():
      case null:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) =>
      widget.buildMenu(_extraSection(context));
}

const _cachedChoices = {'copy-link', 'copy-markdown', 'select-text', 'select'};

Future<void> runMessageContextMenuChoice(
  BuildContext context,
  WorkspaceController workspace,
  RaftMessage message,
  String choice, {
  required Map<String, dynamic>? task,
  required MessageMenuTargets targets,
  required VoidCallback onSelect,
  required Future<void> Function() onThread,
  required Future<void> Function(String) onReact,
  required Future<void> Function() onSave,
  required String Function() time,
  required ValueChanged<String> quote,
}) async {
  if (workspace.client.restoredOffline && !_cachedChoices.contains(choice)) {
    showRaftToast(context, workspaceOfflineMessagesReason(context));
    return;
  }
  final followedThreads = workspace.services.followedThreads;
  try {
    switch (choice) {
      case 'copy-link':
        await copyMessageLink(workspace, message);
      case 'copy-markdown':
        await Clipboard.setData(ClipboardData(text: message.content));
      case 'translate':
        unawaited(workspace.services.translations.translate(message));
      case 'select':
        onSelect();
      case 'thread':
        await onThread();
      case 'save':
        await onSave();
      case 'follow':
        await followedThreads.follow(message.id);
      case 'unfollow':
        if (targets.threadChannelId case final threadId?) {
          await followedThreads.unfollow(message.id, threadChannelId: threadId);
        }
      case 'task-from-message':
        await runMessageTaskAction(context, workspace, message);
      case final reaction when reaction.startsWith('react:'):
        await onReact(reaction.substring(6));
    }
    if (context.mounted) {
      await targets.run(
        context,
        workspace,
        message,
        choice,
        time: time,
        quote: quote,
      );
    }
    if ((choice == 'task-done' || choice == 'task-reopen') && task != null) {
      await workspace.command(
        'PATCH',
        '/tasks/${task['id']}/status',
        data: {'status': choice == 'task-done' ? 'done' : 'todo'},
      );
    }
  } catch (error) {
    if (context.mounted) {
      showRaftToast(context, userErrorText(error, where: 'message action'));
    }
  }
}
