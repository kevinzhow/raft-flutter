import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'message_touch_taps.dart' show raftMessageTapControl;

const raftTimeRevealDistance = 64.0;

const raftTimeRevealRubberBand = .55;

const raftTimeRevealMax = 88.0;

const raftTimeRevealSettle = Duration(milliseconds: 160);

const raftTimeRevealEdgeZone = 24.0;

const _touchSlop = 10.0, _claimDistance = 20.0, _dominance = 2.0;

double raftTimeRevealOffset(double pulled) {
  if (!(pulled > 0)) return 0;
  if (pulled <= raftTimeRevealDistance) return pulled;
  final band =
      raftTimeRevealDistance +
      (pulled - raftTimeRevealDistance) * raftTimeRevealRubberBand;
  return band < raftTimeRevealMax ? band : raftTimeRevealMax;
}

enum _Decision { undecided, claim, release }

_Decision _decide(double dx, double dy) {
  final adx = dx.abs(), ady = dy.abs();
  if (ady >= _touchSlop && adx <= _dominance * ady) return _Decision.release;
  if (adx < _claimDistance || adx <= _dominance * ady) {
    return _Decision.undecided;
  }
  return dx < 0 ? _Decision.claim : _Decision.release;
}

bool _excludedStart(Offset position, int viewId, RenderObject? root) {
  final result = HitTestResult();
  WidgetsBinding.instance.hitTestInView(result, position, viewId);
  for (final entry in result.path) {
    final target = entry.target;
    if (identical(target, root)) break;
    if (target is RenderMetaData &&
        identical(target.metaData, raftMessageTapControl)) {
      return true;
    }
    if (target is RenderEditable) return true;
    if (target is RenderSemanticsGestureHandler &&
        target.onHorizontalDragUpdate != null) {
      return true;
    }
    if (target is RenderViewportBase &&
        target.axis == Axis.horizontal &&
        target.offset is ScrollPosition) {
      final position = target.offset as ScrollPosition;
      if (position.hasContentDimensions && position.maxScrollExtent > 0) {
        return true;
      }
    }
  }
  return false;
}

class RaftTimeRevealScope extends InheritedWidget {
  const RaftTimeRevealScope({
    super.key,
    required this.offset,
    required super.child,
  });
  final ValueListenable<double> offset;

  static ValueListenable<double>? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RaftTimeRevealScope>()?.offset;

  @override
  bool updateShouldNotify(RaftTimeRevealScope oldWidget) =>
      oldWidget.offset != offset;
}

class RaftTimelineTimeReveal extends StatefulWidget {
  const RaftTimelineTimeReveal({super.key, required this.child, this.enabled});
  final Widget child;

  final bool Function()? enabled;

  @override
  State<RaftTimelineTimeReveal> createState() => _RaftTimelineTimeRevealState();
}

class _RaftTimelineTimeRevealState extends State<RaftTimelineTimeReveal>
    with SingleTickerProviderStateMixin {
  final offset = ValueNotifier<double>(0);
  late final settle = AnimationController(
    vsync: this,
    duration: raftTimeRevealSettle,
  )..addListener(_settled);
  double _settleFrom = 0;
  int? _pointer;
  Offset _start = Offset.zero;
  int _viewId = 0;
  var _decision = _Decision.release;
  int _pointers = 0;

  void _settled() {
    offset.value = _settleFrom * (1 - Curves.easeOut.transform(settle.value));
  }

  void _springBack() {
    if (offset.value == 0) return;
    _settleFrom = offset.value;
    settle.forward(from: 0);
  }

  void _end() {
    final claimed = _decision == _Decision.claim;
    _pointer = null;
    _decision = _Decision.release;
    if (claimed) _springBack();
  }

  void _down(PointerDownEvent event) {
    if (event.kind != PointerDeviceKind.touch) return;
    _pointers++;
    _end();
    if (_pointers != 1) return;
    final width = MediaQuery.sizeOf(context).width;
    final x = event.position.dx;
    if (x < raftTimeRevealEdgeZone || width - x < raftTimeRevealEdgeZone) {
      return;
    }
    settle.stop();
    offset.value = 0;
    _pointer = event.pointer;
    _start = event.position;
    _viewId = event.viewId;
    _decision = _Decision.undecided;
  }

  void _move(PointerMoveEvent event) {
    if (event.pointer != _pointer || _decision == _Decision.release) return;
    final delta = event.position - _start;
    if (_decision == _Decision.undecided) {
      _decision = _decide(delta.dx, delta.dy);
      if (_decision != _Decision.claim) return;
      if (MediaQuery.disableAnimationsOf(context) ||
          !(widget.enabled?.call() ?? true) ||
          _excludedStart(_start, _viewId, context.findRenderObject())) {
        _decision = _Decision.release;
        return;
      }
    }
    offset.value = raftTimeRevealOffset(_start.dx - event.position.dx);
  }

  void _up(PointerEvent event) {
    if (event.kind != PointerDeviceKind.touch) return;
    if (_pointers > 0) _pointers--;
    if (event.pointer == _pointer) _end();
  }

  @override
  void dispose() {
    settle.dispose();
    offset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: _down,
    onPointerMove: _move,
    onPointerUp: _up,
    onPointerCancel: _up,
    child: RaftTimeRevealScope(offset: offset, child: widget.child),
  );
}

class RaftTimeRevealRow extends StatelessWidget {
  const RaftTimeRevealRow({
    super.key,
    required this.time,
    required this.timeStyle,
    required this.timeTop,
    required this.child,
  });
  final String time;
  final TextStyle timeStyle;

  final double timeTop;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final offset = RaftTimeRevealScope.maybeOf(context);
    if (offset == null) return child;
    return ValueListenableBuilder<double>(
      valueListenable: offset,
      child: child,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(-value, 0),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              child!,
              if (value > 0)
                Positioned(
                  top: timeTop,
                  right: 0,
                  child: FractionalTranslation(
                    translation: const Offset(1, 0),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 20),
                      child: ExcludeSemantics(
                        child: Text(
                          time,
                          key: const ValueKey('timeline-reveal-time'),
                          maxLines: 1,
                          softWrap: false,
                          style: timeStyle,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
