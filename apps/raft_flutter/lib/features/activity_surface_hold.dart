// When the Activity list applies the moves ActivitySurfaceOrder holds: never
// under a finger or a scroll, only 500 ms after the reader's last touch or
// scroll, all at once. Above the reader the list keeps its place (the reading
// anchor and the "N new updates" pill of ResourceListUpdates); at the top the
// moved rows grow into place.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import 'activity_surface_order.dart';
import 'reading_anchor.dart';

class ActivitySurfaceHold extends StatefulWidget {
  const ActivitySurfaceHold({
    super.key,
    required this.order,
    required this.controller,
    required this.onFlush,
    required this.child,
  });

  final ActivitySurfaceOrder order;
  final ScrollController? controller;

  /// The held moves applied: the page builds its rows again.
  final VoidCallback onFlush;
  final Widget child;

  /// Quiet time after the last touch or scroll before moves apply.
  static const settle = Duration(milliseconds: 500);

  @override
  State<ActivitySurfaceHold> createState() => _ActivitySurfaceHoldState();
}

class _ActivitySurfaceHoldState extends State<ActivitySurfaceHold> {
  final _pointers = <int>{};
  bool _scrolling = false;
  Timer? _settle;
  bool _animates = true;

  @override
  void initState() {
    super.initState();
    _bind(widget.order);
  }

  @override
  void didUpdateWidget(covariant ActivitySurfaceHold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.order, widget.order)) {
      _release(oldWidget.order);
      _bind(widget.order);
      _sync();
    }
  }

  @override
  void dispose() {
    _settle?.cancel();
    _release(widget.order);
    super.dispose();
  }

  void _bind(ActivitySurfaceOrder order) {
    order
      ..holding = false
      ..arrivals = _arrivals;
  }

  /// The list stops holding [order]: its held moves apply now, so none waits
  /// for input on a list that is gone and lands later under the reader.
  void _release(ActivitySurfaceOrder order) {
    order.holding = false;
    if (order.arrivals == _arrivals) order.arrivals = () => false;
    order.flush();
  }

  /// Moved rows grow into place when the reader is at the top.
  bool _arrivals() {
    if (!mounted || !_animates) return false;
    final scroll = widget.controller;
    return scroll == null ||
        !scroll.hasClients ||
        scroll.positions.length != 1 ||
        raftNearTop(scroll.position);
  }

  void _sync() {
    widget.order.holding =
        _pointers.isNotEmpty || _scrolling || (_settle?.isActive ?? false);
  }

  void _active() {
    _settle?.cancel();
    if (_pointers.isEmpty && !_scrolling) {
      _settle = Timer(ActivitySurfaceHold.settle, _apply);
    }
    _sync();
  }

  void _apply() {
    _sync();
    if (!mounted || !widget.order.hasPending) return;
    widget.order.flush();
    widget.onFlush();
  }

  bool _scrolled(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;
    switch (notification) {
      case ScrollStartNotification():
        _scrolling = true;
      case ScrollEndNotification():
        _scrolling = false;
      default:
    }
    _active();
    return false;
  }

  @override
  Widget build(BuildContext context) {
    _animates = !MediaQuery.disableAnimationsOf(context);
    return Listener(
      onPointerDown: (event) {
        _pointers.add(event.pointer);
        _active();
      },
      onPointerUp: (event) {
        _pointers.remove(event.pointer);
        _active();
      },
      onPointerCancel: (event) {
        _pointers.remove(event.pointer);
        _active();
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: _scrolled,
        child: widget.child,
      ),
    );
  }
}

/// A row that moved to the top while the reader was there grows into place
/// once; every other row builds as is.
class ActivityRowArrival extends StatefulWidget {
  const ActivityRowArrival({
    super.key,
    required this.order,
    required this.rowKey,
    required this.child,
  });

  final ActivitySurfaceOrder order;
  final String? rowKey;
  final Widget child;

  @override
  State<ActivityRowArrival> createState() => _ActivityRowArrivalState();
}

class _ActivityRowArrivalState extends State<ActivityRowArrival>
    with SingleTickerProviderStateMixin {
  AnimationController? _arrival;
  CurvedAnimation? _curve;

  @override
  void initState() {
    super.initState();
    _take();
  }

  @override
  void didUpdateWidget(covariant ActivityRowArrival oldWidget) {
    super.didUpdateWidget(oldWidget);
    _take();
  }

  void _take() {
    final key = widget.rowKey;
    if (key == null || !widget.order.arriving.remove(key)) return;
    final arrival = _arrival ??= AnimationController(
      vsync: this,
      duration: RaftPrimitives.switchDuration,
    );
    _curve ??= CurvedAnimation(
      parent: arrival,
      curve: RaftPrimitives.switchCurve,
    );
    arrival.forward(from: 0);
  }

  @override
  void dispose() {
    _curve?.dispose();
    _arrival?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curve = _curve;
    if (curve == null) return widget.child;
    return SizeTransition(
      sizeFactor: curve,
      alignment: Alignment.topCenter,
      child: FadeTransition(opacity: curve, child: widget.child),
    );
  }
}
