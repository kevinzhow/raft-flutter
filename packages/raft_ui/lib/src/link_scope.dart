import 'package:flutter/widgets.dart';

class RaftLinkScope extends InheritedWidget {
  const RaftLinkScope({super.key, required this.open, required super.child});

  final Future<void> Function(BuildContext context, String href) open;

  static ValueChanged<String>? handlerOf(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<RaftLinkScope>();
    if (scope == null) return null;
    return (href) => scope.open(context, href);
  }

  @override
  bool updateShouldNotify(RaftLinkScope old) => open != old.open;
}
