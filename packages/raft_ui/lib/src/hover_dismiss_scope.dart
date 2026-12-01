import 'package:flutter/widgets.dart';

import 'pointer_intent.dart';

class RaftHoverDismissController extends NavigatorObserver
    implements Listenable {
  final Set<VoidCallback> _listeners = {};
  bool _disposed = false;

  @override
  void addListener(VoidCallback listener) {
    assert(!_disposed);
    _listeners.add(listener);
  }

  @override
  void removeListener(VoidCallback listener) => _listeners.remove(listener);

  void dismiss() {
    if (_disposed) return;
    RaftPointerIntent.requireMovement();
    for (final listener in List.of(_listeners)) {
      listener();
    }
  }

  @override
  void didChangeTop(
    Route<dynamic> topRoute,
    Route<dynamic>? previousTopRoute,
  ) => dismiss();

  @override
  void didStartUserGesture(
    Route<dynamic> route,
    Route<dynamic>? previousRoute,
  ) => dismiss();

  void dispose() {
    _disposed = true;
    _listeners.clear();
  }
}

class RaftHoverDismissScope extends StatefulWidget {
  const RaftHoverDismissScope({
    super.key,
    this.controller,
    required this.navigation,
    required this.location,
    required this.child,
  });

  final RaftHoverDismissController? controller;
  final Listenable navigation;
  final Object? Function() location;
  final Widget child;

  static RaftHoverDismissController? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_HoverDismissScope>()
      ?.controller;

  @override
  State<RaftHoverDismissScope> createState() => _RaftHoverDismissScopeState();
}

class _RaftHoverDismissScopeState extends State<RaftHoverDismissScope> {
  RaftHoverDismissController? _ownedController;
  RaftHoverDismissController get controller =>
      widget.controller ?? (_ownedController ??= RaftHoverDismissController());
  Object? location;
  @override
  void initState() {
    super.initState();
    location = widget.location();
    widget.navigation.addListener(changed);
  }

  void changed() {
    final next = widget.location();
    if (location == next) return;
    location = next;
    controller.dismiss();
  }

  @override
  void didUpdateWidget(RaftHoverDismissScope old) {
    super.didUpdateWidget(old);
    if (old.navigation != widget.navigation) {
      old.navigation.removeListener(changed);
      widget.navigation.addListener(changed);
    }
    changed();
  }

  @override
  void dispose() {
    widget.navigation.removeListener(changed);
    _ownedController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _HoverDismissScope(controller: controller, child: widget.child);
}

class _HoverDismissScope extends InheritedWidget {
  const _HoverDismissScope({required this.controller, required super.child});
  final RaftHoverDismissController controller;
  @override
  bool updateShouldNotify(_HoverDismissScope old) =>
      controller != old.controller;
}
