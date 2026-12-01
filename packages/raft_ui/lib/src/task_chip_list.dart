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

  final String status;

  final int replyCount;

  final bool unread;

  final String? assigneeName;
  final bool assigneeIsAgent, assigneeIsViewer;
  final String? assigneeAvatarUrl, assigneeAvatarPixelKey;
  final RaftAvatarPresence? assigneePresence;

  final String? ref;

  final String? channelName;

  final Widget? time;
}

class RaftTaskChipList extends StatelessWidget {
  const RaftTaskChipList({
    super.key,
    required this.tasks,
    required this.onOpen,
  });
  final List<RaftTaskChipRow> tasks;

  final ValueChanged<RaftTaskChipRow>? onOpen;

  @override
  Widget build(BuildContext context) {
    if (tasks.isEmpty) return const SizedBox.shrink();
    final t = RaftTokens.of(context);
    return Padding(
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
                      for (var i = 0; i < tasks.length; i++)
                        _TaskChipListRow(
                          key: ValueKey('message-task-chip-${tasks[i].id}'),
                          task: tasks[i],
                          divider: i > 0,
                          onOpen: onOpen == null
                              ? null
                              : () => onOpen!(tasks[i]),
                        ),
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

class RaftTaskCardList extends StatelessWidget {
  const RaftTaskCardList({
    super.key,
    required this.tasks,
    required this.onOpen,
  });
  final List<RaftTaskChipRow> tasks;
  final ValueChanged<RaftTaskChipRow>? onOpen;

  static double insetOf(BuildContext context) =>
      raftBreakpointWidth(context) >= 768 ? 20 : 16;

  @override
  Widget build(BuildContext context) {
    if (tasks.isEmpty) return const SizedBox.shrink();
    final inset = insetOf(context);
    return Column(
      key: const ValueKey('channel-tasks-list'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < tasks.length; i++)
          _TaskChipListRow(
            key: ValueKey('message-task-chip-${tasks[i].id}'),
            task: tasks[i],
            divider: i > 0,
            inset: inset,
            plain: true,
            onOpen: onOpen == null ? null : () => onOpen!(tasks[i]),
          ),
      ],
    );
  }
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

  final double inset;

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
    return RaftInteractive(
      semanticLabel: open,
      onPressed: onOpen,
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
              constraints: BoxConstraints(minHeight: touch ? 44 : 36),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: inset, vertical: 6),
                child: Row(
                  spacing: 8,
                  children: [
                    Text('#${task.number}', style: mono),
                    Flexible(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 6,
                        children: [
                          Flexible(
                            child: Text(
                              task.title,
                              key: const ValueKey('message-task-chip-title'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.scale(
                                RaftTypeScale.callout,
                                weight: FontWeight.w400,
                                color: t.ui.foreground,
                              ),
                            ),
                          ),
                          if (task.replyCount > 0 || task.unread)
                            RaftTaskReplyCount(task: task, style: mono),
                        ],
                      ),
                    ),
                    const Spacer(),
                    if (task.assigneeName != null) RaftTaskAssignee(task: task),
                    if (plain)
                      RaftIcon(
                        RaftGlyph.chevronRight,
                        size: 14,
                        color: t.ui.foregroundHint,
                      )
                    else
                      RaftTaskStatusBadge(
                        status: raftTaskStatusOf(task.status),
                        label: statusLabel,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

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

class RaftTaskReplyCount extends StatelessWidget {
  const RaftTaskReplyCount({super.key, required this.task, this.style});
  final RaftTaskChipRow task;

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
      child: LayoutBuilder(
        builder: (context, box) => Row(
          key: const ValueKey('message-task-chip-assignee'),
          mainAxisSize: MainAxisSize.min,
          spacing: box.maxWidth < (avatarSize?.extent ?? 20) + _avatarGap
              ? 0
              : _avatarGap,
          children: [
            avatar,
            Flexible(child: label),
          ],
        ),
      ),
    );
  }

  static const _avatarGap = 6.0;
}

TextStyle raftCompactTaskRowTextStyle(RaftTokens tokens, TextStyle style) {
  final callout = tokens.scale(RaftTypeScale.callout);
  return style.copyWith(
    height: callout.fontSize! * callout.height! / style.fontSize!,
    leadingDistribution: TextLeadingDistribution.even,
  );
}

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
