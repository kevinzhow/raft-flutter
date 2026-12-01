part of 'task_chip_list.dart';

@immutable
class RaftTaskRowSelection {
  const RaftTaskRowSelection({
    required this.selecting,
    required this.isSelected,
    required this.onSelect,
  });

  final bool selecting;
  final bool Function(String taskId) isSelected;

  final void Function(RaftTaskChipRow task, {required bool range}) onSelect;
}

const double _focusRingWidth = 2;
const double _pageRowEndInset = 12;

double _compactStatusBaselineInset(
  RaftTokens tokens,
  RaftMessageTaskStatus status,
  TextStyle mono,
) {
  final recipe = RaftMessageTaskChipRecipe(tokens, status);
  if (!recipe.squareStatus) return 0;
  final icon = RaftMessageTaskStatusIcon.pixelOf(tokens);
  final badgeDescent = (recipe.chipHeight - icon) / 2;
  final monoDescent = mono.fontSize! * mono.height! - raftCssBaseline(mono);
  return (monoDescent - badgeDescent).clamp(0.0, double.infinity);
}

Color _pageListHairline(RaftTokens t, [Color? fill]) {
  final line = t.ui.lineHairline;
  final card = t.ui.layerCard;
  if (card.a != 1 || line.a == 0 || line.a == 1) return line;
  return raftChromeBlend(
    line,
    fill == null ? card : Color.alphaBlend(fill, card),
  );
}

const double raftTaskPageNarrowWidth = 448;

class RaftTaskPageList extends StatelessWidget {
  const RaftTaskPageList({
    super.key,
    required this.tasks,
    required this.onOpen,
    this.showStatus = true,
    this.showChannel = false,
    this.showAssignee = true,
    this.showUnassigned = false,
    this.unassignedLabel,
    this.currentTaskId,
    this.selection,
    this.wrapTitle = true,
    this.rowWrap,
  });
  final List<RaftTaskChipRow> tasks;

  final Widget Function(String taskId, Widget row)? rowWrap;
  final ValueChanged<RaftTaskChipRow> onOpen;
  final bool showStatus;

  final bool showChannel;

  final bool showAssignee;

  final bool showUnassigned;

  final String? unassignedLabel;

  final String? currentTaskId;
  final RaftTaskRowSelection? selection;

  final bool wrapTitle;

  @override
  Widget build(BuildContext context) {
    if (tasks.isEmpty) return const SizedBox.shrink();
    final t = RaftTokens.of(context);
    final radius = t.size('radius.container', fallback: 10);
    return LayoutBuilder(
      builder: (context, box) {
        final narrow =
            box.maxWidth.isFinite && box.maxWidth < raftTaskPageNarrowWidth;
        return DecoratedBox(
          key: const ValueKey('tasks-page-list'),
          decoration: BoxDecoration(
            color: t.ui.layerCard,
            border: Border.all(color: _pageListHairline(t)),
            borderRadius: BorderRadius.circular(radius),
          ),
          child: Padding(
            padding: const EdgeInsets.all(RaftSpace.hairline),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radius - 1),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < tasks.length; i++)
                    _wrapped(
                      tasks[i].id,
                      _PageRow(
                        key: ValueKey('tasks-page-row-${tasks[i].id}'),
                        task: tasks[i],
                        divider: i > 0,
                        narrow: narrow,
                        list: this,
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

extension on RaftTaskPageList {
  Widget _wrapped(String id, Widget row) => rowWrap?.call(id, row) ?? row;
}

class _PageRow extends StatefulWidget {
  const _PageRow({
    super.key,
    required this.task,
    required this.divider,
    required this.narrow,
    required this.list,
  });
  final RaftTaskChipRow task;
  final bool divider, narrow;
  final RaftTaskPageList list;

  @override
  State<_PageRow> createState() => _PageRowState();
}

class _PageRowState extends State<_PageRow> {
  bool _hovered = false, _pressed = false, _boxFocused = false;
  final _boxFocus = FocusNode(debugLabel: 'tasks-page-row-select');

  @override
  void initState() {
    super.initState();
    _boxFocus.addListener(_boxFocusChanged);
  }

  @override
  void dispose() {
    _boxFocus
      ..removeListener(_boxFocusChanged)
      ..dispose();
    super.dispose();
  }

  void _boxFocusChanged() {
    if (_boxFocused != _boxFocus.hasFocus) {
      setState(() => _boxFocused = _boxFocus.hasFocus);
    }
  }

  RaftTaskRowSelection? get _selection => widget.list.selection;

  void _activate() {
    final sel = _selection;
    if (sel != null) {
      final keys = HardwareKeyboard.instance;
      final shift = keys.isShiftPressed;
      if (sel.selecting ||
          keys.isMetaPressed ||
          keys.isControlPressed ||
          shift) {
        sel.onSelect(widget.task, range: shift);
        return;
      }
    }
    widget.list.onOpen(widget.task);
  }

  void _longPress() {
    final sel = _selection;
    if (sel == null) return;
    HapticFeedback.selectionClick();
    sel.onSelect(widget.task, range: false);
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final list = widget.list;
    final task = widget.task;
    final sel = _selection;
    final touch = RaftInteraction.of(context).touch;
    final selected = sel?.isSelected(task.id) ?? false;
    final current = list.currentTaskId == task.id;
    final selecting = sel?.selecting ?? false;

    final base = selected || current ? t.colors['fill-cell-selected'] : null;
    final overlay = _pressed
        ? t.colors['fill-medium']
        : _hovered
        ? t.colors['fill-subtle']
        : null;
    final fill = base == null
        ? overlay
        : overlay == null
        ? base
        : Color.alphaBlend(overlay, base);

    final boxShown = selecting || selected;
    final gutterWidth = sel == null ? 0.0 : (t.desktop ? 8.0 : 12.0) + 20;
    final gutter = sel == null
        ? null
        : GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _activate,
            child: Padding(
              padding: EdgeInsetsDirectional.only(start: t.desktop ? 8 : 12),
              child: Center(
                widthFactor: 1,
                child: SizedBox.square(
                  dimension: 20,
                  child: touch && !boxShown
                      ? null
                      : Opacity(
                          opacity:
                              boxShown || (!touch && (_hovered || _boxFocused))
                              ? 1
                              : 0,
                          alwaysIncludeSemantics: true,
                          child: RaftCheckbox(
                            key: ValueKey('tasks-page-row-select-${task.id}'),
                            value: selected,
                            focusNode: _boxFocus,
                            semanticLabel: raftFormat(
                              context,
                              'Select #{taskNumber} {title}',
                              {'taskNumber': task.number, 'title': task.title},
                            ),
                            onChanged: (_) => sel.onSelect(
                              task,
                              range: HardwareKeyboard.instance.isShiftPressed,
                            ),
                          ),
                        ),
                ),
              ),
            ),
          );

    final opens = raftFormat(context, 'Open task #{number}: {title}', {
      'number': task.number,
      'title': task.title,
    });
    final open = task.replyCount > 0 || task.unread
        ? '$opens, ${raftTaskChipRepliesLabel(context, count: task.replyCount, unread: task.unread)}'
        : opens;
    final minHeight = t.desktop ? RaftDesktopMetrics.rowHeight : 44.0;
    final vertical = t.desktop ? 5.5 : 6.0;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Listener(
        onPointerDown: (e) {
          if (e.buttons & kPrimaryButton != 0) setState(() => _pressed = true);
        },
        onPointerUp: (_) {
          if (_pressed) setState(() => _pressed = false);
        },
        onPointerCancel: (_) {
          if (_pressed) setState(() => _pressed = false);
        },
        child: DecoratedBox(
          key: ValueKey('tasks-page-row-cell-${task.id}'),
          decoration: BoxDecoration(
            color: fill,
            border: Border(
              top: widget.divider
                  ? BorderSide(color: _pageListHairline(t, fill))
                  : BorderSide.none,
            ),
          ),
          child: Stack(
            children: [
              Padding(
                padding: EdgeInsetsDirectional.only(start: gutterWidth),
                child: RaftInteractive(
                  semanticLabel: open,
                  semanticValue: list.showStatus
                      ? raftText(context, raftTaskStatusLabel(task.status))
                      : null,
                  selected: current,
                  expandTouchTarget: false,
                  onPressed: _activate,
                  onLongPress: touch && sel != null ? _longPress : null,
                  builder: (context, state) => DecoratedBox(
                    key: ValueKey('tasks-page-row-open-${task.id}'),
                    position: DecorationPosition.foreground,
                    decoration: BoxDecoration(
                      border: state.focusVisible
                          ? Border.all(color: t.ink, width: _focusRingWidth)
                          : null,
                    ),
                    child: ExcludeSemantics(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: minHeight),
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Padding(
                            padding: EdgeInsetsDirectional.fromSTEB(
                              sel == null ? 12 : 8,
                              vertical,
                              _pageRowEndInset,
                              vertical,
                            ),
                            child: _PageRowContent(
                              task: task,
                              list: list,
                              narrow: widget.narrow,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (gutter != null)
                PositionedDirectional(
                  start: 0,
                  top: 0,
                  bottom: 0,
                  width: gutterWidth,
                  child: gutter,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PageRowContent extends StatelessWidget {
  const _PageRowContent({
    required this.task,
    required this.list,
    required this.narrow,
  });
  final RaftTaskChipRow task;
  final RaftTaskPageList list;
  final bool narrow;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final mono = t
        .scale(RaftTypeScale.monoMeta, mono: true, color: t.ui.foregroundHint)
        .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    final lineMono = raftCompactTaskRowTextStyle(t, mono);
    final number = '#${task.number}';
    final lead = list.showChannel && !narrow && task.ref != null
        ? task.ref!
        : number;
    final channel =
        list.showChannel &&
            narrow &&
            task.channelName != null &&
            task.channelName!.isNotEmpty
        ? '#${task.channelName!.replaceFirst(RegExp('^#'), '')}'
        : null;
    final assigned = task.assigneeName != null;
    final showAssignee = list.showAssignee && assigned;
    final unassigned = list.showAssignee && list.showUnassigned && !assigned;
    final statusLabel = raftText(context, raftTaskStatusLabel(task.status));
    final compactStatus = list.showChannel && narrow;
    final scaled = RaftScaled.grows(context);
    final desktopLayout =
        MediaQuery.sizeOf(context).width >= RaftLayoutMetrics.desktopBreakpoint;
    final singleLineMeta = narrow && desktopLayout && !scaled;
    final status = raftTaskStatusOf(task.status);
    final statusBadge = list.showStatus
        ? RaftTaskStatusBadge(
            status: status,
            label: statusLabel,
            labelHidden: compactStatus,
          )
        : null;
    final titleStyle = t.scale(
      RaftTypeScale.callout,
      weight: FontWeight.w400,
      color: t.ui.foreground,
    );
    return _RowFlow(
      gap: 8,
      rowGap: 4,
      basis: 160,
      wrapTrailing: !singleLineMeta,
      children: [
        RaftCssText(
          lead,
          key: const ValueKey('message-task-chip-number'),
          style: lineMono,
        ),
        Row(
          key: const ValueKey('message-task-chip-title-group'),
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          spacing: 6,
          children: [
            Flexible(
              child: list.wrapTitle
                  ? RaftCssText(
                      task.title,
                      key: const ValueKey('message-task-chip-title'),
                      style: titleStyle,
                      strutStyle: StrutStyle.fromTextStyle(
                        titleStyle,
                        forceStrutHeight: true,
                      ),
                      softWrap: true,
                    )
                  : Text(
                      task.title,
                      key: const ValueKey('message-task-chip-title'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: titleStyle,
                    ),
            ),
            if (task.replyCount > 0 || task.unread)
              RaftTaskReplyCount(task: task, style: lineMono),
          ],
        ),
        Wrap(
          key: const ValueKey('message-task-chip-meta'),
          alignment: WrapAlignment.end,
          crossAxisAlignment: compactStatus && !scaled
              ? WrapCrossAlignment.end
              : WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            if (channel != null)
              RaftCssText(
                channel,
                key: const ValueKey('message-task-chip-channel'),
                style: lineMono,
              ),
            if (unassigned)
              RaftCssText(
                unassignedLabel(list),
                key: const ValueKey('message-task-chip-unassigned'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: raftCompactTaskRowTextStyle(
                  t,
                  t.scale(RaftTypeScale.caption, color: t.ui.foregroundHint),
                ),
              ),
            if (showAssignee)
              RaftTaskAssignee(task: task, alignToPageRow: true),
            if (statusBadge != null)
              KeyedSubtree(
                key: const ValueKey('message-task-chip-status'),
                child: compactStatus && singleLineMeta
                    ? Padding(
                        padding: EdgeInsets.only(
                          bottom: _compactStatusBaselineInset(
                            t,
                            status,
                            lineMono,
                          ),
                        ),
                        child: statusBadge,
                      )
                    : statusBadge,
              ),
            ?task.time,
          ],
        ),
      ],
    );
  }

  String unassignedLabel(RaftTaskPageList list) =>
      list.unassignedLabel ?? 'Unassigned';
}

class _RowFlow extends MultiChildRenderObjectWidget {
  const _RowFlow({
    required super.children,
    required this.gap,
    required this.rowGap,
    required this.basis,
    required this.wrapTrailing,
  });
  final double gap, rowGap, basis;
  final bool wrapTrailing;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderRowFlow(
    gap: gap,
    rowGap: rowGap,
    basis: basis,
    wrapTrailing: wrapTrailing,
  );

  @override
  void updateRenderObject(BuildContext context, _RenderRowFlow renderObject) {
    renderObject
      ..gap = gap
      ..rowGap = rowGap
      ..basis = basis
      ..wrapTrailing = wrapTrailing;
  }
}

class _RowFlowParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderRowFlow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _RowFlowParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _RowFlowParentData> {
  _RenderRowFlow({
    required double gap,
    required double rowGap,
    required double basis,
    required bool wrapTrailing,
  }) : _gap = gap,
       _rowGap = rowGap,
       _basis = basis,
       _wrapTrailing = wrapTrailing;

  double _gap, _rowGap, _basis;
  bool _wrapTrailing;
  set gap(double v) {
    if (v == _gap) return;
    _gap = v;
    markNeedsLayout();
  }

  set rowGap(double v) {
    if (v == _rowGap) return;
    _rowGap = v;
    markNeedsLayout();
  }

  set basis(double v) {
    if (v == _basis) return;
    _basis = v;
    markNeedsLayout();
  }

  set wrapTrailing(bool value) {
    if (value == _wrapTrailing) return;
    _wrapTrailing = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _RowFlowParentData) {
      child.parentData = _RowFlowParentData();
    }
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _layout(constraints, dry: true);

  @override
  void performLayout() {
    size = _layout(constraints, dry: false);
  }

  Size _layout(BoxConstraints constraints, {required bool dry}) {
    final lead = firstChild!;
    final title = childAfter(lead)!;
    final trail = childAfter(title)!;
    final width = constraints.maxWidth.isFinite
        ? constraints.maxWidth
        : constraints.minWidth;
    Size measure(RenderBox box, BoxConstraints c) {
      if (dry) return box.getDryLayout(c);
      box.layout(c, parentUsesSize: true);
      return box.size;
    }

    double baseline(RenderBox box, BoxConstraints c, Size s) {
      final b = dry
          ? box.getDryBaseline(c, TextBaseline.alphabetic)
          : box.getDistanceToBaseline(TextBaseline.alphabetic, onlyReal: true);
      return b ?? s.height / 2;
    }

    final loose = BoxConstraints(maxWidth: width);
    final leadSize = measure(lead, loose);
    final trailConstraints = BoxConstraints(
      maxWidth: _wrapTrailing ? width + _pageRowEndInset : double.infinity,
    );
    final trailSize = measure(trail, trailConstraints);
    final fits =
        leadSize.width + _gap + _basis + _gap + trailSize.width <= width + .5;
    final titleWidth =
        (fits
                ? width - leadSize.width - trailSize.width - 2 * _gap
                : width - leadSize.width - _gap)
            .clamp(0.0, double.infinity);
    final titleConstraints = BoxConstraints(
      minWidth: titleWidth,
      maxWidth: titleWidth,
    );
    final titleSize = measure(title, titleConstraints);

    final leadBase = baseline(lead, loose, leadSize);
    final titleBase = baseline(title, titleConstraints, titleSize);
    var ascent = leadBase > titleBase ? leadBase : titleBase;
    var descent = (leadSize.height - leadBase) > (titleSize.height - titleBase)
        ? leadSize.height - leadBase
        : titleSize.height - titleBase;
    double trailBase = 0;
    if (fits) {
      trailBase = baseline(trail, trailConstraints, trailSize);
      if (trailBase > ascent) ascent = trailBase;
      final d = trailSize.height - trailBase;
      if (d > descent) descent = d;
    }
    final lineHeight = ascent + descent;
    var height = lineHeight;
    if (!dry) {
      (lead.parentData as _RowFlowParentData).offset = Offset(
        0,
        ascent - leadBase,
      );
      (title.parentData as _RowFlowParentData).offset = Offset(
        leadSize.width + _gap,
        ascent - titleBase,
      );
      if (fits) {
        (trail.parentData as _RowFlowParentData).offset = Offset(
          width - trailSize.width,
          ascent - trailBase,
        );
      } else {
        (trail.parentData as _RowFlowParentData).offset = Offset(
          (width - trailSize.width).clamp(0.0, width),
          lineHeight + _rowGap,
        );
      }
    }
    if (!fits) height = lineHeight + _rowGap + trailSize.height;
    return constraints.constrain(Size(width, height));
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      defaultComputeDistanceToFirstActualBaseline(baseline);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
