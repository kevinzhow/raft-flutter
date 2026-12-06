import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/activity_row_window.dart';
import 'reading_anchor.dart';

/// Key of one Activity/Saved row inside its lazy list, so a row keeps its
/// element (and render box) when rows are inserted or moved above it.
class ResourceRowListKey extends ValueKey<String> {
  const ResourceRowListKey(super.value);
}

/// Web ThreadsInbox reading position and "N new updates" pill for a
/// top-anchored (newest-first) list.
///
/// Web keeps the reader's place through the browser's scroll anchoring and
/// counts updates that land above the reader while they are away from the top
/// (`isNearTopRef`: `scrollTop < 50`); reaching the top clears the count.
///
/// [observe] runs while the host builds the next rows, before they are laid
/// out: it captures a visible row that keeps its place so the next layout moves
/// the scroll position by the rows that landed above it (no displaced frame).
class ResourceListUpdates {
  final anchor = RaftReadingAnchorController();

  /// Rows that arrived or moved above the reader since they left the top.
  int count = 0;

  List<String?> _keys = const [];
  Object? _view;
  Map<String, int> _index = const {};
  List<Map<String, dynamic>>? _rows;
  Object? _rowsView;
  List<String?> _rowKeys = const [];

  /// Rebuild identities at the accepted-data boundary, not on layout changes.
  bool observeRows({
    required Object? view,
    required List<Map<String, dynamic>> rows,
    required String? Function(Map) keyOf,
    required bool indexedActivity,
    ScrollPosition? position,
  }) {
    final rowsView = (view, indexedActivity);
    if (indexedActivity && rows is IndexedActivityRows) {
      _rowKeys = rows.rowKeys;
    } else if (!identical(rows, _rows) || rowsView != _rowsView) {
      _rowKeys = [for (final row in rows) keyOf(row)];
    }
    _rows = rows;
    _rowsView = rowsView;
    return observe(view: view, keys: _rowKeys, position: position);
  }

  int? _indexOf(String key) => switch (_keys) {
    ResourceRowKeys keys => keys.uniqueIndexOf(key),
    _ => _index[key],
  };

  /// Item index of a keyed row for `findItemIndexCallback`.
  int? indexOf(Key key) =>
      key is ResourceRowListKey ? _indexOf(key.value) : null;

  /// The list key of the row with [rowKey], when it is unique in the list.
  Key? keyOf(String? rowKey) => rowKey != null && _indexOf(rowKey) != null
      ? ResourceRowListKey(rowKey)
      : null;

  /// Records the next rows of [view]. A different [view] (filter, query,
  /// section) starts over: its rows are not updates of the previous ones.
  /// Returns whether [count] changed.
  bool observe({
    required Object? view,
    required List<String?> keys,
    ScrollPosition? position,
  }) {
    if (view == _view &&
        (identical(keys, _keys) ||
            keys is! ResourceRowKeys && listEquals(keys, _keys))) {
      return false;
    }
    final previous = _keys, sameView = view == _view && previous.isNotEmpty;
    _keys = keys is ResourceRowKeys ? keys : List.unmodifiable(keys);
    _view = view;
    final index = <String, int>{}, repeated = <String>{};
    if (keys is! ResourceRowKeys) {
      for (var i = 0; i < keys.length; i++) {
        final key = keys[i];
        if (key == null) continue;
        if (index.containsKey(key)) repeated.add(key);
        index[key] = i;
      }
    }
    // A repeated key cannot identify one row; such rows follow their index.
    _index = {
      for (final entry in index.entries)
        if (!repeated.contains(entry.key)) entry.key: entry.value,
    };
    final before = count;
    if (!sameView) {
      count = 0;
      anchor.clear();
      return before != count;
    }
    if (position == null || !position.hasPixels) return false;
    // Rows now above the previous first row that is still listed: new rows
    // and rows moved to the top.
    final oldTop = previous.firstWhere(
      (key) => key != null && _indexOf(key) != null,
      orElse: () => null,
    );
    final above = <String>{
      if (oldTop != null)
        for (final key in keys.takeWhile((key) => key != oldTop)) ?key,
    };
    if (raftNearTop(position)) {
      // Web: a reader at the top sees the newest row (`scrollTop = 0`).
      if (above.isNotEmpty && position.pixels > position.minScrollExtent) {
        SchedulerBinding.instance.addPostFrameCallback((_) {
          if (position.hasPixels && raftNearTop(position)) {
            position.jumpTo(position.minScrollExtent);
          }
        });
      }
      return false;
    }
    // Hold a row the reader can see that kept its place, so the next layout
    // moves the scroll position by however much landed above it. The rows
    // before [above] are not the test: a row can land in the middle of the
    // list, and a row the reader was below can be removed.
    final unmoved = raftUnmovedRows(keys, {
      for (var i = 0; i < previous.length; i++) ?previous[i]: i,
    });
    final held = anchor.captureVisibleRow(
      position,
      (key) => _indexOf(key) != null && unmoved.contains(key),
    );
    // Count every row above the held one (with none held, above [oldTop])
    // that did not keep its place: a row can surface below [oldTop] and still
    // land above the reader.
    final readerAt = switch (held ?? oldTop) {
      final key? => _indexOf(key) ?? 0,
      null => 0,
    };
    for (final key in keys.take(readerAt)) {
      if (key != null && !unmoved.contains(key)) count++;
    }
    return before != count;
  }

  /// Reaching the top clears the count (Web `handleScroll`).
  bool scrolled(ScrollPosition position) {
    if (count == 0 || !position.hasPixels || !raftNearTop(position)) {
      return false;
    }
    count = 0;
    return true;
  }

  /// The reader asked to see the updates: the list returns to the top.
  void reveal(ScrollPosition position, {required bool animate}) {
    count = 0;
    anchor.clear();
    if (!position.hasPixels) return;
    if (animate) {
      position.animateTo(
        position.minScrollExtent,
        duration: RaftPrimitives.smoothScrollDuration,
        curve: RaftPrimitives.smoothScrollCurve,
      );
    } else {
      position.jumpTo(position.minScrollExtent);
    }
  }
}
