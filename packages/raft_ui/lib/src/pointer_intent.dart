import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

abstract final class RaftPointerIntent {
  static bool _installed = false;
  static int _moves = 0, _scrolledAtMove = -1;
  static final List<VoidCallback> _signals = [];

  static void install() {
    if (_installed) return;
    _installed = true;
    GestureBinding.instance.pointerRouter.addGlobalRoute((event) {
      if (event is PointerHoverEvent && event.delta != Offset.zero) {
        _moves++;
      } else if (event is PointerScrollEvent ||
          (event is PointerPanZoomUpdateEvent &&
              event.panDelta != Offset.zero)) {
        scrolled();
        for (final signal in List.of(_signals)) {
          signal();
        }
      }
    });
  }

  static void listenScroll(VoidCallback signal) {
    if (!_signals.contains(signal)) _signals.add(signal);
  }

  static void unlistenScroll(VoidCallback signal) => _signals.remove(signal);

  static void scrolled() => requireMovement();

  static void requireMovement() => _scrolledAtMove = _moves;

  static bool get movedSinceScroll => _moves != _scrolledAtMove;
}

class RaftScrollWatch {
  RaftScrollWatch(this.onScroll);
  final VoidCallback onScroll;
  final Set<ScrollPosition> _positions = {};

  void sync(BuildContext context) {
    final next = <ScrollPosition>{};
    context.visitAncestorElements((element) {
      if (element is StatefulElement && element.state is ScrollableState) {
        next.add((element.state as ScrollableState).position);
      }
      return true;
    });
    for (final gone in _positions.difference(next)) {
      gone.removeListener(onScroll);
    }
    for (final added in next.difference(_positions)) {
      added.addListener(onScroll);
    }
    _positions
      ..clear()
      ..addAll(next);
  }

  void dispose() {
    for (final position in _positions) {
      position.removeListener(onScroll);
    }
    _positions.clear();
  }
}
