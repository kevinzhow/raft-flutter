import 'package:flutter/widgets.dart';

class RaftCoveredPane extends InheritedWidget {
  const RaftCoveredPane({
    super.key,
    required this.covered,
    required super.child,
  });
  final bool covered;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RaftCoveredPane>()?.covered ??
      false;

  @override
  bool updateShouldNotify(RaftCoveredPane old) => covered != old.covered;
}
