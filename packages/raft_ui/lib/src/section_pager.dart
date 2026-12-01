import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class RaftSectionPager<T extends Object> extends StatefulWidget {
  const RaftSectionPager({
    super.key,
    required this.sections,
    required this.value,
    required this.onChanged,
    required this.builder,
    this.swipeEnabled = true,
    this.initiallyMounted = const [],
    this.unvisitedBuilder,
  }) : assert(sections.length > 0);

  final List<T> sections;
  final T value;

  final ValueChanged<T>? onChanged;
  final Widget Function(BuildContext, T) builder;
  final WidgetBuilder? unvisitedBuilder;
  final bool swipeEnabled;
  final List<T> initiallyMounted;

  @override
  State<RaftSectionPager<T>> createState() => _RaftSectionPagerState<T>();
}

class _RaftSectionPagerState<T extends Object>
    extends State<RaftSectionPager<T>> {
  late final PageController controller = PageController(
    initialPage: index,
    keepPage: false,
  );
  late final Set<T> visited = {...widget.initiallyMounted, widget.value};
  late final selection = ValueNotifier<T>(widget.value);
  int syncRevision = 0;
  bool synchronizing = false;
  T? reportedSwipe;
  int get index => widget.sections
      .indexOf(widget.value)
      .clamp(0, widget.sections.length - 1);

  @override
  void didUpdateWidget(RaftSectionPager<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    visited.removeWhere((id) => !widget.sections.contains(id));
    visited.add(widget.value);
    selection.value = widget.value;
    final fromSwipe = widget.value == reportedSwipe;
    reportedSwipe = null;
    if (oldWidget.value != widget.value && !fromSwipe ||
        !listEquals(oldWidget.sections, widget.sections)) {
      synchronizing = true;
      final revision = ++syncRevision;
      if (controller.hasClients && controller.position.hasViewportDimension) {
        controller.jumpToPage(index);
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || revision != syncRevision) return;
        if (controller.hasClients && controller.page != index.toDouble()) {
          controller.jumpToPage(index);
        }
        synchronizing = false;
      });
    }
  }

  final edgePointers = <int>{};

  void _pointerDown(PointerDownEvent event) {
    if (!widget.swipeEnabled ||
        Theme.of(context).platform != TargetPlatform.android) {
      return;
    }
    final insets = MediaQuery.systemGestureInsetsOf(context);
    if (insets.left <= 0 && insets.right <= 0) return;
    final view = View.of(context);
    final displayWidth = view.physicalSize.width / view.devicePixelRatio;
    final x = event.position.dx;
    if (x < insets.left || x >= displayWidth - insets.right) {
      edgePointers.add(event.pointer);
    }
  }

  void select(int next) {
    if (next < 0 || next >= widget.sections.length) return;
    final value = widget.sections[next];
    if (value != widget.value) widget.onChanged?.call(value);
  }

  @override
  void dispose() {
    ++syncRevision;
    controller.dispose();
    selection.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      if (widget.onChanged != null)
        const SingleActivator(LogicalKeyboardKey.pageDown, control: true): () =>
            select(index + 1),
      if (widget.onChanged != null)
        const SingleActivator(LogicalKeyboardKey.pageUp, control: true): () =>
            select(index - 1),
    },
    child: Semantics(
      onIncrease: widget.onChanged != null && index + 1 < widget.sections.length
          ? () => select(index + 1)
          : null,
      onDecrease: widget.onChanged != null && index > 0
          ? () => select(index - 1)
          : null,
      child: NotificationListener<ScrollEndNotification>(
        onNotification: (notification) {
          if (notification.depth != 0 ||
              notification.metrics.axis != Axis.horizontal ||
              synchronizing ||
              !controller.hasClients) {
            return false;
          }
          final page = controller.page?.round();
          if (page != null && page >= 0 && page < widget.sections.length) {
            reportedSwipe = widget.sections[page];
            select(page);
          }
          return false;
        },
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: _pointerDown,
          onPointerUp: (e) => edgePointers.remove(e.pointer),
          onPointerCancel: (e) => edgePointers.remove(e.pointer),
          child: PageView.builder(
            controller: controller,
            physics: widget.swipeEnabled
                ? _EdgeGuardPhysics(() => edgePointers.isNotEmpty)
                : const NeverScrollableScrollPhysics(),
            itemCount: widget.sections.length,
            findChildIndexCallback: (key) {
              if (key is! ValueKey<T>) return null;
              final i = widget.sections.indexOf(key.value);
              return i >= 0 ? i : null;
            },
            itemBuilder: (context, i) {
              final id = widget.sections[i];
              return _RetainedSection<T>(
                key: ValueKey<T>(id),
                section: id,
                selection: selection,
                child: visited.contains(id)
                    ? widget.builder(context, id)
                    : widget.unvisitedBuilder?.call(context) ??
                          const SizedBox.expand(),
              );
            },
          ),
        ),
      ),
    ),
  );
}

class _RetainedSection<T extends Object> extends StatefulWidget {
  const _RetainedSection({
    super.key,
    required this.child,
    required this.section,
    required this.selection,
  });
  final Widget child;
  final T section;
  final ValueListenable<T> selection;
  @override
  State<_RetainedSection<T>> createState() => _RetainedSectionState<T>();
}

class _RetainedSectionState<T extends Object> extends State<_RetainedSection<T>>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ValueListenableBuilder<T>(
      valueListenable: widget.selection,
      child: widget.child,
      builder: (context, selected, child) {
        final active = selected == widget.section;
        return TickerMode(
          enabled: active,
          child: ExcludeFocus(
            excluding: !active,
            child: ExcludeSemantics(
              excluding: !active,
              child: IgnorePointer(ignoring: !active, child: child),
            ),
          ),
        );
      },
    );
  }
}

class _EdgeGuardPhysics extends PageScrollPhysics {
  const _EdgeGuardPhysics(this.blocked, {super.parent});

  final bool Function() blocked;

  @override
  _EdgeGuardPhysics applyTo(ScrollPhysics? ancestor) =>
      _EdgeGuardPhysics(blocked, parent: buildParent(ancestor));

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) =>
      blocked() ? 0 : super.applyPhysicsToUserOffset(position, offset);

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) => super.createBallisticSimulation(position, blocked() ? 0 : velocity);
}
