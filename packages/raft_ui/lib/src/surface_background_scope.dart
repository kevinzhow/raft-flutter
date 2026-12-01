import 'package:flutter/widgets.dart';

class RaftSurfaceBackgroundScope extends InheritedWidget {
  const RaftSurfaceBackgroundScope({
    super.key,
    required this.color,
    required super.child,
  });

  final Color? color;

  static Color? of(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<RaftSurfaceBackgroundScope>()
      ?.color;

  @override
  bool updateShouldNotify(RaftSurfaceBackgroundScope oldWidget) =>
      color != oldWidget.color;
}
