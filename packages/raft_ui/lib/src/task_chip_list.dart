import 'dart:math' as math;

import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'avatar_content.dart';
import 'components.dart' show RaftAvatar, RaftAvatarKind;
import 'design_primitives.dart';
import 'interaction.dart';
import 'icons.dart';
import 'localization.dart';
import 'mounted_avatar_recipe.dart';
import 'mounted_task_chip.dart';
import 'panel_layout.dart' show RaftCssText, raftCssBaseline;
import 'raft/avatar.dart' show RaftAvatarSize;
import 'raft/checkbox.dart';
import 'raft/ui_tokens.dart';
import 'space.dart';
import 'task.dart' show raftTaskStatusLabel;
import 'task_status_badge.dart';
import 'text_scaling.dart' show RaftScaled;
import 'theme.dart';
import 'tokens/tokens.dart';
import 'viewport_breakpoints.dart' show raftBreakpointWidth;

part 'task_chip_page.dart';

/// One task row of [RaftTaskChipList]: facts the app resolved (the list never
/// reads a store or requests anything).
@immutable
class RaftTaskChipRow {
  const RaftTaskChipRow({
    required this.id,
    required this.number,
    required this.title,
    required this.status,
    this.replyCount = 0,
    this.unread = false,
    this.assigneeName,
    this.assigneeIsAgent = false,
    this.assigneeIsViewer = false,
    this.assigneeAvatarUrl,
    this.assigneeAvatarPixelKey,
    this.assigneePresence,
    this.ref,
    this.channelName,
    this.time,
  });
  final String id;
  final int number;
  final String title;

  /// The app's status id (`in_progress`).
  final String status;

  /// The size of the task's own conversation (0: none shown).
  final int replyCount;

  /// New messages in a task conversation the reader follows.
  final bool unread;

  /// Null: unassigned (no assignee slot at all).
  final String? assigneeName;
  final bool assigneeIsAgent, assigneeIsViewer;
  final String? assigneeAvatarUrl, assigneeAvatarPixelKey;
  final RaftAvatarPresence? assigneePresence;

  /// The Tasks page across channels: the task's conversation ref
  /// (`#design:#25`, `dm:@peer:#25`), shown instead of `#25` where the list is
  /// wide. Null: the bare number.
  final String? ref;

  /// The Tasks page across channels: the channel's name, shown in the
  /// trailing group (`#design`) where the list is narrow. Null: none.
  final String? channelName;

  /// The page variant's last slot, after the status (the app's relative time).
  final Widget? time;
}

/// Web `foldCompletedTasks` (taskDoneFold.ts): the open tasks in their
/// order, then the Done and Closed ones. Null where there is nothing to fold,
/// or nothing would be left above the fold (every task completed).
({List<RaftTaskChipRow> open, List<RaftTaskChipRow> completed})?
_foldCompletedTasks(List<RaftTaskChipRow> tasks) {
  final open = <RaftTaskChipRow>[], completed = <RaftTaskChipRow>[];
  for (final task in tasks) {
    (const {'done', 'closed'}.contains(task.status) ? completed : open).add(
      task,
    );
  }
  return open.isEmpty || completed.isEmpty
      ? null
      : (open: open, completed: completed);
}

/// Web `TaskChipList` (components/task/TaskChipList.tsx), the boxed
/// variant under a message: the tasks created from it (task v2), one row
/// each: the number, the title on one line with its reply count right after
/// it, then the assignee and the status grouped at the right (raft-design
/// patterns/tasks.md, compactRow.ts). A box sized by its content, at least
/// 320px and at most the message column, its hairlines meeting its border.
class RaftTaskChipList extends StatefulWidget {
  const RaftTaskChipList({
    super.key,
    required this.tasks,
    required this.onOpen,
    this.foldDone = false,
  });
  final List<RaftTaskChipRow> tasks;

  /// Null paints the rows inert (a host without a task slot).
  final ValueChanged<RaftTaskChipRow>? onOpen;

  /// The thread's first message (Web `foldDone`, v1.45): while any task is
  /// still open, Done and Closed fold into one "N completed" row after the
  /// open ones, opened in place.
  final bool foldDone;

  @override
  State<RaftTaskChipList> createState() => _RaftTaskChipListState();
}

class _RaftTaskChipListState extends State<RaftTaskChipList> {
  bool doneOpen = false;

  @override
  Widget build(BuildContext context) {
    final tasks = widget.tasks;
    if (tasks.isEmpty) return const SizedBox.shrink();
    final t = RaftTokens.of(context);
    final fold = widget.foldDone ? _foldCompletedTasks(tasks) : null;
    final onOpen = widget.onOpen;
    Widget row(RaftTaskChipRow task, {required bool divider}) =>
        _TaskChipListRow(
          key: ValueKey('message-task-chip-${task.id}'),
          task: task,
          divider: divider,
          onOpen: onOpen == null ? null : () => onOpen(task),
        );
    final shown = fold?.open ?? tasks;
    return Padding(
      // `mt-1.5`.
      padding: const EdgeInsets.only(top: 6),
      child: LayoutBuilder(
        builder: (context, box) {
          final max = box.maxWidth.isFinite ? box.maxWidth : 560.0;
          return ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: max < 320 ? max : 320,
              maxWidth: max,
            ),
            child: IntrinsicWidth(
              child: DecoratedBox(
                key: const ValueKey('message-task-chip-list'),
                decoration: BoxDecoration(
                  color: t.ui.layerCard,
                  border: Border.all(color: t.ui.lineHairline),
                  borderRadius: BorderRadius.circular(t.radius),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(t.radius - 1),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < shown.length; i++)
                        row(shown[i], divider: i > 0),
                      if (fold != null) ...[
                        _TaskDoneFoldRow(
                          count: fold.completed.length,
                          open: doneOpen,
                          onToggle: () => setState(() => doneOpen = !doneOpen),
                        ),
                        if (doneOpen)
                          for (final task in fold.completed)
                            row(task, divider: true),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Web `TaskDoneFoldRow`: the row the completed tasks fold behind, a row of
/// the list (its hairline, its hover) with the count in the list's quiet
/// text and a chevron that turns open.
class _TaskDoneFoldRow extends StatelessWidget {
  const _TaskDoneFoldRow({
    required this.count,
    required this.open,
    required this.onToggle,
  });
  final int count;
  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final touch = RaftInteraction.of(context).touch;
    final label = raftFormat(context, '{count} completed', {'count': count});
    return RaftInteractive(
      key: const ValueKey('message-task-chip-done-fold'),
      semanticLabel: label,
      expanded: open,
      onPressed: onToggle,
      builder: (context, state) => DecoratedBox(
        decoration: BoxDecoration(
          color: state.hovered || state.pressed
              ? t.ui.fillPressed.withValues(
                  alpha: t.ui.fillPressed.a * (state.pressed ? 1 : .5),
                )
              : null,
          border: Border(top: BorderSide(color: t.ui.lineHairline)),
        ),
        child: ExcludeSemantics(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: touch ? 44 : 36),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                spacing: 8,
                children: [
                  AnimatedRotation(
                    turns: open ? .25 : 0,
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 160),
                    child: RaftIcon(
                      RaftGlyph.chevronRight,
                      size: 14,
                      color: t.ui.foregroundHint,
                    ),
                  ),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.scale(
                        RaftTypeScale.caption,
                        color: t.ui.foregroundHint,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One row of the `plain` variant of Web v1.24 `TaskChipList`, the rows of
/// the channel Tasks card (ChannelTasksPanel's CompactStatusGroup). Full width
/// with no box of its own, its hairline inset like the content
/// (`--compact-row-inset`: 20px, 16px on a phone), no status badge (the lane
/// names it) and a chevron at the end. One row per item of the card's lazy
/// list, so each row keeps its own place in it.
class RaftTaskCardRow extends StatelessWidget {
  const RaftTaskCardRow({
    super.key,
    required this.task,
    required this.divider,
    required this.onOpen,
  });
  final RaftTaskChipRow task;

  /// The hairline above the row: every row of a lane but its first.
  final bool divider;
  final VoidCallback? onOpen;

  /// `--compact-row-inset`: `1rem` on a phone, `md:1.25rem`.
  static double insetOf(BuildContext context) =>
      raftBreakpointWidth(context) >= 768 ? 20 : 16;

  @override
  Widget build(BuildContext context) => _TaskChipListRow(
    key: ValueKey('message-task-chip-${task.id}'),
    task: task,
    divider: divider,
    inset: insetOf(context),
    plain: true,
    onOpen: onOpen,
  );
}

class _TaskChipListRow extends StatelessWidget {
  const _TaskChipListRow({
    super.key,
    required this.task,
    required this.divider,
    required this.onOpen,
    this.inset = 12,
    this.plain = false,
  });
  final RaftTaskChipRow task;
  final bool divider;
  final VoidCallback? onOpen;

  /// The row's inline padding; the hairline of a plain row starts and ends
  /// where the content does.
  final double inset;

  /// The Tasks card's row: no status badge, a chevron at the end.
  final bool plain;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final touch = RaftInteraction.of(context).touch;
    final statusLabel = raftText(context, raftTaskStatusLabel(task.status));
    final opens = raftFormat(context, 'Open task #{number}: {title}', {
      'number': task.number,
      'title': task.title,
    });
    final open = task.replyCount > 0 || task.unread
        ? '$opens, ${raftTaskChipRepliesLabel(context, count: task.replyCount, unread: task.unread)}'
        : opens;
    final mono = t
        .scale(RaftTypeScale.monoMeta, mono: true, color: t.ui.foregroundHint)
        .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    final titleStyle = t.scale(
      RaftTypeScale.callout,
      weight: FontWeight.w400,
      color: t.ui.foreground,
    );
    return RaftInteractive(
      semanticLabel: open,
      onPressed: onOpen,
      pointerWithinBounds: !plain,
      builder: (context, state) => DecoratedBox(
        decoration: BoxDecoration(
          color: onOpen != null && (state.hovered || state.pressed)
              ? t.ui.fillPressed.withValues(
                  alpha: t.ui.fillPressed.a * (state.pressed ? 1 : .5),
                )
              : null,
          border: Border(
            top: divider && !plain
                ? BorderSide(color: t.ui.lineHairline)
                : BorderSide.none,
          ),
        ),
        child: ExcludeSemantics(
          child: _InsetDivider(
            show: divider && plain,
            inset: inset,
            color: t.ui.lineHairline,
            child: ConstrainedBox(
              // `min-h-11` (44) by touch, the 36px row with a fine pointer.
              constraints: BoxConstraints(minHeight: touch ? 44 : 36),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: inset, vertical: 6),
                // compactRow.ts `COMPACT_ROW_BODY`: the number, the title
                // group, and the assignee and status at the right, wrapping
                // whole onto a second line when the line cannot hold them
                // beside a readable title (a phone, larger text). The lines
                // sit in the middle of the row's least height.
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  heightFactor: 1,
                  child: _RowFlow(
                    gap: 8,
                    rowGap: 4,
                    basis: 160,
                    wrapTrailing: true,
                    overhang: 0,
                    centerMarks: true,
                    basisAtMostTitle: true,
                    children: [
                      Text('#${task.number}', style: mono),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 6,
                        children: [
                          Flexible(
                            child: Text(
                              task.title,
                              key: const ValueKey('message-task-chip-title'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: titleStyle,
                              // One line box whatever the text (a reserved
                              // row's is empty), so the row's height and
                              // baseline never move when the title arrives.
                              strutStyle: StrutStyle.fromTextStyle(
                                titleStyle,
                                forceStrutHeight: true,
                              ),
                            ),
                          ),
                          if (task.replyCount > 0 || task.unread)
                            RaftTaskReplyCount(task: task, style: mono),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 8,
                        children: [
                          if (task.assigneeName != null)
                            Flexible(child: RaftTaskAssignee(task: task)),
                          if (plain)
                            RaftIcon(
                              RaftGlyph.chevronRight,
                              size: 14,
                              color: t.ui.foregroundHint,
                            )
                          else
                            Flexible(
                              child: RaftTaskStatusBadge(
                                status: raftTaskStatusOf(task.status),
                                label: statusLabel,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The hairline above a row, inset from both edges (a side card's list has
/// no edge of its own: its lines run where the content does).
class _InsetDivider extends StatelessWidget {
  const _InsetDivider({
    required this.show,
    required this.inset,
    required this.color,
    required this.child,
  });
  final bool show;
  final double inset;
  final Color color;
  final Widget child;
  @override
  Widget build(BuildContext context) => !show
      ? child
      : Stack(
          fit: StackFit.passthrough,
          children: [
            child,
            Positioned(
              top: 0,
              left: inset,
              right: inset,
              child: IgnorePointer(
                child: SizedBox(height: 1, child: ColoredBox(color: color)),
              ),
            ),
          ],
        );
}

/// Web `TaskReplyCount`: the unread pixel and the number of messages in a
/// task's conversation, after a title (a list row, a board card).
class RaftTaskReplyCount extends StatelessWidget {
  const RaftTaskReplyCount({super.key, required this.task, this.style});
  final RaftTaskChipRow task;

  /// The number's style; null is the compact rows' hint-ink mono.
  final TextStyle? style;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final style =
        this.style ??
        t
            .scale(
              RaftTypeScale.monoMeta,
              mono: true,
              color: t.ui.foregroundHint,
            )
            .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    return Row(
      key: const ValueKey('message-task-chip-replies'),
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        if (task.unread)
          SizedBox.square(
            key: const ValueKey('message-task-chip-unread'),
            dimension: 6,
            child: ColoredBox(color: t.ui.attention),
          ),
        if (task.replyCount > 0) ...[
          RaftThreadIcon(size: 12, color: t.ui.foregroundHint),
          Text('${task.replyCount}', style: style),
        ],
      ],
    );
  }
}

/// Web `TaskAssignee`: the assignee's avatar and name (You for the viewer),
/// as the compact task rows and a board card's foot show them.
class RaftTaskAssignee extends StatelessWidget {
  const RaftTaskAssignee({
    super.key,
    required this.task,
    this.alignToPageRow = false,
  });
  final RaftTaskChipRow task;
  final bool alignToPageRow;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final name = task.assigneeIsViewer
        ? raftText(context, 'You')
        : task.assigneeName!;
    final avatarSize = alignToPageRow ? RaftAvatarSize.xs : null;
    final pageHuman = alignToPageRow && !task.assigneeIsAgent;
    final avatar = RaftAvatar(
      name: task.assigneeName!,
      kind: task.assigneeIsAgent ? RaftAvatarKind.agent : RaftAvatarKind.human,
      imageUrl: task.assigneeAvatarUrl,
      mountedContext: RaftMountedAvatarContext.compactList,
      uiSize: avatarSize,
      presence: task.assigneePresence,
      content: pageHuman || task.assigneeAvatarPixelKey != null
          ? RaftAvatarContent(
              name: task.assigneeName!,
              kind: task.assigneeIsAgent
                  ? RaftAvatarContentKind.agent
                  : RaftAvatarContentKind.human,
              uploadedUrl: pageHuman ? task.assigneeAvatarUrl : null,
              pixelKey: task.assigneeAvatarPixelKey,
              fallback: pageHuman
                  ? Center(
                      child: RaftIcon(
                        RaftGlyph.user,
                        size: RaftAvatarSize.xs.icon,
                        color: t.ui.stickerInk,
                      ),
                    )
                  : null,
            )
          : null,
    );
    final style = t.scale(
      RaftTypeScale.caption,
      weight: task.assigneeIsViewer
          ? FontWeight.w600
          : alignToPageRow
          ? null
          : FontWeight.w400,
      color: task.assigneeIsViewer ? t.ui.foreground : t.ui.foregroundMuted,
    );
    final label = alignToPageRow
        ? RaftCssText(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: raftCompactTaskRowTextStyle(t, style),
          )
        : Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          );
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 192),
      // The name truncates into whatever is left after the avatar and the gap,
      // as Web's `truncate` does. The slot measures itself without reading its
      // own box: the boxed list under a message sizes the whole row by its
      // intrinsic width, which a LayoutBuilder here cannot answer (it would
      // report this group as 0 wide and truncate the name to nothing).
      child: Row(
        key: const ValueKey('message-task-chip-assignee'),
        mainAxisSize: MainAxisSize.min,
        spacing: _avatarGap,
        children: [
          avatar,
          Flexible(child: label),
        ],
      ),
    );
  }

  static const _avatarGap = 6.0;
}

/// The task row's metadata shares the title line height across font sizes.
TextStyle raftCompactTaskRowTextStyle(RaftTokens tokens, TextStyle style) {
  final callout = tokens.scale(RaftTypeScale.callout);
  return style.copyWith(
    height: callout.fontSize! * callout.height! / style.fontSize!,
    leadingDistribution: TextLeadingDistribution.even,
  );
}

/// The accessible label of a row's reply count (Web `task.chip.*`).
String raftTaskChipRepliesLabel(
  BuildContext context, {
  required int count,
  required bool unread,
}) {
  if (count <= 0) {
    return raftText(context, 'New messages in this task you follow');
  }
  final one = count == 1;
  return raftFormat(
    context,
    unread
        ? (one
              ? '{count} message in this task, new ones you follow'
              : '{count} messages in this task, new ones you follow')
        : (one
              ? '{count} message in this task'
              : '{count} messages in this task'),
    {'count': count},
  );
}
