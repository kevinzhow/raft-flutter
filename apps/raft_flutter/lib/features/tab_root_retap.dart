import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

class TabRootRetap {
  const TabRootRetap._();

  static final _handlers = <String, VoidCallback>{};

  static bool retap(String tab) {
    final handler = _handlers[tab];
    if (handler == null) return false;
    handler();
    return true;
  }

  static VoidCallback register(String tab, VoidCallback handler) {
    _handlers[tab] = handler;
    return () {
      if (identical(_handlers[tab], handler)) _handlers.remove(tab);
    };
  }

  static Set<String> get registered => _handlers.keys.toSet();
}

void retapScroll(ScrollController? controller, {VoidCallback? atTop}) {
  if (controller != null &&
      controller.hasClients &&
      controller.positions.length == 1 &&
      controller.offset > 0) {
    controller.animateTo(
      0,
      duration: RaftPrimitives.smoothScrollDuration,
      curve: RaftPrimitives.smoothScrollCurve,
    );
    return;
  }
  atTop?.call();
}

class TabRootRetapBinding {
  VoidCallback? _release;
  String? _tab;

  void bind(String? tab, VoidCallback handler) {
    if (tab == _tab && (tab == null || _release != null)) return;
    release();
    _tab = tab;
    if (tab != null) _release = TabRootRetap.register(tab, handler);
  }

  void release() {
    _release?.call();
    _release = null;
    _tab = null;
  }
}

class TabRootScroller extends StatefulWidget {
  const TabRootScroller({super.key, required this.tab, required this.builder});

  final String? tab;
  final Widget Function(BuildContext context, ScrollController controller)
  builder;

  @override
  State<TabRootScroller> createState() => _TabRootScrollerState();
}

class _TabRootScrollerState extends State<TabRootScroller> {
  final controller = ScrollController();
  final binding = TabRootRetapBinding();

  @override
  void dispose() {
    binding.release();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    binding.bind(widget.tab, () => retapScroll(controller));
    return widget.builder(context, controller);
  }
}

class TabRootRetapScope extends InheritedWidget {
  const TabRootRetapScope({super.key, required this.tab, required super.child});

  final String? tab;

  static String? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TabRootRetapScope>()?.tab;

  @override
  bool updateShouldNotify(TabRootRetapScope old) => tab != old.tab;
}

mixin ResourcePageRetap<T extends StatefulWidget> on State<T> {
  final retapBinding = TabRootRetapBinding();
  final searchScroll = ScrollController();

  void disposeRetap() {
    retapBinding.release();
    searchScroll.dispose();
  }
}
