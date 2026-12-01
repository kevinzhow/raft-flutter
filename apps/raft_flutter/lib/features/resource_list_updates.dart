import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/activity_row_window.dart';
import 'reading_anchor.dart';

class ResourceRowListKey extends ValueKey<String> {
  const ResourceRowListKey(super.value);
}

class ResourceListUpdates {
  static const nearTopExtent = 50.0;

  final anchor = RaftReadingAnchorController();

  int count = 0;

  List<String?> _keys = const [];
  Object? _view;
  Map<String, int> _index = const {};
  List<Map<String, dynamic>>? _rows;
  Object? _rowsView;
  List<String?> _rowKeys = const [];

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

  int? indexOf(Key key) =>
      key is ResourceRowListKey ? _indexOf(key.value) : null;

  Key? keyOf(String? rowKey) => rowKey != null && _indexOf(rowKey) != null
      ? ResourceRowListKey(rowKey)
      : null;

  static bool nearTop(ScrollPosition position) =>
      position.pixels - position.minScrollExtent < nearTopExtent;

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
    final oldTop = previous.firstWhere(
      (key) => key != null && _indexOf(key) != null,
      orElse: () => null,
    );
    final above = <String>{
      if (oldTop != null)
        for (final key in keys.takeWhile((key) => key != oldTop)) ?key,
    };
    if (nearTop(position)) {
      if (above.isNotEmpty && position.pixels > position.minScrollExtent) {
        SchedulerBinding.instance.addPostFrameCallback((_) {
          if (position.hasPixels && nearTop(position)) {
            position.jumpTo(position.minScrollExtent);
          }
        });
      }
      return false;
    }
    count += above.length;
    _capture(position, previous, above);
    return before != count;
  }

  bool scrolled(ScrollPosition position) {
    if (count == 0 || !position.hasPixels || !nearTop(position)) return false;
    count = 0;
    return true;
  }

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

  void _capture(
    ScrollPosition position,
    List<String?> previous,
    Set<String> above,
  ) {
    final host = anchor.host;
    if (host == null || !host.attached) return;
    RenderSliverMultiBoxAdaptor? list;
    void visit(RenderObject node) {
      if (list == null && node is RenderSliverMultiBoxAdaptor) {
        list = node;
        return;
      }
      node.visitChildren(visit);
    }

    host.visitChildren(visit);
    final sliver = list;
    if (sliver == null) return;
    final low = position.pixels,
        high = position.pixels + position.viewportDimension;
    RenderBox? partial;
    for (
      var child = sliver.firstChild;
      child != null;
      child = sliver.childAfter(child)
    ) {
      final childIndex = sliver.indexOf(child);
      if (!child.hasSize || childIndex.isOdd) continue;
      final itemIndex = childIndex ~/ 2;
      if (itemIndex >= previous.length) continue;
      final key = previous[itemIndex];
      if (key == null || _indexOf(key) == null || above.contains(key)) {
        continue;
      }
      final offset = RaftReadingAnchorController.scrollOffsetOf(child);
      if (offset == null) continue;
      final end = offset + child.size.height;
      if (end <= low || offset >= high) continue;
      if (offset >= low && end <= high) {
        anchor.capture(child, position);
        return;
      }
      partial ??= child;
    }
    if (partial != null) anchor.capture(partial, position);
  }
}
