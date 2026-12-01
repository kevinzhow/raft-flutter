import 'package:flutter/widgets.dart';

class RaftDismissScope extends StatefulWidget {
  const RaftDismissScope({
    super.key,
    required this.child,
    this.onDismiss,
    this.enabled = true,
    this.takeFocus = false,
  });
  final Widget child;

  final VoidCallback? onDismiss;
  final bool enabled;

  final bool takeFocus;

  @override
  State<RaftDismissScope> createState() => _RaftDismissScopeState();
}

class _RaftDismissScopeState extends State<RaftDismissScope> {
  final node = FocusScopeNode(debugLabel: 'RaftDismissScope');

  bool? autofocus;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    autofocus ??= !_covered(context);
  }

  static bool _covered(BuildContext context) {
    final parent = Focus.maybeOf(
      context,
      scopeOk: true,
      createDependency: false,
    );
    if (parent == null) return false;
    return [
      parent,
      ...parent.ancestors,
    ].any((node) => node is FocusScopeNode && node.skipTraversal);
  }

  @override
  void initState() {
    super.initState();
    if (widget.takeFocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !node.hasFocus) node.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    return Actions(
      actions: {
        DismissIntent: CallbackAction<DismissIntent>(
          onInvoke: (_) {
            if (widget.onDismiss != null) {
              widget.onDismiss!();
            } else {
              Navigator.maybePop(context);
            }
            return null;
          },
        ),
      },
      child: FocusScope(
        node: node,
        autofocus: autofocus ?? true,
        child: widget.child,
      ),
    );
  }
}

class RaftBackDismiss extends StatefulWidget {
  const RaftBackDismiss({
    super.key,
    required this.onDismiss,
    required this.child,
    this.routeContext,
  });
  final VoidCallback onDismiss;
  final Widget child;
  final BuildContext? routeContext;

  @override
  State<RaftBackDismiss> createState() => _RaftBackDismissState();
}

final _openBackPopups = <_RaftBackDismissState>[];

bool raftDismissTopPopup(BuildContext context) {
  final route = ModalRoute.of(context);
  for (final popup in _openBackPopups.reversed.toList()) {
    if (!popup.mounted) continue;
    if (ModalRoute.of(popup.widget.routeContext ?? popup.context) != route) {
      continue;
    }
    popup.widget.onDismiss();
    return true;
  }
  return false;
}

class _RaftBackDismissState extends State<RaftBackDismiss> {
  ModalRoute<dynamic>? _route;
  LocalHistoryEntry? _entry;
  bool _gone = false;

  @override
  void initState() {
    super.initState();
    _openBackPopups.add(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _attach());
  }

  void _attach() {
    if (_gone || !mounted || _entry != null) return;
    final route = ModalRoute.of(widget.routeContext ?? context);
    if (route == null || !route.isCurrent) return;
    final entry = LocalHistoryEntry(
      onRemove: () {
        final wasAttached = _entry != null;
        _entry = null;
        if (wasAttached && !_gone) widget.onDismiss();
        _notifyNavigation();
      },
    );
    _route = route;
    _entry = entry;
    route.addLocalHistoryEntry(entry);
    _notifyNavigation();
  }

  void _notifyNavigation() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final route = _route;
      final context = route?.subtreeContext;
      if (route == null ||
          !route.isCurrent ||
          context == null ||
          !context.mounted) {
        return;
      }
      NavigationNotification(
        canHandlePop:
            route.willHandlePopInternally ||
            route.popDisposition == RoutePopDisposition.doNotPop,
      ).dispatch(context);
    });
  }

  @override
  void dispose() {
    _gone = true;
    _openBackPopups.remove(this);
    final entry = _entry, route = _route;
    _entry = null;
    if (entry != null && route != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        try {
          route.removeLocalHistoryEntry(entry);
        } catch (_) {}
      });
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

Widget Function(BuildContext) raftBackDismissed(
  VoidCallback onDismiss,
  Widget Function(BuildContext) builder,
) =>
    (context) => RaftBackDismiss(onDismiss: onDismiss, child: builder(context));
