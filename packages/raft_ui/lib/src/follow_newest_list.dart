import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'localization.dart';
import 'timeline_bottom_button.dart';

const double raftFollowNewestEndSlack = 24;

class RaftFollowNewestList extends StatefulWidget {
  const RaftFollowNewestList({
    super.key,
    required this.rowKeys,
    required this.itemBuilder,
    this.newStepsLabel,
    this.padding = EdgeInsets.zero,
    this.semanticLabel,
  });

  final List<String> rowKeys;
  final Widget Function(BuildContext context, int index) itemBuilder;

  final String Function(int count)? newStepsLabel;
  final EdgeInsets padding;

  final String? semanticLabel;

  @override
  State<RaftFollowNewestList> createState() => RaftFollowNewestListState();
}

class RaftFollowNewestListState extends State<RaftFollowNewestList> {
  final ScrollController scroll = ScrollController();
  final Map<String, BuildContext> _rows = {};

  bool _following = true;
  ({String key, double offset})? _reading;
  String? _newestKey;
  bool _atEnd = true;
  int _newCount = 0;

  bool get atEnd => _atEnd;

  int get newCount => _newCount;

  @override
  void initState() {
    super.initState();
    _newestKey = widget.rowKeys.isEmpty ? null : widget.rowKeys.last;
    scroll.addListener(_onScroll);
    _pinToEnd();
  }

  @override
  void dispose() {
    scroll.removeListener(_onScroll);
    scroll.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(RaftFollowNewestList old) {
    super.didUpdateWidget(old);
    final keys = widget.rowKeys;
    final previousNewest = _newestKey;
    final newest = keys.isEmpty ? null : keys.last;
    _newestKey = newest;
    if (newest == null) {
      _following = true;
      _reading = null;
      _atEnd = true;
      _newCount = 0;
      return;
    }
    if (_following) {
      _pinToEnd();
      return;
    }
    if (_reading != null) _keepReading();
    if (previousNewest != null && previousNewest != newest) {
      var arrived = 0;
      for (var i = keys.length - 1; i >= 0 && keys[i] != previousNewest; i--) {
        arrived++;
      }
      if (arrived == keys.length) arrived = 1;
      _newCount += arrived;
    }
  }

  ({double offset, double extent})? _place(BuildContext? context) {
    RenderObject? node = context?.findRenderObject();
    while (node != null &&
        node.parentData is! SliverMultiBoxAdaptorParentData) {
      node = node.parent;
    }
    final data = node?.parentData;
    if (node is! RenderBox ||
        data is! SliverMultiBoxAdaptorParentData ||
        !node.hasSize) {
      return null;
    }
    final offset = data.layoutOffset;
    return offset == null ? null : (offset: offset, extent: node.size.height);
  }

  void _pinToEnd({int again = 2}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_following || !scroll.hasClients) return;
      final end = scroll.position.maxScrollExtent;
      if (scroll.offset != end) scroll.jumpTo(end);
      if (again > 0) _pinToEnd(again: again - 1);
    });
  }

  void _keepReading() {
    final reading = _reading;
    if (reading == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _following || !scroll.hasClients) return;
      final place = _place(_rows[reading.key]);
      if (place == null) return;
      final shift = place.offset - reading.offset;
      if (shift.abs() < 1) return;
      final position = scroll.position;
      scroll.jumpTo(
        (position.pixels + shift).clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        ),
      );
    });
  }

  void _onScroll() {
    if (!scroll.hasClients) return;
    final position = scroll.position;
    final end =
        position.maxScrollExtent - position.pixels <= raftFollowNewestEndSlack;
    _following = end;
    if (end) {
      _reading = null;
      if (!_atEnd || _newCount != 0) {
        setState(() {
          _atEnd = true;
          _newCount = 0;
        });
      }
      return;
    }
    if (_atEnd) setState(() => _atEnd = false);
    _reading = _readingRow();
  }

  ({String key, double offset})? _readingRow() {
    final pixels = scroll.position.pixels;
    final order = {
      for (var i = 0; i < widget.rowKeys.length; i++) widget.rowKeys[i]: i,
    };
    String? bestKey;
    var bestIndex = 1 << 30;
    var bestOffset = 0.0;
    for (final MapEntry(:key, value: context) in _rows.entries) {
      final index = order[key];
      final place = _place(context);
      if (index == null || place == null || index >= bestIndex) continue;
      if (place.offset + place.extent <= pixels) continue;
      bestKey = key;
      bestIndex = index;
      bestOffset = place.offset;
    }
    return bestKey == null ? null : (key: bestKey, offset: bestOffset);
  }

  void jumpToNewest() {
    setState(() {
      _following = true;
      _reading = null;
      _atEnd = true;
      _newCount = 0;
    });
    _pinToEnd();
  }

  @override
  Widget build(BuildContext context) {
    final keys = widget.rowKeys;
    final label = _newCount > 0 && widget.newStepsLabel != null
        ? widget.newStepsLabel!(_newCount)
        : raftText(context, 'Back to bottom');
    return Stack(
      children: [
        Positioned.fill(
          child: Semantics(
            container: true,
            label: widget.semanticLabel,
            child: ListView.builder(
              controller: scroll,
              padding: widget.padding,
              itemCount: keys.length,
              findChildIndexCallback: (key) {
                if (key is! ValueKey<String>) return null;
                final index = keys.indexOf(key.value);
                return index < 0 ? null : index;
              },
              itemBuilder: (context, index) => _RowAnchor(
                key: ValueKey(keys[index]),
                owner: this,
                rowKey: keys[index],
                child: widget.itemBuilder(context, index),
              ),
            ),
          ),
        ),
        if (!_atEnd)
          RaftTimelineBottomButton(label: label, onPressed: jumpToNewest),
      ],
    );
  }
}

class _RowAnchor extends StatefulWidget {
  const _RowAnchor({
    super.key,
    required this.owner,
    required this.rowKey,
    required this.child,
  });
  final RaftFollowNewestListState owner;
  final String rowKey;
  final Widget child;

  @override
  State<_RowAnchor> createState() => _RowAnchorState();
}

class _RowAnchorState extends State<_RowAnchor> {
  @override
  void initState() {
    super.initState();
    widget.owner._rows[widget.rowKey] = context;
  }

  @override
  void dispose() {
    if (widget.owner._rows[widget.rowKey] == context) {
      widget.owner._rows.remove(widget.rowKey);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
