import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Keeps a visible row at the same screen position across one content change
/// (Web keeps the reader's place when messages arrive while scrolled up).
///
/// [capture] records a row's offset inside its lazy list before rows are
/// inserted. The next layout of [RaftReadingAnchor] reads the row's new offset
/// and moves the scroll position by the same amount within the same frame, so
/// no displaced frame is painted. Works in scroll space, for either direction.
class RaftReadingAnchorController {
  RenderBox? _row;

  /// The declared key of the held row, when it was captured by one: the row
  /// is found again by it at each layout ([_heldRow]).
  String? _rowKey;
  double? _offset;
  ScrollPosition? _position;
  int _layouts = 0;

  /// The mounted anchor box (set when it attaches).
  RenderBox? host;

  /// Mounted rows by their key in the list, each declared by its own
  /// [RaftAnchoredRow] as it joins the tree.
  final _declared = <String, RenderBox>{};

  bool get pending => _row != null;

  /// The list child the hold keeps in place. A row captured by its key is
  /// looked up by that key: its list item can be rebuilt under it (a card
  /// that moves on to the next row of a grid of cards lands in another item)
  /// and it is still the row the reader is reading from. Null when that row
  /// is not laid out in its list.
  RenderBox? _heldRow() {
    final key = _rowKey;
    if (key == null) return _row;
    final declared = _declared[key];
    if (declared == null || !declared.attached) return null;
    return listChildOf(declared);
  }

  static double? scrollOffsetOf(RenderBox row) {
    final data = row.parentData;
    final sliver = row.parent;
    if (data is! SliverMultiBoxAdaptorParentData ||
        sliver is! RenderSliverMultiBoxAdaptor) {
      return null;
    }
    final offset = data.layoutOffset;
    if (offset == null) return null;
    return offset + sliver.constraints.precedingScrollExtent;
  }

  /// The box a lazy list laid out, starting from one that declared itself.
  ///
  /// A reorderable list wraps each item in a [Transform], so the declaring box
  /// is not always its sliver's own child. Null when the row is not in a lazy
  /// list's live children: a kept-alive row (one holding a focused field, say)
  /// stays adopted by its sliver with a stale layout offset.
  static RenderBox? listChildOf(RenderBox declared) {
    for (RenderObject? box = declared; box is RenderBox; box = box.parent) {
      final data = box.parentData;
      final sliver = box.parent;
      if (data is! SliverMultiBoxAdaptorParentData ||
          sliver is! RenderSliverMultiBoxAdaptor) {
        continue;
      }
      final listed =
          data.previousSibling != null || identical(sliver.firstChild, box);
      return listed ? box : null;
    }
    return null;
  }

  /// Holds the topmost visible row [holdable] accepts, preferring one wholly
  /// in view, so the next layout keeps that row where the reader sees it.
  ///
  /// Rows declare themselves, so this needs to know nothing about how the list
  /// builds them: how many lazy slivers it has, whether they carry separators,
  /// or where a row sits inside its own sliver.
  ///
  /// Several rows can share one list item (the cards of one row of a grid);
  /// [order] then picks the first of them in the list's own order, the one a
  /// reader reads from, as a browser's scroll anchoring picks the first.
  ///
  /// Returns the key of the row held, or null when none was.
  String? captureVisibleRow(
    ScrollPosition position,
    bool Function(String rowKey) holdable, {
    int Function(String rowKey)? order,
  }) {
    final anchor = host;
    if (anchor == null || !anchor.attached || !position.hasViewportDimension) {
      return null;
    }
    final low = position.pixels,
        high = position.pixels + position.viewportDimension;
    RenderBox? whole, partial;
    String? wholeKey, partialKey;
    var wholeAt = double.infinity, partialAt = double.infinity;
    // Whether [rowKey], at [offset], comes before the row held at [at].
    bool before(String rowKey, double offset, double at, String? held) =>
        offset < at ||
        offset == at &&
            held != null &&
            order != null &&
            order(rowKey) < order(held);
    for (final MapEntry(key: rowKey, value: declared) in _declared.entries) {
      if (!declared.attached || !holdable(rowKey)) continue;
      final row = listChildOf(declared);
      if (row == null || !row.hasSize) continue;
      final offset = scrollOffsetOf(row);
      if (offset == null) continue;
      final end = offset + row.size.height;
      if (end <= low || offset >= high) continue;
      if (offset >= low && end <= high) {
        if (!before(rowKey, offset, wholeAt, wholeKey)) continue;
        whole = row;
        wholeKey = rowKey;
        wholeAt = offset;
      } else if (before(rowKey, offset, partialAt, partialKey)) {
        partial = row;
        partialKey = rowKey;
        partialAt = offset;
      }
    }
    final row = whole ?? partial;
    if (row == null) return null;
    final rowKey = whole != null ? wholeKey : partialKey;
    capture(row, position, rowKey: rowKey);
    return rowKey;
  }

  void _declare(String rowKey, RenderBox row) => _declared[rowKey] = row;

  void _forget(String rowKey, RenderBox row) {
    if (identical(_declared[rowKey], row)) _declared.remove(rowKey);
  }

  void capture(RenderBox row, ScrollPosition position, {String? rowKey}) {
    final offset = scrollOffsetOf(row);
    if (offset == null) return;
    _row = row;
    _rowKey = rowKey;
    // The row stays put while (its offset in the list - scroll pixels) holds.
    _offset = offset - position.pixels;
    _position = position;
    _layouts = 0;
    // The scroll view is a relayout boundary; make the next frame lay out the
    // anchor box too so the correction runs before anything is painted.
    host?.markNeedsLayout();
  }

  void clear() {
    _row = null;
    _rowKey = null;
    _offset = null;
    _position = null;
  }
}

/// A scroll controller whose positions keep a captured [RaftReadingAnchor]
/// row in place inside the viewport's own layout: the correction is applied
/// in [ScrollPosition.applyContentDimensions] and the viewport lays out again
/// in the same pass, so estimated-then-real extents never show a displaced
/// frame.
class RaftAnchoredScrollController extends ScrollController {
  RaftAnchoredScrollController(
    this.anchor, {
    super.initialScrollOffset,
    super.debugLabel,
  });
  final RaftReadingAnchorController anchor;

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _AnchoredScrollPosition(
    anchor: anchor,
    physics: physics,
    context: context,
    initialPixels: initialScrollOffset,
    keepScrollOffset: keepScrollOffset,
    oldPosition: oldPosition,
    debugLabel: debugLabel,
  );
}

class _AnchoredScrollPosition extends ScrollPositionWithSingleContext {
  _AnchoredScrollPosition({
    required this.anchor,
    required super.physics,
    required super.context,
    super.initialPixels,
    super.keepScrollOffset,
    super.oldPosition,
    super.debugLabel,
  });
  final RaftReadingAnchorController anchor;
  int _rounds = 0;

  /// Any real scroll (drag, fling, animation via [setPixels]; jumps via
  /// [forcePixels]) ends the hold; only [correctPixels] keeps it.
  @override
  double setPixels(double newPixels) {
    final before = pixels;
    final overscroll = super.setPixels(newPixels);
    // A drag or fling keeps the hold: the held row moves with the user's
    // scroll, so its gap follows the applied delta and only content shifts
    // (rows inserted before it) are corrected. Programmatic jumps
    // ([forcePixels]) end it.
    final applied = pixels - before;
    if (applied != 0 &&
        identical(anchor._position, this) &&
        anchor._offset != null) {
      anchor._offset = anchor._offset! - applied;
    }
    return overscroll;
  }

  @override
  void forcePixels(double value) {
    if (value != pixels && identical(anchor._position, this)) anchor.clear();
    super.forcePixels(value);
  }

  @override
  bool applyContentDimensions(double minScrollExtent, double maxScrollExtent) {
    final row = anchor._heldRow(), gap = anchor._offset;
    if (row != null &&
        gap != null &&
        identical(anchor._position, this) &&
        row.attached &&
        hasPixels &&
        _rounds < 4) {
      final offset = RaftReadingAnchorController.scrollOffsetOf(row);
      if (offset != null) {
        final delta = (offset - pixels) - gap;
        // The user's elastic overscroll is already included in gap. Correct
        // only a content shift; clamping an unchanged gap snaps the bounce
        // to its edge. A real shift must preserve an existing overscroll too.
        if (delta.abs() >= .5) {
          final target = hasContentDimensions && outOfRange
              ? pixels + delta
              : (pixels + delta).clamp(minScrollExtent, maxScrollExtent);
          if ((target - pixels).abs() >= .5) {
            _rounds++;
            correctPixels(target);
            return false; // The viewport lays out again in this pass.
          }
        }
      }
    }
    _rounds = 0;
    return super.applyContentDimensions(minScrollExtent, maxScrollExtent);
  }
}

/// A list row that declares its own key to [controller] as it joins the tree,
/// so [RaftReadingAnchorController.captureVisibleRow] can find the reader's
/// row without reverse-engineering it from a child's index inside its sliver.
///
/// Wrap each row of a list that has a [RaftReadingAnchor] above its viewport.
class RaftAnchoredRow extends SingleChildRenderObjectWidget {
  const RaftAnchoredRow({
    super.key,
    required this.controller,
    required this.rowKey,
    required super.child,
  });
  final RaftReadingAnchorController controller;

  /// This row's key in the list's own terms, as the list reports its keys.
  final String rowKey;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderAnchoredRow(controller, rowKey);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderAnchoredRow).declare(controller, rowKey);
  }
}

class _RenderAnchoredRow extends RenderProxyBox {
  _RenderAnchoredRow(this._controller, this._rowKey);
  RaftReadingAnchorController _controller;
  String _rowKey;

  void declare(RaftReadingAnchorController controller, String rowKey) {
    if (identical(controller, _controller) && rowKey == _rowKey) return;
    if (attached) _controller._forget(_rowKey, this);
    _controller = controller;
    _rowKey = rowKey;
    if (attached) _controller._declare(_rowKey, this);
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _controller._declare(_rowKey, this);
  }

  @override
  void detach() {
    _controller._forget(_rowKey, this);
    super.detach();
  }
}

/// How near the top of a list counts as being at its top.
///
/// Web `isNearTopRef.current = target.scrollTop < 50`.
const raftNearTopExtent = 50.0;

/// Whether the reader is at the top of the list, where what arrives belongs in
/// front of them rather than above their place.
bool raftNearTop(ScrollPosition position) =>
    position.hasContentDimensions &&
    position.pixels - position.minScrollExtent < raftNearTopExtent;

/// The rows of [keys] that kept their order since [places] recorded where each
/// row was, so holding one of them cannot follow a row that itself moved.
///
/// These are the rows of the longest run whose previous places only go
/// forwards (the longest increasing subsequence, as list diffing uses it): a
/// row that arrived has no previous place, and a row that was promoted breaks
/// the run, so neither can be held. A row removed above the reader leaves the
/// run whole, which is what lets their own row be held across a removal.
///
/// Reading the rows before the previous first row instead cannot do this job:
/// a row that never moves (a pinned conversation, or any section above the one
/// that changed) leaves nothing before it, and a change in the middle of the
/// list is not in front of it at all.
Set<String> raftUnmovedRows(Iterable<String?> keys, Map<String, int> places) {
  final names = <String>[], at = <int>[];
  for (final key in keys) {
    final place = key == null ? null : places[key];
    if (key != null && place != null) {
      names.add(key);
      at.add(place);
    }
  }
  // Patience sorting: tails[l] is the candidate ending the shortest run of
  // length l + 1, and back[i] the candidate before i in its own run.
  final tails = <int>[], back = List<int>.filled(names.length, -1);
  for (var i = 0; i < at.length; i++) {
    var low = 0, high = tails.length;
    while (low < high) {
      final mid = (low + high) >> 1;
      if (at[tails[mid]] < at[i]) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    if (low > 0) back[i] = tails[low - 1];
    if (low == tails.length) {
      tails.add(i);
    } else {
      tails[low] = i;
    }
  }
  final unmoved = <String>{};
  for (var i = tails.isEmpty ? -1 : tails.last; i >= 0; i = back[i]) {
    unmoved.add(names[i]);
  }
  return unmoved;
}

/// Keeps a reader's row in place in a keyed list whose contents change under
/// them, for a list that needs nothing else from its updates.
///
/// The list reports its rows' keys as it builds them ([observe]), wraps each
/// row in a [RaftAnchoredRow] and puts a [RaftReadingAnchor] above its
/// viewport. Rows that arrive above the reader's own row are then compensated
/// by the next layout, within the same frame.
class RaftListAnchor {
  /// [controller] when the list's scroller already made one, so the two are
  /// the anchored pair; otherwise its own.
  RaftListAnchor([RaftReadingAnchorController? controller])
    : controller = controller ?? RaftReadingAnchorController();

  final RaftReadingAnchorController controller;

  List<String> _keys = const [];
  List<Object?> _rowStates = const [];
  Object? _view;

  /// Records the next [keys] of [view] while the list builds them, before they
  /// are laid out. A different [view] (another workspace, filter or section)
  /// starts over: its rows are not updates of the previous ones.
  ///
  /// [rowStates] is what a row shows that can change its height in place (a
  /// card's ended label), compared by value: a row above the reader that grows
  /// moves them as much as one that arrives.
  ///
  /// Called on every build of the list, so an unchanged list costs a compare:
  /// a rebuild that moves no row (a hover, a read mark) is not an update.
  /// [keys] is held until the next call, so the list must not change it after
  /// handing it over.
  void observe({
    required Object? view,
    required List<String> keys,
    List<Object?> rowStates = const [],
    ScrollPosition? position,
  }) {
    if (view == _view &&
        listEquals(keys, _keys) &&
        listEquals(rowStates, _rowStates)) {
      return;
    }
    final previous = _keys, sameView = view == _view && previous.isNotEmpty;
    _keys = keys;
    _rowStates = rowStates;
    _view = view;
    if (!sameView) {
      controller.clear();
      return;
    }
    if (position == null || !position.hasPixels) return;
    if (raftNearTop(position)) {
      // A hold from before the reader came back up would carry them off it.
      controller.clear();
      // A reader at the top is watching the newest end, so what arrives there
      // is theirs to see: holding the row they are level with would push the
      // arrival off the top. A new first row is worth the small jump up to it.
      if (keys.isNotEmpty &&
          keys.first != previous.first &&
          position.pixels > position.minScrollExtent) {
        SchedulerBinding.instance.addPostFrameCallback((_) {
          if (position.hasPixels && raftNearTop(position)) {
            position.jumpTo(position.minScrollExtent);
          }
        });
      }
      return;
    }
    // Hold the topmost visible row that kept its place, so the next layout
    // moves the scroll position by however much landed above it.
    final unmoved = raftUnmovedRows(keys, {
      for (var i = 0; i < previous.length; i++) previous[i]: i,
    });
    final places = {for (var i = 0; i < keys.length; i++) keys[i]: i};
    controller.captureVisibleRow(
      position,
      unmoved.contains,
      order: (key) => places[key] ?? keys.length,
    );
  }
}

/// A list's own anchored scroller and [RaftListAnchor], kept across rebuilds.
///
/// [builder] builds the list on `controller`; it reports its rows to
/// `anchor` ([RaftListAnchor.observe]) and wraps each in a [RaftAnchoredRow].
class RaftAnchoredScroller extends StatefulWidget {
  const RaftAnchoredScroller({super.key, required this.builder});

  final Widget Function(
    BuildContext context,
    ScrollController controller,
    RaftListAnchor anchor,
  )
  builder;

  @override
  State<RaftAnchoredScroller> createState() => _RaftAnchoredScrollerState();
}

class _RaftAnchoredScrollerState extends State<RaftAnchoredScroller> {
  final anchor = RaftListAnchor();
  late final controller = RaftAnchoredScrollController(anchor.controller);

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RaftReadingAnchor(
    controller: anchor.controller,
    child: widget.builder(context, controller, anchor),
  );
}

class RaftReadingAnchor extends SingleChildRenderObjectWidget {
  const RaftReadingAnchor({
    super.key,
    required this.controller,
    required super.child,
  });
  final RaftReadingAnchorController controller;
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderReadingAnchor(controller);
  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    final anchor = renderObject as _RenderReadingAnchor,
        old = anchor.controller;
    anchor.controller = controller;
    // A list that swapped controllers leaves the old one holding this box as
    // its host, and it would mark a box that is no longer its own for layout.
    if (!identical(old, controller) && identical(old.host, anchor)) {
      old.host = null;
    }
    if (anchor.attached) controller.host = anchor;
  }
}

class _RenderReadingAnchor extends RenderProxyBox {
  _RenderReadingAnchor(this.controller);
  RaftReadingAnchorController controller;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    controller.host = this;
  }

  @override
  void detach() {
    if (identical(controller.host, this)) controller.host = null;
    super.detach();
  }

  @override
  void performLayout() {
    super.performLayout();
    final c = controller, hold = c._row, before = c._offset;
    final position = c._position;
    if (hold == null || before == null || position == null) return;
    final row = c._heldRow();
    if (row == null ||
        !row.attached ||
        !position.hasPixels ||
        ++c._layouts > 8) {
      c.clear();
      return;
    }
    // Anchored positions correct inside the viewport's own layout; this box
    // only counts frames. Plain controllers fall back to correcting here,
    // which can leave a late extent change for the next frame.
    for (
      var round = 0;
      round < 3 && position is! _AnchoredScrollPosition;
      round++
    ) {
      final offset = RaftReadingAnchorController.scrollOffsetOf(row);
      if (offset == null) break;
      final delta = (offset - position.pixels) - before;
      if (delta.abs() < .5) break;
      position.correctBy(delta);
      final viewport = RenderAbstractViewport.maybeOf(row);
      if (viewport is RenderObject) {
        invokeLayoutCallback<BoxConstraints>((_) {
          (viewport as RenderObject).markNeedsLayout();
        });
      }
      super.performLayout();
    }
    // Rows below the anchor can settle their height a frame later (grouping,
    // measured content). Keep checking for a few frames, then release.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (identical(c._row, hold) && attached) markNeedsLayout();
    });
  }
}
