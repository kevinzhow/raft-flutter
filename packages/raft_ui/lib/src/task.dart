import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'control_typography.dart';
import 'localization.dart';

import 'theme.dart';
import 'design_primitives.dart';
import 'icons.dart';
import 'indicators.dart'
    show RaftSkeleton, RaftSkeletonRow, RaftSkeletonVariant;
import 'inline_badge_editor.dart';
import 'recipe_surface.dart';
import 'mounted_task_chip.dart';
import 'task_status_badge.dart';
import 'panel_layout.dart' show RaftCssText;
import 'raft/ui_tokens.dart';
import 'tokens/tokens.dart';
import '../recipes.dart';

const raftTaskStatuses = ['todo', 'in_progress', 'in_review', 'done', 'closed'];

const raftTaskStatusVocabulary = ['backlog', ...raftTaskStatuses];

const raftTaskCreateStatuses = ['backlog', 'todo', 'in_progress'];
const raftTaskTransitions = <String, List<String>>{
  'todo': ['in_progress', 'closed'],
  'in_progress': ['in_review', 'done', 'closed'],
  'in_review': ['done', 'in_progress', 'closed'],
  'done': ['todo', 'in_progress', 'in_review', 'closed'],
  'closed': ['todo', 'in_progress'],
};
String raftTaskStatusLabel(String status) => switch (status) {
  'backlog' => 'Backlog',
  'todo' => 'Todo',
  'in_progress' => 'In progress',
  'in_review' => 'In review',
  'done' => 'Done',
  'closed' => 'Closed',
  _ => status,
};

@immutable
class RaftTaskBadgeRecipe {
  const RaftTaskBadgeRecipe(this.tokens);
  final RaftTokens tokens;
  double get height =>
      RaftMessageTaskChipRecipe(tokens, RaftMessageTaskStatus.todo).chipHeight;
  BoxConstraints target(RaftDensity density) => BoxConstraints(
    minWidth: density == RaftDensity.touch ? RaftMetrics.touchTarget : 0,
    minHeight: density == RaftDensity.touch ? RaftMetrics.touchTarget : height,
  );
}

class RaftTaskStatus extends StatelessWidget {
  const RaftTaskStatus({super.key, required this.status});
  final String status;
  @override
  Widget build(BuildContext context) => RaftTaskStatusBadge(
    status: raftTaskStatusOf(status),
    label: raftText(context, raftTaskStatusLabel(status)),
  );
}

class RaftTaskStatusEditor extends StatelessWidget {
  const RaftTaskStatusEditor({
    super.key,
    required this.status,
    required this.options,
    required this.onSelect,
    this.open,
    this.onOpenChanged,
    this.alignRight = true,
  });
  final String status;
  final List<String> options;
  final ValueChanged<String> onSelect;
  final bool? open;
  final ValueChanged<bool>? onOpenChanged;
  final bool alignRight;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final editor = RaftInlineBadgeEditor(
      label: raftText(context, raftTaskStatusLabel(status)),
      selectedId: status,
      options: [
        for (final s in options)
          RaftInlineBadgeOption(
            id: s,
            label: raftText(
              context,
              status == 'closed' && s == 'todo'
                  ? 'Reopen to Todo'
                  : raftTaskStatusLabel(s),
            ),
          ),
      ],
      onSelect: onSelect,
      taskStatus: raftTaskStatusOf(status),
      open: open,
      onOpenChanged: onOpenChanged,
      alignRight: alignRight,
    );
    final target = RaftTaskBadgeRecipe(t).target(RaftDensityScope.of(context));
    return RaftTouchTargetExpander(
      minSize: Size(target.minWidth, target.minHeight),
      child: editor,
    );
  }
}

const double _selectedRingWidth = 2;

class RaftTaskCard extends StatelessWidget {
  const RaftTaskCard({
    super.key,
    required this.title,
    required this.number,
    required this.status,
    this.channel = '',
    this.description = '',
    this.assignee,
    this.legacy = false,
    this.selected = false,
    this.current = false,
    this.onTap,
    this.onStatus,
    this.statusOptions = const [],
    this.titleEnd,
    this.footerEnd,
  });
  final String title, number, status, channel, description;

  final Widget? titleEnd;

  final Widget? footerEnd;

  final bool selected;

  final bool current;

  final bool legacy;
  final String? assignee;
  final VoidCallback? onTap;
  final ValueChanged<String>? onStatus;
  final List<String> statusOptions;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final rt = RaftRecipeTokens(t);
    final r = RaftTaskCardRecipe.resolve(
      states: RaftRecipeStates({if (t.dark) RaftRecipeStates.dark}),
      tokens: rt,
    );
    TextStyle text(RaftSlotStyle slot, {double? line}) {
      final base = raftCssText
          .merge(DefaultTextStyle.of(context).style)
          .merge(slot.textStyle(rt));
      final size = base.fontSize ?? 16;
      return base.copyWith(
        fontFamily: base.fontFamily ?? t.bodyFont,
        fontFamilyFallback: base.fontFamilyFallback ?? const ['sans-serif'],
        fontSize: size,
        height: base.height ?? line ?? 1.5,
        color: base.color ?? t.strong,
      );
    }

    final document = raftCssText
        .merge(DefaultTextStyle.of(context).style)
        .copyWith(fontSize: 16, height: 1.5);
    final plain = t.option('listGroup.frame', or: 'framed') == 'plain';
    final editable = onStatus != null && statusOptions.isNotEmpty;
    var decoration = plain
        ? BoxDecoration(
            color: t.ui.layerCard,
            border: Border.all(color: t.ui.lineHairline),
            borderRadius: BorderRadius.circular(
              t.size('radius.container', fallback: 10),
            ),
          )
        : r.root.withCssUsedBorderWidths().decoration(rt);
    if (selected || current) {
      decoration = decoration.copyWith(color: t.colors['fill-cell-selected']);
    }
    final borderWidth = switch (decoration.border) {
      Border(:final top) => top.width,
      _ => BorderSide.none.width,
    };
    final ring = selected
        ? Positioned.fill(
            child: IgnorePointer(
              child: Padding(
                padding: EdgeInsets.all(borderWidth),
                child: DecoratedBox(
                  key: const ValueKey('task-card-selected-ring'),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: t.colors['info']!,
                      width: _selectedRingWidth,
                    ),
                    borderRadius: switch (decoration.borderRadius) {
                      final BorderRadius outer =>
                        outer - BorderRadius.circular(borderWidth),
                      _ => null,
                    },
                  ),
                ),
              ),
            ),
          )
        : null;
    final card = Container(
      key: const ValueKey('task-card-surface'),
      width: double.infinity,
      padding: r.root.padding,
      decoration: decoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          RaftInlineLineBox(
            style: document,
            child: _TaskPressable(
              onPressed: onTap,
              radius: BorderRadius.circular(
                t.size('radius.control', fallback: 8),
              ),
              builder: (_) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: plain
                        ? const EdgeInsets.only(bottom: 8)
                        : r.meta.margin,
                    child: _TaskMetaBaseline(
                      child: Row(
                        spacing: r.meta.columnGap ?? 8,
                        children: [
                          if (channel.isNotEmpty)
                            Flexible(
                              child: RaftCssText(
                                '#$channel',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: plain
                                    ? t.scale(
                                        RaftTypeScale.monoMeta,
                                        mono: true,
                                        color: t.ui.foregroundHint,
                                      )
                                    : text(r.channel),
                              ),
                            ),
                          RaftCssText(
                            '#$number',
                            style: plain
                                ? t.scale(
                                    RaftTypeScale.monoMeta,
                                    mono: true,
                                    color: t.ui.foregroundHint,
                                  )
                                : text(r.number),
                          ),
                          if (legacy)
                            RaftCssText(
                              raftText(context, 'Legacy'),
                              style: text(r.legacy),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (titleEnd == null)
                    RaftCssText(
                      title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: plain
                          ? t.scale(RaftTypeScale.body, weight: FontWeight.w600)
                          : text(r.title),
                    )
                  else
                    RaftCssText.rich(
                      TextSpan(
                        text: title,
                        children: [
                          WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: titleEnd,
                            ),
                          ),
                        ],
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: plain
                          ? t.scale(RaftTypeScale.body, weight: FontWeight.w600)
                          : text(r.title),
                    ),
                  if (description.isNotEmpty)
                    Padding(
                      padding: r.description.margin,
                      child: RaftCssText(
                        description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: plain
                            ? t.scale(
                                RaftTypeScale.callout,
                                color: t.ui.foregroundMuted,
                              )
                            : text(r.description),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8), // mt-2
            child: Row(
              spacing: 8,
              children: [
                RaftInlineLineBox(
                  style: document,
                  child: editable
                      ? RaftTaskStatusEditor(
                          status: status,
                          options: statusOptions,
                          onSelect: onStatus!,
                          alignRight: false,
                        )
                      : RaftTaskStatus(status: status),
                ),
                if (footerEnd != null)
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: footerEnd,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    return Semantics(
      button: onTap != null,
      selected: selected || current,
      label: 'Open task #$number: $title',
      onTap: onTap,
      explicitChildNodes: true,
      child: ring == null ? card : Stack(children: [card, ring]),
    );
  }
}

class _TaskMetaBaseline extends SingleChildRenderObjectWidget {
  const _TaskMetaBaseline({required super.child});
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderTaskMetaBaseline();
}

class _RenderTaskMetaBaseline extends RenderProxyBox {
  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final row = child as RenderFlex;
    final first = row.firstChild;
    if (first == null) return null;
    final distance = first.getDistanceToActualBaseline(baseline);
    final offset = (first.parentData! as FlexParentData).offset.dy;
    return distance == null ? null : offset + distance;
  }
}

class RaftTaskSection extends StatelessWidget {
  const RaftTaskSection({
    super.key,
    required this.status,
    required this.count,
    required this.children,
    this.collapsed = false,
    this.onToggle,
    this.triggerKey,
    this.emptyLabel,
  });
  final String status;
  final int count;
  final List<Widget> children;
  final bool collapsed;
  final VoidCallback? onToggle;
  final Key? triggerKey;
  final String? emptyLabel;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final rt = RaftRecipeTokens(t);
    final states = RaftRecipeStates({if (t.dark) RaftRecipeStates.dark});
    final r = RaftTaskListSectionRecipe.resolve(states: states, tokens: rt);
    final trigger = _taskSectionTrigger(
      context,
      r,
      rt,
      status: status,
      count: count,
      collapsed: collapsed,
      onToggle: onToggle,
      triggerKey: triggerKey,
    );
    return RaftRecipeBox(
      style: r.root,
      tokens: rt,
      decorationOverride: (decoration) =>
          t.option('listGroup.frame', or: 'framed') == 'plain'
          ? const BoxDecoration()
          : decoration.copyWith(color: t.components.taskSectionFill),
      padding: t.option('listGroup.frame', or: 'framed') == 'plain'
          ? EdgeInsets.zero
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: 10, // className space-y-2.5
        children: [
          trigger,
          if (!collapsed)
            children.isEmpty
                ? RaftTaskLaneEmpty(
                    label: emptyLabel ?? '',
                    fill: r.empty.backgroundColor?.resolve(rt),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    spacing: 10,
                    children: children,
                  ),
        ],
      ),
    );
  }
}

class RaftSliverTaskSection extends StatelessWidget {
  const RaftSliverTaskSection({
    super.key,
    required this.status,
    required this.count,
    required this.itemBuilder,
    this.collapsed = false,
    this.onToggle,
    this.triggerKey,
    this.emptyLabel,
    this.findChildIndexCallback,
    this.footer,
  });
  final String status;
  final int count;
  final IndexedWidgetBuilder itemBuilder;

  final Widget? footer;
  final bool collapsed;
  final VoidCallback? onToggle;
  final Key? triggerKey;
  final String? emptyLabel;
  final ChildIndexGetter? findChildIndexCallback;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context),
        rt = RaftRecipeTokens(RaftTokens.of(context));
    final r = RaftTaskListSectionRecipe.resolve(
      states: RaftRecipeStates({if (t.dark) RaftRecipeStates.dark}),
      tokens: rt,
    );
    final plain = t.option('listGroup.frame', or: 'framed') == 'plain';
    final current = DefaultTextStyle.of(context).style.color;
    final shadows = r.root.cssShadows(rt, currentColor: current);
    return DecoratedSliver(
      decoration: RaftCssBoxDecoration(
        color: plain ? null : t.components.taskSectionFill,
        border: plain ? null : r.root.border(rt, currentColor: current),
        borderRadius: plain ? null : r.root.borderRadius,
        boxShadow: [
          if (!plain)
            for (final layer in shadows.reversed)
              if (!layer.inset)
                BoxShadow(
                  color: layer.color,
                  offset: layer.offset,
                  blurRadius: raftCssBlurRadius(layer.blur),
                  spreadRadius: layer.spread,
                ),
        ],
      ),
      sliver: SliverPadding(
        padding: plain ? EdgeInsets.zero : r.root.padding,
        sliver: SliverMainAxisGroup(
          slivers: [
            SliverToBoxAdapter(
              child: _taskSectionTrigger(
                context,
                r,
                rt,
                status: status,
                count: count,
                collapsed: collapsed,
                onToggle: onToggle,
                triggerKey: triggerKey,
              ),
            ),
            if (!collapsed && count == 0)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: _taskSectionEmpty(context, r, rt, emptyLabel),
                ),
              ),
            if (!collapsed && count > 0)
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final child = itemBuilder(context, index);
                    return Padding(
                      key: child.key,
                      padding: const EdgeInsets.only(top: 10),
                      child: child,
                    );
                  },
                  childCount: count,
                  findChildIndexCallback: findChildIndexCallback,
                ),
              ),
            if (!collapsed && footer != null) SliverToBoxAdapter(child: footer),
          ],
        ),
      ),
    );
  }
}

Widget _taskSectionTrigger(
  BuildContext context,
  RaftTaskListSectionRecipeStyle r,
  RaftRecipeTokens rt, {
  required String status,
  required int count,
  required bool collapsed,
  VoidCallback? onToggle,
  Key? triggerKey,
}) {
  final t = RaftTokens.of(context);
  final label = raftText(context, raftTaskStatusLabel(status));
  final plain = t.option('listGroup.frame', or: 'framed') == 'plain';
  final raft = plain
      ? RaftTaskListSectionRecipe.resolve(
          states: t.recipeStates(responsive: true),
          tokens: rt,
        )
      : r;
  return Semantics(
    button: onToggle != null,
    expanded: !collapsed,
    label:
        '${collapsed ? raftText(context, 'Show') : raftText(context, 'Hide')} $label',
    excludeSemantics: true,
    onTap: onToggle,
    child: _TaskPressable(
      key: triggerKey,
      onPressed: onToggle,
      radius: raft.trigger.borderRadius,
      builder: (_) => Container(
        constraints: plain
            ? BoxConstraints(minHeight: raft.trigger.minHeight ?? 32)
            : null,
        padding: plain
            ? const EdgeInsets.symmetric(horizontal: 8)
            : r.trigger.padding,
        child: Row(
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: r.heading.columnGap ?? 8,
              children: [
                RaftTaskSectionBadge(status: status, label: label),
                Text(
                  '$count',
                  style: plain
                      ? raft.count
                            .textStyle(rt)
                            .copyWith(
                              fontFamily: t.monoFont,
                              fontFamilyFallback: const ['monospace'],
                            )
                      : r.count
                            .textStyle(rt)
                            .copyWith(
                              fontFamily: t.monoFont,
                              fontSize: 12,
                              height: 16 / 12,
                              color: t.colors['foreground-muted'],
                            ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _taskSectionEmpty(
  BuildContext context,
  RaftTaskListSectionRecipeStyle r,
  RaftRecipeTokens rt,
  String? label,
) => RaftTokens.of(context).option('listGroup.frame', or: 'framed') == 'plain'
    ? RaftTaskLaneEmpty(label: label ?? '')
    : Container(
        padding: r.empty.padding,
        decoration: BoxDecoration(
          color: r.empty.backgroundColor?.resolve(rt),
          borderRadius: r.empty.borderRadius,
          border: Border.all(
            color:
                r.empty.borderColor?.resolve(rt) ??
                RaftTokens.of(context).colors['line-muted']!,
            width: r.empty.borderWidth.top,
          ),
        ),
        child: Text(
          label ?? '',
          style: r.empty
              .textStyle(rt)
              .copyWith(fontFamily: RaftTokens.of(context).bodyFont),
        ),
      );

class RaftTaskSectionBadge extends StatelessWidget {
  const RaftTaskSectionBadge({
    super.key,
    required this.status,
    required this.label,
    this.board = false,
  });
  final String status, label;

  final bool board;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final rt = RaftRecipeTokens(t);
    if (t.option('listGroup.frame', or: 'framed') == 'plain') {
      final ink = board
          ? RaftTaskBoardColumnRecipe.resolve(tokens: rt).badge
                .textStyle(rt)
                .color
          : RaftTaskListSectionRecipe.resolve(tokens: rt).badge
                .textStyle(rt)
                .color;
      return Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          RaftMessageTaskStatusIcon(
            status: raftTaskStatusOf(status),
            color: t.ui.foregroundHint,
          ),
          RaftCssText(
            label,
            style: t.scale(
              RaftTypeScale.footnote,
              weight: FontWeight.w700,
              color: ink ?? t.ui.foregroundHint,
            ),
            controlLabel: true,
          ),
        ],
      );
    }
    final badge = board
        ? RaftTaskBoardColumnRecipe.resolve(tokens: rt).badge
        : RaftTaskListSectionRecipe.resolve(tokens: rt).badge;

    final base = badge.textStyle(rt);
    final size = base.fontSize ?? 10;
    final fg = base.color ?? t.strong;
    final iconColor = switch (status) {
      'in_progress' => t.semantic.taskStatusInProgressStrong,
      'in_review' => t.semantic.taskStatusInReviewStrong,
      'done' => t.semantic.taskStatusDoneStrong,
      'closed' => t.semantic.taskStatusClosedStrong,
      _ => t.semantic.taskStatusTodoStrong,
    };
    return Container(
      padding: badge.padding,
      decoration: BoxDecoration(color: null, border: badge.border(rt)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: badge.columnGap ?? 4,
        children: [
          RaftMessageTaskStatusIcon(
            status: raftTaskStatusOf(status),
            color: iconColor,
            size: badge.target('& svg')?.width ?? 10,
          ),
          Text(
            label,
            style: RaftControlTypography.of(
              context,
              base.copyWith(
                fontFamily: base.fontFamily ?? t.headingFont,
                fontSize: size,
                height: base.height ?? 1.5,
                color: fg,
                letterSpacing: base.letterSpacing,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class RaftTaskCardSkeleton extends StatelessWidget {
  const RaftTaskCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return ExcludeSemantics(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: t.card,
          borderRadius: BorderRadius.circular(t.radius),
          border: Border.all(color: t.colors['line-loading-card']!),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: RaftSkeleton(variant: RaftSkeletonVariant.line, width: 64),
            ),
            RaftSkeletonRow(lineFractions: [1, .5]),
            Align(
              alignment: Alignment.centerLeft,
              child: RaftSkeleton(width: 96, height: 24),
            ),
          ],
        ),
      ),
    );
  }
}

class RaftTaskDragFeedback extends StatelessWidget {
  const RaftTaskDragFeedback({
    super.key,
    required this.width,
    required this.child,
  });
  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Material(
      type: MaterialType.transparency,
      child: SizedBox(
        width: width,
        child: DecoratedBox(
          decoration: BoxDecoration(
            // ds-allow: the card's own `rounded-container`, lifted
            borderRadius: BorderRadius.circular(
              t.size('radius.container', fallback: 10),
            ),
            boxShadow: [
              for (final layer in t.shadowLayers('shadow.float').reversed)
                if (!layer.inset) layer.toBoxShadow(),
            ],
          ),
          child: IgnorePointer(child: child),
        ),
      ),
    );
  }
}

class RaftTaskBoardColumn extends StatelessWidget {
  const RaftTaskBoardColumn({
    super.key,
    required this.status,
    required this.count,
    required this.collapsed,
    required this.onToggle,
    required this.body,
    this.triggerKey,
    this.dropActive = false,
    this.dropBlockedLabel,
  });
  final String status, count;
  final bool collapsed, dropActive;
  final VoidCallback onToggle;
  final Widget body;
  final Key? triggerKey;

  final String? dropBlockedLabel;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final rt = RaftRecipeTokens(t);
    final r = RaftTaskBoardColumnRecipe.resolve(
      states: t.recipeStates(responsive: true),
      tokens: rt,
    );
    final label = raftText(context, raftTaskStatusLabel(status));
    final countText = Text(
      count,
      style: r.count
          .textStyle(rt)
          .copyWith(
            fontFamily: t.monoFont,
            fontFamilyFallback: const ['monospace'],
          ),
    );
    final heading = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: r.heading.columnGap ?? 8,
      children: [
        RaftTaskSectionBadge(status: status, label: label, board: true),
        countText,
      ],
    );
    final trigger = Semantics(
      button: true,
      expanded: !collapsed,
      label:
          '${collapsed ? raftText(context, 'Show') : raftText(context, 'Hide')} $label',
      excludeSemantics: true,
      onTap: onToggle,
      child: _TaskPressable(
        key: triggerKey,
        onPressed: onToggle,
        radius: r.trigger.borderRadius,
        builder: (hovered) => ConstrainedBox(
          constraints: BoxConstraints(minHeight: r.trigger.minHeight ?? 32),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            spacing: r.trigger.columnGap ?? 8,
            children: [
              Flexible(child: heading),
              _TaskColumnChevron(
                open: !collapsed,
                size: r.chevron.target('& svg')?.width ?? 14,
                color: hovered
                    ? t.ui.foreground
                    : r.chevron.textStyle(rt).color ?? t.ui.foregroundHint,
              ),
            ],
          ),
        ),
      ),
    );
    final radius = r.root.borderRadius?.topLeft.x ?? 0;
    final column = SizedBox(
      width: r.root.width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          trigger,
          if (!collapsed) ...[
            const SizedBox(height: 8),
            Flexible(
              child: _TaskDropScope(
                allowed: dropActive,
                blockedLabel: dropActive ? null : dropBlockedLabel,
                child: body,
              ),
            ),
          ],
        ],
      ),
    );
    if (!(collapsed && dropActive)) return column;
    final outline = RaftTaskBoardColumnRecipe.resolve(
      states: t.recipeStates(
        responsive: true,
        extra: const ['data-drop-collapsed=true', 'data-drop-state=allowed'],
      ),
      tokens: rt,
    ).root;
    return CustomPaint(
      foregroundPainter: _LaneEmptyPainter(
        null,
        outline.outlineColor?.resolve(rt) ?? t.ui.lineStrong,
        outline.outlineWidth ?? 0,
        radius,
        outset: outline.outlineOffset ?? 0,
      ),
      child: column,
    );
  }
}

class _TaskColumnChevron extends StatelessWidget {
  const _TaskColumnChevron({
    required this.open,
    required this.size,
    required this.color,
  });
  final bool open;
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => AnimatedRotation(
    turns: open ? 0 : -.25,
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 150),
    curve: const Cubic(.4, 0, .2, 1),
    child: RaftIcon(RaftGlyph.chevronDown, size: size, color: color),
  );
}

class _TaskDropScope extends InheritedWidget {
  const _TaskDropScope({
    required this.allowed,
    required this.blockedLabel,
    required super.child,
  });
  final bool allowed;
  final String? blockedLabel;
  static _TaskDropScope? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_TaskDropScope>();
  @override
  bool updateShouldNotify(_TaskDropScope old) =>
      old.allowed != allowed || old.blockedLabel != blockedLabel;
}

class _TaskPressable extends StatefulWidget {
  const _TaskPressable({
    super.key,
    required this.onPressed,
    required this.radius,
    required this.builder,
  });
  final VoidCallback? onPressed;
  final BorderRadius? radius;
  final Widget Function(bool hovered) builder;
  @override
  State<_TaskPressable> createState() => _TaskPressableState();
}

class _TaskPressableState extends State<_TaskPressable> {
  bool focused = false, hovered = false;
  @override
  Widget build(BuildContext context) {
    final onPressed = widget.onPressed;
    return FocusableActionDetector(
      enabled: onPressed != null,
      includeFocusSemantics: false,
      mouseCursor: onPressed == null
          ? MouseCursor.defer
          : SystemMouseCursors.click,
      onShowFocusHighlight: (value) => setState(() => focused = value),
      onShowHoverHighlight: (value) => setState(() => hovered = value),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) => onPressed?.call(),
        ),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: onPressed,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: widget.radius,
            boxShadow: focused && onPressed != null
                ? RaftTokens.of(context).focusShadows
                : null,
          ),
          child: widget.builder(hovered && onPressed != null),
        ),
      ),
    );
  }
}

class RaftTaskLaneEmpty extends StatelessWidget {
  const RaftTaskLaneEmpty({
    super.key,
    required this.label,
    this.board = false,
    this.fill,
  });
  final String label;

  final bool board;

  final Color? fill;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    if (board || t.option('listGroup.frame', or: 'framed') == 'plain') {
      final drop = board ? _TaskDropScope.of(context) : null;
      if (drop?.allowed ?? false) return const SizedBox.shrink();
      final blocked = drop?.blockedLabel;
      final rt = RaftRecipeTokens(t);
      final states = t.recipeStates(responsive: true);
      final e = board
          ? RaftTaskBoardColumnRecipe.resolve(states: states, tokens: rt).empty
          : RaftTaskListSectionRecipe.resolve(states: states, tokens: rt).empty;
      return ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: double.infinity,
          minHeight: e.minHeight ?? 0,
        ),
        child: CustomPaint(
          painter: _LaneEmptyPainter(
            null,
            e.borderColor?.resolve(rt) ?? t.ui.lineSeam,
            e.borderWidth.top,
            e.borderRadius?.topLeft.x ?? 0,
          ),
          child: Padding(
            padding: e.padding,
            child: Align(
              heightFactor: 1,
              child: RaftCssText(
                blocked ?? label,
                textAlign: TextAlign.center,
                style: t.scale(
                  RaftTypeScale.footnote,
                  color: blocked != null
                      ? t.ui.foregroundMuted
                      : t.ui.foregroundHint,
                ),
              ),
            ),
          ),
        ),
      );
    }
    final borderWidth = board ? (1.0) : 2.0;
    final borderColor = t.colors['line-muted']!;
    final radius = 8.0;
    final fillColor = board ? (t.colors['layer-panel']) : fill;
    return SizedBox(
      width: double.infinity,
      child: CustomPaint(
        painter: _LaneEmptyPainter(fillColor, borderColor, borderWidth, radius),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 12 + borderWidth,
            vertical: 20 + borderWidth,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: t.headingFont,
              fontFamilyFallback: t.fontFallback,
              fontSize: 14,
              height: 20 / 14,
              leadingDistribution: TextLeadingDistribution.even,
              color: t.colors['foreground-muted'],
            ),
          ),
        ),
      ),
    );
  }
}

class _LaneEmptyPainter extends CustomPainter {
  const _LaneEmptyPainter(
    this.fill,
    this.color,
    this.width,
    this.radius, {
    this.outset = 0,
  });
  final Color? fill, color;
  final double width, radius, outset;

  @override
  void paint(Canvas canvas, Size size) {
    final grow = outset > 0 ? outset + width : 0.0;
    final outer = RRect.fromRectAndRadius(
      (Offset.zero & size).inflate(grow),
      Radius.circular(radius + grow),
    );
    if (fill != null) canvas.drawRRect(outer, Paint()..color = fill!);
    final path = Path()..addRRect(outer.deflate(width / 2));
    final paint = Paint()
      ..color = color!
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    final dash = width * 3;
    for (final metric in path.computeMetrics()) {
      final count = ((metric.length + dash) / (dash * 2)).floor().clamp(
        1,
        10000,
      );
      final gap = count > 1 ? (metric.length - count * dash) / count : 0.0;
      for (var i = 0; i < count; i++) {
        final start = i * (dash + gap);
        canvas.drawPath(metric.extractPath(start, start + dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_LaneEmptyPainter old) =>
      old.fill != fill ||
      old.color != color ||
      old.width != width ||
      old.radius != radius ||
      old.outset != outset;
}

class RaftTaskLoadMoreButton extends StatelessWidget {
  const RaftTaskLoadMoreButton({
    super.key,
    required this.onPressed,
    this.loading = false,
  });
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => RaftControl(
      variant: RaftControlVariant.outline,
      visualHeight: 32,
      visualWidth: constraints.maxWidth,
      minimumTargetSize: 32,
      onPressed: loading ? null : onPressed,
      child: Center(
        child: Text(
          raftText(context, loading ? 'Loading more…' : 'Load more'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12, height: 16 / 12),
        ),
      ),
    ),
  );
}
