part of 'task_chip_list.dart';

/// Web `TaskRowSelection` (components/task/TaskChipList.tsx): rows that can be
/// selected on the Tasks page. Facts and one callback; the app owns the
/// selection (its anchor, the range, the scope).
@immutable
class RaftTaskRowSelection {
  const RaftTaskRowSelection({
    required this.selecting,
    required this.isSelected,
    required this.onSelect,
  });

  /// Something is selected: every row shows its box and a tap selects.
  final bool selecting;
  final bool Function(String taskId) isSelected;

  /// The row was picked: [range] with Shift (a run from the last pick), else
  /// a toggle.
  final void Function(RaftTaskChipRow task, {required bool range}) onSelect;
}

/// Tailwind `inset-ring-2`: the keyboard focus ring of a row.
const double _focusRingWidth = 2;
const double _pageRowEndInset = 12;

// The compact badge's baseline is the bottom of its centred status SVG.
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

/// The list's own width under which a row is narrow (Web `@max-md/tasks`,
/// 28rem of the page's `@container/tasks`): the channel moves into the
/// trailing group and the status keeps only its pixel.
const double raftTaskPageNarrowWidth = 448;

/// Web v1.24 `TaskChipList` `variant="page"` (components/task/TaskChipList.tsx,
/// compactRow.ts `COMPACT_LIST_PAGE`): the Tasks page's list, a box as wide as
/// the page with rows edge to edge, no chevron (a row opens the task beside the
/// list). With [selection] a row is a list cell: a check box in a left gutter
/// (on hover with a pointer, on every row while something is selected, on a
/// selected row), the title wrapping, the trailing group (channel, assignee,
/// status, time) wrapping as a whole onto a second line where the row is too
/// narrow for both.
///
/// Gestures (touch and pointer follow [RaftInteraction], never the width):
/// Cmd/Ctrl-click toggles, Shift-click asks for a range, any tap while
/// selecting toggles instead of opening, a long press by touch selects,
/// Enter/Space opens (selects while selecting).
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
  }) : _count = null,
       _taskAt = null,
       _indexOf = null,
       _timeRevision = null;

  const RaftTaskPageList.sliver({
    super.key,
    required int count,
    required RaftTaskChipRow Function(int index) taskAt,
    required int? Function(String id) indexOf,
    Object? Function(Widget? time)? timeRevision,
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
  }) : tasks = const [],
       _count = count,
       _taskAt = taskAt,
       _indexOf = indexOf,
       _timeRevision = timeRevision;

  final List<RaftTaskChipRow> tasks;
  final int? _count;
  final RaftTaskChipRow Function(int index)? _taskAt;
  final int? Function(String id)? _indexOf;
  final Object? Function(Widget?)? _timeRevision;

  /// Wraps each row (its id and the row), for what the app marks a row with
  /// (the task slot's focus return). The row's key stays on the row.
  final Widget Function(String taskId, Widget row)? rowWrap;
  final ValueChanged<RaftTaskChipRow> onOpen;
  final bool showStatus;

  /// Across channels: the number names its channel (`#design:#25`).
  final bool showChannel;

  /// False where every row's assignee is the reader (Assigned to me).
  final bool showAssignee;

  /// Say [unassignedLabel] where nobody has the task.
  final bool showUnassigned;

  /// Web `task.filter.unassigned`, translated by the app (the shared
  /// catalog's "Unassigned" is another action's copy).
  final String? unassignedLabel;

  /// The task open beside the list: its row takes the selected-cell fill.
  final String? currentTaskId;
  final RaftTaskRowSelection? selection;

  /// The title takes the row's remaining width and wraps (breaking anywhere);
  /// false keeps it on one line, cut.
  final bool wrapTitle;

  @override
  Widget build(BuildContext context) {
    if (_count case final count?) return _buildSliver(context, count);
    if (tasks.isEmpty) return const SizedBox.shrink();
    final t = RaftTokens.of(context);
    final radius = t.size('radius.container', fallback: 10);
    return LayoutBuilder(
      builder: (context, box) {
        final narrow =
            box.maxWidth.isFinite && box.maxWidth < raftTaskPageNarrowWidth;
        return DecoratedBox(
          key: const ValueKey('tasks-page-list'),
          decoration: _decoration(t, radius),
          child: Padding(
            padding: const EdgeInsets.all(RaftSpace.hairline),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radius - 1),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < tasks.length; i++)
                    _row(tasks[i], i, narrow),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  BoxDecoration _decoration(RaftTokens tokens, double radius) => BoxDecoration(
    color: tokens.ui.layerCard,
    border: Border.all(color: _pageListHairline(tokens)),
    borderRadius: BorderRadius.circular(radius),
  );

  Widget _row(
    RaftTaskChipRow task,
    int index,
    bool narrow, {
    RaftTaskPageList Function()? currentList,
  }) {
    final row = _PageRow(
      key: ValueKey('tasks-page-row-${task.id}'),
      task: task,
      divider: index > 0,
      narrow: narrow,
      list: this,
      currentList: currentList,
    );
    return rowWrap?.call(task.id, row) ?? row;
  }

  Widget _buildSliver(BuildContext context, int count) {
    if (count == 0) return const SliverToBoxAdapter();
    final tokens = RaftTokens.of(context);
    final radius = tokens.size('radius.container', fallback: 10);
    Widget? rows;
    bool? narrow;
    return DecoratedSliver(
      key: const ValueKey('tasks-page-list'),
      decoration: _decoration(tokens, radius),
      sliver: SliverPadding(
        padding: const EdgeInsets.all(RaftSpace.hairline),
        sliver: SliverLayoutBuilder(
          builder: (context, constraints) {
            final nextNarrow =
                constraints.crossAxisExtent + 2 * RaftSpace.hairline <
                raftTaskPageNarrowWidth;
            if (narrow == nextNarrow) return rows!;
            narrow = nextNarrow;
            return rows = SliverList.builder(
              itemCount: count,
              findChildIndexCallback: (key) =>
                  key is ValueKey<String> ? _indexOf!(key.value) : null,
              itemBuilder: (context, index) {
                final task = _taskAt!(index);
                final row = _StablePageRow(
                  task: task,
                  index: index,
                  narrow: nextNarrow,
                  list: this,
                );
                final corner = Radius.circular(radius - 1);
                return KeyedSubtree(
                  key: ValueKey(task.id),
                  child: index == 0 || index == count - 1
                      ? ClipRRect(
                          borderRadius: BorderRadius.vertical(
                            top: index == 0 ? corner : Radius.zero,
                            bottom: index == count - 1 ? corner : Radius.zero,
                          ),
                          child: row,
                        )
                      : row,
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _StablePageRow extends StatefulWidget {
  const _StablePageRow({
    required this.task,
    required this.index,
    required this.narrow,
    required this.list,
  });

  final RaftTaskChipRow task;
  final int index;
  final bool narrow;
  final RaftTaskPageList list;

  Object get revision => (
    task.id,
    task.number,
    task.title,
    task.status,
    task.replyCount,
    task.unread,
    task.assigneeName,
    task.assigneeIsAgent,
    task.assigneeIsViewer,
    task.assigneeAvatarUrl,
    task.assigneeAvatarPixelKey,
    switch (task.assigneePresence) {
      final presence? => (
        presence.activity,
        presence.external,
        presence.online,
        presence.label,
      ),
      null => null,
    },
    task.ref,
    task.channelName,
    list._timeRevision?.call(task.time) ?? task.time,
    index > 0,
    narrow,
    list.showStatus,
    list.showChannel,
    list.showAssignee,
    list.showUnassigned,
    list.unassignedLabel,
    list.wrapTitle,
    list.currentTaskId == task.id,
    list.selection?.selecting,
    list.selection?.isSelected(task.id),
  );

  @override
  State<_StablePageRow> createState() => _StablePageRowState();
}

class _StablePageRowState extends State<_StablePageRow> {
  Object? _revision;
  Widget? _child;

  @override
  Widget build(BuildContext context) {
    final revision = widget.revision;
    if (revision != _revision) {
      _revision = revision;
      _child = widget.list._row(
        widget.task,
        widget.index,
        widget.narrow,
        currentList: () => widget.list,
      );
    }
    return _child!;
  }
}

class _PageRow extends StatefulWidget {
  const _PageRow({
    super.key,
    required this.task,
    required this.divider,
    required this.narrow,
    required this.list,
    this.currentList,
  });
  final RaftTaskChipRow task;
  final bool divider, narrow;
  final RaftTaskPageList list;
  final RaftTaskPageList Function()? currentList;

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

  RaftTaskPageList get _actions => widget.currentList?.call() ?? widget.list;
  RaftTaskRowSelection? get _selection => _actions.selection;

  /// A click (a tap, Enter, Space) on the row: selects while selecting, with
  /// Cmd/Ctrl or Shift; else opens.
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
    _actions.onOpen(widget.task);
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
    final current = _actions.currentTaskId == task.id;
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
    // `pl-3 md:pointer-fine:pl-2` and the 20px box: the gutter at the cell's
    // inner start, as tall as the row.
    final gutterWidth = sel == null ? 0.0 : (t.desktop ? 8.0 : 12.0) + 20;
    final gutter = sel == null
        ? null
        : GestureDetector(
            // The gutter around the box opens the task, as the rest of the row.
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
                            onChanged: (_) => _selection?.onSelect(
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
                  // The status is an icon alone where the list is narrow: say
                  // it after the label.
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
                      // `focus-visible:inset-ring-2 inset-ring-ink`.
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
          // Give the desktop pixel badge the text line's descent so their
          // bottom alignment matches the source flex baseline.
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

/// The page row's flex-wrap line (compactRow.ts `COMPACT_ROW_BODY`): the
/// number, the title group taking the rest of the line, and the trailing group
/// at the right, all on the first baseline. The trailing group wraps, whole,
/// onto a second line (still at the right) when the line cannot hold it beside
/// a readable title ([basis] wide). When the number leaves no line for the
/// title group even at its basis (a long number at large text), the title
/// group wraps under the number and takes that line, as a flex-wrap item
/// does; the trailing group follows it or wraps once more. A wrapping
/// trailing group may reach
/// [overhang] into the row's end padding. With [centerMarks] a trailing group
/// with no text is centred on the line; with [basisAtMostTitle] a title
/// shorter than [basis] keeps only its own width (Web `max-w-max`).
class _RowFlow extends MultiChildRenderObjectWidget {
  const _RowFlow({
    required super.children,
    required this.gap,
    required this.rowGap,
    required this.basis,
    required this.wrapTrailing,
    this.overhang = _pageRowEndInset,
    this.centerMarks = false,
    this.basisAtMostTitle = false,
  });
  final double gap, rowGap, basis, overhang;
  final bool wrapTrailing, centerMarks, basisAtMostTitle;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderRowFlow(
    gap: gap,
    rowGap: rowGap,
    basis: basis,
    wrapTrailing: wrapTrailing,
    overhang: overhang,
    centerMarks: centerMarks,
    basisAtMostTitle: basisAtMostTitle,
  );

  @override
  void updateRenderObject(BuildContext context, _RenderRowFlow renderObject) {
    renderObject
      ..gap = gap
      ..rowGap = rowGap
      ..basis = basis
      ..wrapTrailing = wrapTrailing
      ..overhang = overhang
      ..centerMarks = centerMarks
      ..basisAtMostTitle = basisAtMostTitle;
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
    required double overhang,
    required bool centerMarks,
    required bool basisAtMostTitle,
  }) : _gap = gap,
       _rowGap = rowGap,
       _basis = basis,
       _wrapTrailing = wrapTrailing,
       _overhang = overhang,
       _centerMarks = centerMarks,
       _basisAtMostTitle = basisAtMostTitle;

  double _gap, _rowGap, _basis, _overhang;
  bool _wrapTrailing, _centerMarks, _basisAtMostTitle;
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

  set overhang(double v) {
    if (v == _overhang) return;
    _overhang = v;
    markNeedsLayout();
  }

  set centerMarks(bool value) {
    if (value == _centerMarks) return;
    _centerMarks = value;
    markNeedsLayout();
  }

  set basisAtMostTitle(bool value) {
    if (value == _basisAtMostTitle) return;
    _basisAtMostTitle = value;
    markNeedsLayout();
  }

  // A list sized by its rows' content (the boxed list under a message) asks
  // for these: the widest is every group on one line, the narrowest the
  // widest group's least (each can have a line of its own).
  @override
  double computeMaxIntrinsicWidth(double height) {
    final lead = firstChild!, title = childAfter(lead)!;
    final trail = childAfter(title)!;
    return lead.getMaxIntrinsicWidth(double.infinity) +
        _gap +
        title.getMaxIntrinsicWidth(double.infinity) +
        _gap +
        trail.getMaxIntrinsicWidth(double.infinity);
  }

  @override
  double computeMinIntrinsicWidth(double height) {
    final lead = firstChild!, title = childAfter(lead)!;
    final trail = childAfter(title)!;
    return [
      lead.getMinIntrinsicWidth(double.infinity),
      title.getMinIntrinsicWidth(double.infinity),
      trail.getMinIntrinsicWidth(double.infinity),
    ].reduce(math.max);
  }

  // The lines' heights at [width], without baselines (not every box can
  // answer a dry one).
  double _heightAt(double width) {
    final lead = firstChild!, title = childAfter(lead)!;
    final trail = childAfter(title)!;
    final w = width.isFinite ? width : computeMaxIntrinsicWidth(0);
    final leadWidth = math.min(lead.getMaxIntrinsicWidth(double.infinity), w);
    final trailWidth = math.min(
      trail.getMaxIntrinsicWidth(double.infinity),
      w + _overhang,
    );
    final (:titleStart, :fits) = _lines(w, leadWidth, title, trailWidth);
    final titleWidth = math.max(
      0.0,
      fits ? w - titleStart - trailWidth - _gap : w - titleStart,
    );
    final leadHeight = lead.getMaxIntrinsicHeight(leadWidth);
    final titleHeight = title.getMaxIntrinsicHeight(titleWidth);
    final line = titleStart == 0
        ? titleHeight
        : math.max(leadHeight, titleHeight);
    final trailHeight = trail.getMaxIntrinsicHeight(trailWidth);
    final rest = fits
        ? math.max(line, trailHeight)
        : line + _rowGap + trailHeight;
    return titleStart == 0 ? leadHeight + _rowGap + rest : rest;
  }

  /// Web flex-wrap's lines: the title group shares the number's line when
  /// both fit at its basis, else it starts a line of its own ([titleStart]
  /// 0); the trailing group [fits] after it on that line, or wraps.
  ({double titleStart, bool fits}) _lines(
    double width,
    double leadWidth,
    RenderBox title,
    double trailWidth,
  ) {
    final basis = _basisFor(title);
    final beside = leadWidth + _gap + basis <= width + .5;
    final titleStart = beside ? leadWidth + _gap : 0.0;
    return (
      titleStart: titleStart,
      fits: titleStart + basis + _gap + trailWidth <= width + .5,
    );
  }

  /// The title's room before the trailing group wraps: [_basis], or less
  /// for a shorter title with [_basisAtMostTitle] (Web `max-w-max`).
  double _basisFor(RenderBox title) => _basisAtMostTitle
      ? math.min(_basis, title.getMaxIntrinsicWidth(double.infinity))
      : _basis;

  @override
  double computeMinIntrinsicHeight(double width) => _heightAt(width);

  @override
  double computeMaxIntrinsicHeight(double width) => _heightAt(width);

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

    double? textBaseline(RenderBox box, BoxConstraints c) => dry
        ? box.getDryBaseline(c, TextBaseline.alphabetic)
        : box.getDistanceToBaseline(TextBaseline.alphabetic, onlyReal: true);
    double baseline(RenderBox box, BoxConstraints c, Size s) =>
        textBaseline(box, c) ?? s.height / 2;

    final loose = BoxConstraints(maxWidth: width);
    final leadSize = measure(lead, loose);
    final trailConstraints = BoxConstraints(
      // The compact desktop flex group is shrink-0. In a clipped column it
      // stays on one line, beyond the row's edge if necessary.
      maxWidth: _wrapTrailing ? width + _overhang : double.infinity,
    );
    final trailSize = measure(trail, trailConstraints);
    final (:titleStart, :fits) = _lines(
      width,
      leadSize.width,
      title,
      trailSize.width,
    );
    final wrapsTitle = titleStart == 0;
    final titleWidth =
        (fits
                ? width - titleStart - trailSize.width - _gap
                : width - titleStart)
            .clamp(0.0, double.infinity);
    final titleConstraints = BoxConstraints(
      minWidth: titleWidth,
      maxWidth: titleWidth,
    );
    final titleSize = measure(title, titleConstraints);

    final leadBase = baseline(lead, loose, leadSize);
    final titleBase = baseline(title, titleConstraints, titleSize);
    // The title's line: the number's too unless the title wrapped under it.
    var ascent = wrapsTitle ? titleBase : math.max(leadBase, titleBase);
    var descent = wrapsTitle
        ? titleSize.height - titleBase
        : math.max(leadSize.height - leadBase, titleSize.height - titleBase);
    double trailBase = 0;
    if (fits) {
      // A group of marks with no text (the plain row's chevron) is centred
      // on the line (`data-row-mark`), not set on a baseline it lacks.
      final text = textBaseline(trail, trailConstraints);
      if (text == null && _centerMarks) {
        final extra = (trailSize.height - ascent - descent) / 2;
        if (extra > 0) {
          ascent += extra;
          descent += extra;
        }
        trailBase = trailSize.height / 2 + (ascent - descent) / 2;
      } else {
        trailBase = text ?? trailSize.height / 2;
        if (trailBase > ascent) ascent = trailBase;
        final d = trailSize.height - trailBase;
        if (d > descent) descent = d;
      }
    }
    final lineHeight = ascent + descent;
    // The title's line starts under the number's when it wrapped.
    final top = wrapsTitle ? leadSize.height + _rowGap : 0.0;
    if (!dry) {
      (lead.parentData as _RowFlowParentData).offset = Offset(
        0,
        wrapsTitle ? 0 : ascent - leadBase,
      );
      (title.parentData as _RowFlowParentData).offset = Offset(
        titleStart,
        top + ascent - titleBase,
      );
      if (fits) {
        (trail.parentData as _RowFlowParentData).offset = Offset(
          width - trailSize.width,
          top + ascent - trailBase,
        );
      } else {
        (trail.parentData as _RowFlowParentData).offset = Offset(
          (width - trailSize.width).clamp(0.0, width),
          top + lineHeight + _rowGap,
        );
      }
    }
    final height = fits
        ? top + lineHeight
        : top + lineHeight + _rowGap + trailSize.height;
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
