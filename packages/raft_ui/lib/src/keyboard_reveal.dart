import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

const double _revealMargin = 16;

class _RevealScope extends InheritedWidget {
  const _RevealScope({required this.state, required super.child});
  final _RaftKeyboardScrollViewState state;

  @override
  bool updateShouldNotify(_RevealScope old) => state != old.state;
}

class RaftPrimaryAction extends StatefulWidget {
  const RaftPrimaryAction({super.key, required this.child});
  final Widget child;

  @override
  State<RaftPrimaryAction> createState() => _RaftPrimaryActionState();
}

class _RaftPrimaryActionState extends State<RaftPrimaryAction> {
  _RaftKeyboardScrollViewState? _scope;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = context
        .dependOnInheritedWidgetOfExactType<_RevealScope>()
        ?.state;
    if (next == _scope) return;
    _scope?._actions.remove(context);
    _scope = next;
    _scope?._actions.add(context);
  }

  @override
  void dispose() {
    _scope?._actions.remove(context);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class RaftKeyboardScrollView extends StatefulWidget {
  const RaftKeyboardScrollView({super.key, required this.child, this.padding});
  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  State<RaftKeyboardScrollView> createState() => _RaftKeyboardScrollViewState();
}

class _RaftKeyboardScrollViewState extends State<RaftKeyboardScrollView>
    with WidgetsBindingObserver {
  final controller = ScrollController();
  final Set<BuildContext> _actions = {};
  double _inset = 0;
  Size _size = Size.zero;
  bool _scheduled = false, _animate = false;
  Timer? _settle;

  double _keyboard() {
    final view = View.of(context);
    return view.viewInsets.bottom / view.devicePixelRatio;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    FocusManager.instance.addListener(_focusChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _inset = _keyboard();
    _size = MediaQuery.sizeOf(context);
  }

  @override
  void didChangeMetrics() {
    if (!mounted) return;
    final inset = _keyboard();
    final size = MediaQuery.sizeOf(context);
    final moved = inset != _inset || size != _size;
    final opening = inset > _inset;
    _inset = inset;
    _size = size;
    if (moved && inset > 0) _schedule(animate: false, settle: !opening);
  }

  @override
  void dispose() {
    _settle?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    FocusManager.instance.removeListener(_focusChanged);
    controller.dispose();
    super.dispose();
  }

  void _focusChanged() {
    if (_inset > 0) _schedule(animate: true, settle: true);
  }

  void _schedule({required bool animate, required bool settle}) {
    _animate = animate;
    if (!_scheduled) {
      _scheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scheduled = false;
        _reveal(_animate);
      });
    }
    _settle?.cancel();
    _settle = Timer(const Duration(milliseconds: 180), () {
      if (mounted) _reveal(true);
    });
  }

  void _reveal(bool animate) {
    if (!mounted || !controller.hasClients || _keyboard() <= 0) return;
    final position = controller.position;
    if (!position.hasPixels || !position.hasContentDimensions) return;
    final focusContext = FocusManager.instance.primaryFocus?.context;
    if (focusContext == null ||
        !focusContext.mounted ||
        focusContext.findAncestorStateOfType<EditableTextState>() == null) {
      return;
    }
    final field = focusContext.findRenderObject();
    if (field is! RenderBox || !field.attached || !field.hasSize) return;
    final viewport = RenderAbstractViewport.maybeOf(field);
    if (viewport == null ||
        Scrollable.maybeOf(focusContext)?.position != position) {
      return;
    }

    double top(RenderBox box, EdgeInsets margin) => viewport
        .getOffsetToReveal(
          box,
          0,
          rect: margin.inflateRect(Offset.zero & box.size),
        )
        .offset;
    double bottom(RenderBox box, EdgeInsets margin) => viewport
        .getOffsetToReveal(
          box,
          1,
          rect: margin.inflateRect(Offset.zero & box.size),
        )
        .offset;

    const fieldMargin = EdgeInsets.symmetric(vertical: _revealMargin);
    var low = bottom(field, fieldMargin);
    final high = top(field, fieldMargin);

    RenderBox? action;
    var actionTop = double.infinity;
    for (final c in _actions) {
      if (!c.mounted) continue;
      final box = c.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) continue;
      if (RenderAbstractViewport.maybeOf(box) != viewport) continue;
      final t = top(box, EdgeInsets.zero);
      if (t >= high - 1 && t < actionTop) {
        actionTop = t;
        action = box;
      }
    }
    if (action != null) {
      final both = math.max(
        low,
        bottom(action, const EdgeInsets.only(bottom: _revealMargin / 2)),
      );
      if (both <= high) {
        low = both; // field and action fit together
      } else {
        low = high;
      }
    }

    if (low > high) low = high; // a field taller than the viewport
    final target = position.pixels
        .clamp(low, high)
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    if ((target - position.pixels).abs() < .5) return;
    if (animate) {
      unawaited(
        position.animateTo(
          target,
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
        ),
      );
    } else {
      position.jumpTo(target);
    }
  }

  @override
  Widget build(BuildContext context) => _RevealScope(
    state: this,
    child: SingleChildScrollView(
      controller: controller,
      padding: widget.padding,
      child: widget.child,
    ),
  );
}
