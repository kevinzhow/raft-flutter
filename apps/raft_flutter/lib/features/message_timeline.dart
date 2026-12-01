import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_chat_core/flutter_chat_core.dart' as chat;
import 'package:raft_ui/raft_ui.dart' show RaftThreadOutlineGutter, raftText;

import 'message_preparation.dart';
import 'timeline_scrollbar.dart';
import 'timeline_row_reuse.dart';
import 'timeline_boundary_change.dart';
import 'timeline_extents.dart';

class RaftMessageTimeline extends StatefulWidget {
  const RaftMessageTimeline({
    super.key,
    required this.controller,
    required this.messages,
    required this.centerIndex,
    required this.epoch,
    required this.rowBuilder,
    required this.indexOfId,
    required this.slivers,
    this.estimateRow,
    this.empty,
    this.hasOlder = false,
    this.loadingOlder = false,
    this.onLoadOlder,
    this.hasNewer = false,
    this.onLoadNewer,
    this.onRecenter,
    this.cacheExtent,
    this.canPrepareNearbyRows,
    this.rowRevision,
    this.retainRow,
    this.extentRevision,
  });

  final RaftTimelineScrollController controller;

  final List<chat.Message> messages;
  final int centerIndex;

  final int epoch;
  final Widget Function(BuildContext context, int index) rowBuilder;

  final Object? Function(int index)? rowRevision;
  final bool Function(int index)? retainRow;

  final Object? extentRevision;
  final int? Function(String id) indexOfId;
  final double Function(int index)? estimateRow;

  final List<Widget> Function(Widget history, Widget forward) slivers;
  final Widget? empty;
  final bool hasOlder, loadingOlder;
  final VoidCallback? onLoadOlder;
  final bool hasNewer;
  final VoidCallback? onLoadNewer;

  final void Function(int index, RaftTimelineAlignment alignment)? onRecenter;
  final double? cacheExtent;

  final bool Function()? canPrepareNearbyRows;

  static const double prefetchViewports = 2;

  static const double edgeLoadMinimum = 600;

  @visibleForTesting
  static int debugRowBuilds = 0;

  @override
  State<RaftMessageTimeline> createState() => _RaftMessageTimelineState();
}

class _RaftMessageTimelineState extends State<RaftMessageTimeline>
    implements RaftTimelineThumbDriver {
  double nearbyCache = 250;
  final recentRows = TimelineRowRetention();
  final _keyboardOlderScroll = _KeyboardOlderScrollAction();

  final _timelineFocus = FocusNode(debugLabel: 'timeline', skipTraversal: true);
  RaftMessageTimeline? listsOwner;
  Widget? historyList, forwardList;
  TimelineExtentIndex? extentIndex;
  List<chat.Message>? extentRows;
  Object? extentRevision;
  late final nearbyPreparation = MessagePreparation(
    isIdle: () =>
        mounted &&
        TickerMode.valuesOf(context).enabled &&
        widget.cacheExtent == null &&
        (widget.canPrepareNearbyRows?.call() ?? false),
  );

  void prepareNearbyRows() {
    if (singlePosition?.viewportDimension == nearbyCache) {
      nearbyPreparation.cancel();
      return;
    }
    nearbyPreparation.replace(
      List.generate(
        64,
        (_) => () {
          final position = singlePosition;
          if (position == null) return;
          final target = position.viewportDimension;
          if (nearbyCache >= target) {
            if (nearbyCache > target) setState(() => nearbyCache = target);
            nearbyPreparation.cancel();
            return;
          }
          setState(() => nearbyCache = math.min(target, nearbyCache + 128));
        },
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (TickerMode.valuesOf(context).enabled &&
        widget.canPrepareNearbyRows != null) {
      prepareNearbyRows();
    } else {
      nearbyPreparation.cancel();
      nearbyCache = 250;
    }
  }

  @override
  void dispose() {
    _timelineFocus.dispose();
    nearbyPreparation.dispose();
    recentRows.dispose();
    super.dispose();
  }

  ScrollDirection userDirection = ScrollDirection.idle;

  bool spent = false;
  bool newerSpent = false;

  @override
  void didUpdateWidget(RaftMessageTimeline oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.canPrepareNearbyRows != null && widget.cacheExtent == null) {
      prepareNearbyRows();
    } else {
      nearbyPreparation.cancel();
    }
    if (!identical(oldWidget.controller, widget.controller)) {
      spent = false;
      newerSpent = false;
      userDirection = ScrollDirection.idle;
      thumb = null;
      nearbyCache = 250;
    }
    if (oldWidget.loadingOlder && !widget.loadingOlder) {
      spent = false;
      newerSpent = false;
    }
  }

  ScrollPosition? get singlePosition {
    final controller = widget.controller;
    if (controller.positions.length != 1) return null;
    final position = controller.position;
    return position.hasContentDimensions && position.hasViewportDimension
        ? position
        : null;
  }

  bool nearTop(ScrollPosition position) =>
      position.extentBefore <=
      math.max(
        RaftMessageTimeline.edgeLoadMinimum,
        position.viewportDimension * RaftMessageTimeline.prefetchViewports,
      );

  void userMovedOlder() {
    final load = widget.onLoadOlder, position = singlePosition;
    if (position == null || !nearTop(position)) return;
    if (spent ||
        load == null ||
        !widget.hasOlder ||
        widget.loadingOlder ||
        widget.controller.pending != null) {
      return;
    }
    spent = true;
    load();
  }

  void rearmOutsideTop() {
    final position = singlePosition;
    if (spent &&
        !widget.loadingOlder &&
        position != null &&
        !nearTop(position)) {
      spent = false;
    }
  }

  void userMovedNewer() {
    final position = singlePosition, load = widget.onLoadNewer;
    if (position == null) return;
    final near =
        position.extentAfter <=
        math.max(
          RaftMessageTimeline.edgeLoadMinimum,
          position.viewportDimension * RaftMessageTimeline.prefetchViewports,
        );
    if (!near) {
      newerSpent = false;
      return;
    }
    if (newerSpent ||
        load == null ||
        !widget.hasNewer ||
        widget.loadingOlder ||
        widget.controller.pending != null) {
      return;
    }
    newerSpent = true;
    load();
  }

  bool onNotification(Notification notification) {
    if (notification is ScrollNotification && notification.depth != 0) {
      return false;
    }
    if (notification is ScrollStartNotification &&
        widget.cacheExtent == null &&
        widget.canPrepareNearbyRows != null) {
      nearbyPreparation.cancel();
      if (nearbyCache != 250) setState(() => nearbyCache = 250);
    } else if (notification is ScrollEndNotification &&
        widget.canPrepareNearbyRows != null) {
      prepareNearbyRows();
    }
    if (notification is UserScrollNotification) {
      userDirection = notification.direction;
    } else if (notification is ScrollUpdateNotification) {
      if ((notification.scrollDelta ?? 0) < 0 &&
          userDirection == ScrollDirection.forward) {
        userMovedOlder();
      } else {
        rearmOutsideTop();
        if ((notification.scrollDelta ?? 0) > 0 &&
            userDirection == ScrollDirection.reverse) {
          userMovedNewer();
        }
      }
    } else if (notification is OverscrollNotification) {
      if (notification.overscroll < 0 &&
          userDirection == ScrollDirection.forward) {
        userMovedOlder();
      }
      if (notification.overscroll > 0 &&
          userDirection == ScrollDirection.reverse) {
        userMovedNewer();
      }
    } else if (notification is ScrollMetricsNotification) {
      rearmOutsideTop();
    }
    return false;
  }

  _ThumbModel? thumb;

  @override
  double? beginThumbDrag() {
    final position = singlePosition;
    final messages = widget.messages;
    if (position == null || messages.isEmpty) return thumb = null;
    final n = messages.length;
    final estimate = widget.estimateRow ?? (_) => 96.0;
    final cum = Float64List(n + 1);
    for (var i = 0; i < n; i++) {
      cum[i + 1] = cum[i] + estimate(i);
    }
    final base =
        cum[widget.centerIndex.clamp(0, n)] -
        widget.controller.anchor * position.viewportDimension;
    final lo = base + position.minScrollExtent;
    final hi = base + position.maxScrollExtent;
    if (hi - lo < 1) return thumb = null;
    thumb = _ThumbModel(messages.first.id, cum, lo, hi);
    return ((base + position.pixels - lo) / (hi - lo)).clamp(0.0, 1.0);
  }

  @override
  void moveThumb(double fraction) {
    final model = thumb, position = singlePosition;
    if (model == null || position is! RaftTimelinePosition) return;
    final f = fraction.clamp(0.0, 1.0);
    final messages = widget.messages;
    var shift = 0;
    while (shift < messages.length && messages[shift].id != model.firstId) {
      shift++;
    }
    if (shift == messages.length) return;
    final rows = model.cum.length - 1;
    final pending = widget.controller.pending != null;
    final center = widget.centerIndex.clamp(0, messages.length) - shift;
    final extent = position.viewportDimension;
    final anchor = widget.controller.anchor;
    final current = !pending && center >= 0 && center <= rows
        ? model.cum[center] + position.pixels - anchor * extent
        : null;
    final top = f <= 0, bottom = f >= 1;
    if (top || bottom) {
      final real = top ? shift == 0 : shift + rows == messages.length;
      if (!real || pending) return;
      model.edge = top ? -1 : 1;
      final edge = top ? position.minScrollExtent : position.maxScrollExtent;
      if ((edge - position.pixels).abs() <= extent * 3 ||
          widget.onRecenter == null) {
        position.thumbTo(edge);
      } else {
        widget.onRecenter!(
          top ? 0 : messages.length - 1,
          top ? RaftTimelineAlignment.start : RaftTimelineAlignment.end,
        );
      }
      if (top) userMovedOlder();
      return;
    }
    if (model.edge != 0) {
      if (current == null) return;
      if (model.edge < 0) {
        model.lo = (current - f * model.hi) / (1 - f);
      } else {
        model.hi = model.lo + (current - model.lo) / f;
      }
      model.edge = 0;
    }
    final y = model.lo + f * (model.hi - model.lo);
    if (current != null) {
      final delta = y - current;
      if (delta.abs() <= extent * 3 || widget.onRecenter == null) {
        position.thumbTo(position.pixels + delta);
        return;
      }
    }
    var low = 0, high = rows - 1;
    while (low < high) {
      final mid = (low + high + 1) >> 1;
      if (model.cum[mid] <= y) {
        low = mid;
      } else {
        high = mid - 1;
      }
    }
    widget.onRecenter!(
      low + shift,
      RaftTimelineAlignment.row(leading: model.cum[low] - y),
    );
  }

  @override
  void endThumbDrag() {
    thumb = null;
    final position = singlePosition;
    if (position is RaftTimelinePosition) position.endThumb();
  }

  void _focusTimelineOnBlankTap() {
    if (!mounted || _timelineFocus.hasFocus) return;
    if (ModalRoute.of(context)?.isCurrent != true) return;
    _timelineFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    widget.controller.olderPending = widget.hasOlder;
    final messages = widget.messages;
    final center = widget.centerIndex.clamp(0, messages.length);
    if (!identical(listsOwner, widget) &&
        (listsOwner == null || TickerMode.valuesOf(context).enabled)) {
      final owner = listsOwner = widget;
      final estimate = widget.estimateRow;
      final extents = prepareExtents(messages, estimate);
      Widget row(BuildContext context, int index) {
        Widget buildRow(BuildContext context) {
          RaftMessageTimeline.debugRowBuilds++;
          return owner.rowBuilder(context, index);
        }

        final revision = owner.rowRevision;
        final child = revision == null
            ? buildRow(context)
            : TimelineReusableRow(
                message: messages[index],
                before: index == 0 ? null : messages[index - 1],
                after: index + 1 == messages.length
                    ? null
                    : messages[index + 1],
                revision: revision(index),
                builder: buildRow,
                retention: owner.retainRow?.call(index) == true
                    ? recentRows
                    : null,
              );
        final body = extents == null
            ? child
            : _TimelineExtentRecorder(
                onExtent: (height) => extents.update(index, height),
                child: child,
              );
        return KeyedSubtree(
          key: ValueKey<String>(messages[index].id),
          child: body,
        );
      }

      historyList = SliverList(
        key: ValueKey('timeline-history-${widget.epoch}'),
        delegate: _EstimatingChildDelegate(
          (context, i) => row(context, center - 1 - i),
          childCount: center,
          remainingExtent: extents == null
              ? null
              : (first) => extents.sum(0, center - first),
          findChildIndexCallback: (key) {
            if (key is! ValueKey<String>) return null;
            final index = owner.indexOfId(key.value);
            return index == null || index >= center ? null : center - 1 - index;
          },
        ),
      );
      final forwardKey = ValueKey('timeline-forward-${widget.epoch}');
      forwardList = SliverList(
        key: forwardKey,
        delegate: _EstimatingChildDelegate(
          (context, i) => row(context, center + i),
          childCount: messages.length - center,
          remainingExtent: extents == null
              ? null
              : (first) => extents.sum(center + first, messages.length),
          findChildIndexCallback: (key) {
            if (key is! ValueKey<String>) return null;
            final index = owner.indexOfId(key.value);
            return index == null || index < center ? null : index - center;
          },
        ),
      );
    }
    final forwardKey = ValueKey('timeline-forward-${widget.epoch}');
    final gutter = RaftThreadOutlineGutter.maybeOf(context);
    final slivers = widget.slivers(historyList!, forwardList!);
    final behavior = ScrollConfiguration.of(context);
    final scrollbar = switch (behavior.getPlatform(context)) {
      TargetPlatform.linux ||
      TargetPlatform.macOS ||
      TargetPlatform.windows => true,
      _ => false,
    };
    Widget list = Actions(
      actions: <Type, Action<Intent>>{ScrollIntent: _keyboardOlderScroll},
      child: NotificationListener<Notification>(
        onNotification: onNotification,
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          label: raftText(context, 'Messages'),
          child: _TimelineScrollView(
            controller: widget.controller,
            scrollBehavior: scrollbar
                ? behavior.copyWith(scrollbars: false)
                : null,
            center: forwardKey,
            anchor: widget.controller.anchor,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            semanticChildCount: messages.length,
            scrollCacheExtent: ScrollCacheExtent.pixels(
              widget.cacheExtent ?? nearbyCache,
            ),
            slivers: gutter == null
                ? slivers
                : [
                    for (final sliver in slivers)
                      SliverPadding(
                        key: sliver.key,
                        padding: gutter,
                        sliver: sliver,
                      ),
                  ],
          ),
        ),
      ),
    );
    if (scrollbar) {
      list = RaftTimelineScrollbar(
        controller: widget.controller,
        driver: this,
        endInset: gutter?.end ?? 0,
        child: list,
      );
    }
    final empty = widget.empty;
    if (empty == null || messages.isNotEmpty) return list;
    return Stack(
      children: [
        list,
        Positioned.fill(child: empty),
      ],
    );
  }

  TimelineExtentIndex? prepareExtents(
    List<chat.Message> messages,
    double Function(int)? estimate,
  ) {
    if (estimate == null) {
      extentRows = null;
      return extentIndex = null;
    }
    final previous = extentRows, index = extentIndex;
    final reuse =
        widget.extentRevision != null &&
        widget.extentRevision == extentRevision &&
        previous != null &&
        index != null;
    final change = reuse
        ? TimelineBoundaryChange.between(previous, messages)
        : null;
    if (change != null) {
      index!.prepend(change.before, estimate);
      index.append(
        change.after,
        (i) => estimate(messages.length - change.after + i),
      );
      extentRows = messages;
      return index;
    }
    final heights = Map<chat.Message, double>.identity();
    if (reuse) {
      for (var i = 0; i < previous.length; i++) {
        heights[previous[i]] = index.valueAt(i);
      }
    }
    extentRows = messages;
    extentRevision = widget.extentRevision;
    return extentIndex = TimelineExtentIndex(
      messages.length,
      (i) => heights[messages[i]] ?? estimate(i),
    );
  }
}

class _KeyboardOlderScrollAction extends ScrollAction {
  @override
  void invoke(ScrollIntent intent, [BuildContext? context]) {
    final current = context;
    if (current != null) {
      final scrollable = Scrollable.maybeOf(current);
      final position = scrollable?.position;
      final physics = scrollable?.resolvedPhysics;
      if (scrollable != null &&
          position is RaftTimelinePosition &&
          (physics == null || physics.shouldAcceptUserOffset(position)) &&
          ScrollAction.getDirectionalIncrement(scrollable, intent) < 0) {
        position.noteKeyboardTowardOlder();
        current
            .findAncestorStateOfType<_RaftMessageTimelineState>()
            ?.userMovedOlder();
      }
    }
    super.invoke(intent, context);
  }
}

sealed class RaftTimelineAlignment {
  const RaftTimelineAlignment();

  static const RaftTimelineAlignment end = _EndAlignment();

  static const RaftTimelineAlignment start = _StartAlignment();

  const factory RaftTimelineAlignment.row({
    RenderBox? Function()? find,
    double alignment,
    double? leading,
  }) = _RowAlignment;
}

class _EndAlignment extends RaftTimelineAlignment {
  const _EndAlignment();
}

class _StartAlignment extends RaftTimelineAlignment {
  const _StartAlignment();
}

class _RowAlignment extends RaftTimelineAlignment {
  const _RowAlignment({this.find, this.alignment = .5, this.leading});
  final RenderBox? Function()? find;
  final double alignment;
  final double? leading;
}

class RaftTimelineScrollController extends ScrollController {
  RaftTimelineScrollController({
    required this.bottomAnchored,
    RaftTimelineAlignment? initial = RaftTimelineAlignment.end,
    super.debugLabel,
  }) : _pending = initial,
       super(keepScrollOffset: false);

  final bool bottomAnchored;
  double get anchor => bottomAnchored ? 1 : 0;

  RaftTimelineAlignment? _pending;
  RaftTimelineAlignment? get pending => _pending;

  bool olderPending = false;

  void align(RaftTimelineAlignment alignment) {
    _pending = alignment;
    if (positions.length == 1) {
      final p = position as RaftTimelinePosition;
      p.followEnd = p.followStart = false;
      p.restart();
    }
  }

  void messageExpansionChanged(bool open, BuildContext row) =>
      open ? holdViewport(row) : keepVisible(row);

  void holdViewport(BuildContext row) {
    for (final p in positions) {
      (p as RaftTimelinePosition).followEnd = false;
    }
    final box = row.findRenderObject();
    final view = box is RenderBox && box.attached
        ? RenderAbstractViewport.maybeOf(box)
        : null;
    if (view is! RenderObject) return;
    final leading = MatrixUtils.transformPoint(
      (box as RenderBox).getTransformTo(view),
      Offset.zero,
    ).dy;
    _pending = RaftTimelineAlignment.row(
      find: () {
        final now = row.mounted ? row.findRenderObject() : null;
        return now is RenderBox ? now : null;
      },
      leading: leading,
    );
  }

  void keepVisible(BuildContext row) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final box = row.mounted ? row.findRenderObject() : null;
      if (box is! RenderBox || !box.attached || positions.length != 1) return;
      final viewport = RenderAbstractViewport.maybeOf(box);
      final p = position;
      if (viewport == null || !p.hasPixels || !p.hasViewportDimension) return;
      final top = viewport.getOffsetToReveal(box, 0).offset;
      final height = box.size.height;
      double? target;
      if (p.pixels - top >= height) {
        target = top;
      } else if (top - p.pixels >= p.viewportDimension) {
        target = viewport.getOffsetToReveal(box, 1).offset;
      }
      if (target == null || (target - p.pixels).abs() <= .5) return;
      for (final position in positions) {
        (position as RaftTimelinePosition).followEnd = false;
      }
      p.jumpTo(target);
    });
  }

  void followEnd() {
    for (final p in positions) {
      (p as RaftTimelinePosition).followEnd = true;
    }
  }

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => RaftTimelinePosition(
    owner: this,
    physics: physics,
    context: context,
    initialPixels: initialScrollOffset,
    keepScrollOffset: keepScrollOffset,
    oldPosition: oldPosition,
    debugLabel: debugLabel,
  );
}

class RaftTimelinePosition extends ScrollPositionWithSingleContext {
  RaftTimelinePosition({
    required this.owner,
    required super.physics,
    required super.context,
    super.initialPixels,
    super.keepScrollOffset,
    super.oldPosition,
    super.debugLabel,
  });

  final RaftTimelineScrollController owner;
  RaftTimelineRenderViewport? viewport;

  bool followEnd = false;

  bool followStart = false;
  int _rounds = 0;

  void _trackEnd() {
    if (owner._pending == null && hasContentDimensions) {
      followEnd = pixels >= maxScrollExtent - .5;
      followStart = !owner.olderPending && pixels <= minScrollExtent + .5;
    }
  }

  @override
  double setPixels(double newPixels) {
    final overscroll = super.setPixels(newPixels);
    _trackEnd();
    return overscroll;
  }

  @override
  void forcePixels(double value) {
    super.forcePixels(value);
    _trackEnd();
  }

  double _inRange(double value) => hasContentDimensions
      ? math.min(math.max(value, minScrollExtent), maxScrollExtent)
      : value;

  void restart() => super.jumpTo(0);

  @override
  void jumpTo(double value) => super.jumpTo(_inRange(value));

  @override
  Future<void> animateTo(
    double to, {
    required Duration duration,
    required Curve curve,
  }) => super.animateTo(_inRange(to), duration: duration, curve: curve);

  @override
  void goBallistic(double velocity) =>
      super.goBallistic(activity is DrivenScrollActivity ? 0 : velocity);

  void noteKeyboardTowardOlder() {
    updateUserScrollDirection(ScrollDirection.forward);
  }

  void thumbTo(double value) {
    final target = value.clamp(minScrollExtent, maxScrollExtent);
    if ((target - pixels).abs() < .01) return;
    if (activity is! _ThumbScrollActivity) {
      beginActivity(_ThumbScrollActivity(this));
    }
    updateUserScrollDirection(
      target < pixels ? ScrollDirection.forward : ScrollDirection.reverse,
    );
    setPixels(target);
  }

  void endThumb() {
    if (activity is _ThumbScrollActivity) goBallistic(0);
  }

  double? _rowTarget(_RowAlignment align, RaftTimelineRenderViewport view) =>
      view.measure(() {
        final box = align.find?.call() ?? view.centerLeadingRow();
        if (box == null || !box.attached || !box.hasSize) return null;
        final Object? host = RenderAbstractViewport.maybeOf(box);
        if (!identical(host, view)) return null;
        final top = MatrixUtils.transformPoint(
          box.getTransformTo(view),
          Offset.zero,
        ).dy;
        final want =
            align.leading ??
            (viewportDimension - box.size.height) * align.alignment;
        return pixels + top - want;
      });

  @override
  bool applyContentDimensions(double minScrollExtent, double maxScrollExtent) {
    var lo = minScrollExtent, hi = maxScrollExtent;
    var short = false;
    final view = viewport;
    if (view != null && view.attached && identical(view.offset, this)) {
      if (view.refreshSparseFill()) return false;
      final (reverse, forward) = view.contentExtents();
      final extent = viewportDimension, anchor = view.anchor;
      lo = extent * anchor - reverse;
      hi = forward - extent * (1 - anchor);
      if (lo > hi) {
        short = true;
        lo = hi = owner.bottomAnchored ? hi : lo;
      }
    }
    final pending = owner._pending;
    final dragging =
        activity is DragScrollActivity ||
        activity is _ThumbScrollActivity ||
        (activity is BallisticScrollActivity &&
            (pixels > hi + .5 || pixels < lo - .5));
    double? target;
    if (pending != null && view != null) {
      target = switch (pending) {
        _EndAlignment() => hi,
        _StartAlignment() => lo,
        final _RowAlignment row => _rowTarget(row, view),
      };
    } else if (followEnd && !dragging) {
      target = hi;
    } else if (followStart && !dragging) {
      target = lo;
    } else if (short && !dragging) {
      target = lo;
    }
    if (target != null) {
      final clamped = target.clamp(lo, hi);
      if ((clamped - pixels).abs() > .5 && _rounds < 12) {
        _rounds++;
        correctPixels(clamped);
        return false;
      }
    }
    _rounds = 0;
    if (pending != null && view != null) {
      owner._pending = null;
      followEnd = pending is _EndAlignment || (pixels - hi).abs() <= .5;
      followStart = !owner.olderPending && (pixels - lo).abs() <= .5;
    }
    return super.applyContentDimensions(lo, hi);
  }
}

class _TimelineScrollView extends CustomScrollView {
  const _TimelineScrollView({
    super.controller,
    super.center,
    super.anchor,
    super.keyboardDismissBehavior,
    super.semanticChildCount,
    super.scrollBehavior,
    super.scrollCacheExtent,
    super.slivers,
  });

  @override
  Widget buildViewport(
    BuildContext context,
    ViewportOffset offset,
    AxisDirection axisDirection,
    List<Widget> slivers,
  ) {
    final viewport = _TimelineViewport(
      axisDirection: axisDirection,
      offset: offset,
      slivers: slivers,
      center: center,
      anchor: anchor,
      scrollCacheExtent: scrollCacheExtent,
      paintOrder: paintOrder,
      clipBehavior: clipBehavior,
    );
    final state = context.findAncestorStateOfType<_RaftMessageTimelineState>();
    final focus = state?._timelineFocus;
    if (focus == null || state == null) return viewport;
    return RawGestureDetector(
      gestures: <Type, GestureRecognizerFactory>{
        _BlankTapRecognizer:
            GestureRecognizerFactoryWithHandlers<_BlankTapRecognizer>(
              () => _BlankTapRecognizer(),
              (_BlankTapRecognizer instance) {
                instance.onBlankTap = state._focusTimelineOnBlankTap;
              },
            ),
      },
      child: Focus(
        key: const ValueKey('timeline-focus'),
        focusNode: focus,
        skipTraversal: true,
        child: viewport,
      ),
    );
  }
}

class _BlankTapRecognizer extends OneSequenceGestureRecognizer {
  VoidCallback? onBlankTap;
  Offset? _down;
  bool _moved = false;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    if (event.buttons != kPrimaryButton) return;
    super.addAllowedPointer(event);
    _down = event.position;
    _moved = false;
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerMoveEvent) {
      final down = _down;
      if (!_moved &&
          down != null &&
          (event.position - down).distance > kTouchSlop) {
        _moved = true;
        resolve(GestureDisposition.rejected);
      }
      return;
    }
    if (event is PointerUpEvent) {
      return;
    }
    if (event is PointerCancelEvent) {
      resolve(GestureDisposition.rejected);
      stopTrackingPointer(event.pointer);
    }
  }

  @override
  void acceptGesture(int pointer) {
    if (!_moved) onBlankTap?.call();
    stopTrackingPointer(pointer);
  }

  @override
  void rejectGesture(int pointer) {
    stopTrackingPointer(pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {}

  @override
  String get debugDescription => 'timeline blank tap';
}

class _TimelineViewport extends Viewport {
  _TimelineViewport({
    super.axisDirection,
    super.anchor,
    required super.offset,
    super.center,
    super.scrollCacheExtent,
    super.paintOrder,
    super.clipBehavior,
    super.slivers,
  });

  @override
  RenderViewport createRenderObject(BuildContext context) =>
      RaftTimelineRenderViewport(
        axisDirection: axisDirection,
        crossAxisDirection:
            crossAxisDirection ??
            Viewport.getDefaultCrossAxisDirection(context, axisDirection),
        anchor: anchor,
        offset: offset,
        scrollCacheExtent: scrollCacheExtent,
        paintOrder: paintOrder,
        clipBehavior: clipBehavior,
      );
}

class RaftTimelineRenderViewport extends RenderViewport {
  RaftTimelineRenderViewport({
    super.axisDirection,
    required super.crossAxisDirection,
    required super.offset,
    super.anchor,
    super.scrollCacheExtent,
    super.paintOrder,
    super.clipBehavior,
  });

  @override
  void performLayout() {
    final position = offset;
    if (position is RaftTimelinePosition) position.viewport = this;
    super.performLayout();
  }

  @override
  RevealedOffset getOffsetToReveal(
    RenderObject target,
    double alignment, {
    Rect? rect,
    Axis? axis,
  }) {
    final revealed = super.getOffsetToReveal(
      target,
      alignment,
      rect: rect,
      axis: axis,
    );
    final shift =
        anchor * (this.axis == Axis.vertical ? size.height : size.width);
    if (shift == 0 || !revealed.offset.isFinite) return revealed;
    final delta = switch (axisDirection) {
      AxisDirection.down => Offset(0, -shift),
      AxisDirection.up => Offset(0, shift),
      AxisDirection.right => Offset(-shift, 0),
      AxisDirection.left => Offset(shift, 0),
    };
    return RevealedOffset(
      offset: revealed.offset + shift,
      rect: revealed.rect.shift(delta),
    );
  }

  T measure<T>(T Function() read) {
    late T result;
    invokeLayoutCallback<BoxConstraints>((_) => result = read());
    return result;
  }

  (double, double) contentExtents() {
    var reverse = 0.0, forward = 0.0, after = false;
    for (var child = firstChild; child != null; child = childAfter(child)) {
      if (identical(child, center)) after = true;
      final extent = child.geometry?.scrollExtent ?? 0;
      if (after) {
        forward += extent;
      } else {
        reverse += extent;
      }
    }
    return (reverse, forward);
  }

  RenderBox? centerLeadingRow() {
    final sliver = center;
    if (sliver is! RenderSliverMultiBoxAdaptor) return null;
    final first = sliver.firstChild;
    return first != null && sliver.indexOf(first) == 0 ? first : null;
  }

  bool refreshSparseFill() {
    for (var child = firstChild; child != null; child = childAfter(child)) {
      if (child is _RenderSparseFill && child.stale()) {
        final fill = child;
        invokeLayoutCallback<BoxConstraints>((_) => fill.markNeedsLayout());
        return true;
      }
    }
    return false;
  }
}

class RaftTimelineSparseFill extends SingleChildRenderObjectWidget {
  const RaftTimelineSparseFill({super.key, super.child});
  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSparseFill();
}

class _RenderSparseFill extends RenderSliverSingleBoxAdapter {
  double _others = 0;

  double _siblingExtents() {
    final view = parent;
    if (view is! RenderViewport) return 0;
    var total = 0.0;
    for (
      var child = view.firstChild;
      child != null;
      child = view.childAfter(child)
    ) {
      if (!identical(child, this)) total += child.geometry?.scrollExtent ?? 0;
    }
    return total;
  }

  bool stale() => (_siblingExtents() - _others).abs() > .5;

  @override
  void performLayout() {
    final c = constraints;
    _others = _siblingExtents();
    final spare = math.max(0.0, c.viewportMainAxisExtent - _others);
    var extent = spare;
    final box = child;
    if (box != null) {
      box.layout(c.asBoxConstraints(), parentUsesSize: true);
      final natural = c.axis == Axis.vertical
          ? box.size.height
          : box.size.width;
      extent = math.max(natural, spare);
      if (extent != natural) {
        box.layout(
          c.asBoxConstraints(minExtent: extent, maxExtent: extent),
          parentUsesSize: true,
        );
      }
    }
    final painted = calculatePaintOffset(c, from: 0, to: extent);
    geometry = SliverGeometry(
      scrollExtent: extent,
      paintExtent: painted,
      cacheExtent: calculateCacheOffset(c, from: 0, to: extent),
      maxPaintExtent: extent,
      hitTestExtent: painted,
      hasVisualOverflow: extent > c.remainingPaintExtent || c.scrollOffset > 0,
    );
    if (box != null) setChildParentData(box, c, geometry!);
  }
}

class _ThumbScrollActivity extends ScrollActivity {
  _ThumbScrollActivity(super.delegate);
  @override
  bool get shouldIgnorePointer => false;
  @override
  bool get isScrolling => true;
  @override
  double get velocity => 0;
}

class _ThumbModel {
  _ThumbModel(this.firstId, this.cum, this.lo, this.hi);

  final String firstId;

  final Float64List cum;

  double lo, hi;

  int edge = 0;
}

class _EstimatingChildDelegate extends SliverChildBuilderDelegate {
  _EstimatingChildDelegate(
    super.builder, {
    required int super.childCount,
    required this.remainingExtent,
    super.findChildIndexCallback,
  });
  final double Function(int firstUnbuiltIndex)? remainingExtent;

  @override
  double? estimateMaxScrollOffset(
    int firstIndex,
    int lastIndex,
    double leadingScrollOffset,
    double trailingScrollOffset,
  ) {
    final remaining = remainingExtent;
    if (remaining == null) return null;
    return trailingScrollOffset + remaining(lastIndex + 1);
  }
}

class _TimelineExtentRecorder extends SingleChildRenderObjectWidget {
  const _TimelineExtentRecorder({required this.onExtent, required super.child});
  final ValueChanged<double> onExtent;
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderTimelineExtentRecorder(onExtent);
  @override
  void updateRenderObject(
    BuildContext context,
    _RenderTimelineExtentRecorder renderObject,
  ) {
    renderObject.onExtent = onExtent;
    if (renderObject.hasSize) onExtent(renderObject.size.height);
  }
}

class _RenderTimelineExtentRecorder extends RenderProxyBox {
  _RenderTimelineExtentRecorder(this.onExtent);
  ValueChanged<double> onExtent;
  @override
  void performLayout() {
    super.performLayout();
    onExtent(size.height);
  }
}
