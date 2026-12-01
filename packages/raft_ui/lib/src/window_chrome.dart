import 'package:flutter/widgets.dart';

class RaftWindowChromeScope extends InheritedWidget {
  const RaftWindowChromeScope({
    super.key,
    required this.overlayInsets,
    required super.child,
  });

  final EdgeInsets overlayInsets;

  static bool hasHost(BuildContext context) =>
      context.getInheritedWidgetOfExactType<RaftWindowChromeScope>() != null;

  static EdgeInsets overlayInsetsOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<RaftWindowChromeScope>()
          ?.overlayInsets ??
      EdgeInsets.zero;

  @override
  bool updateShouldNotify(RaftWindowChromeScope oldWidget) =>
      overlayInsets != oldWidget.overlayInsets;
}

class RaftWindowChromePadding extends StatelessWidget {
  const RaftWindowChromePadding({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: RaftWindowChromeScope.overlayInsetsOf(context),
    child: RaftWindowChromeScope(overlayInsets: EdgeInsets.zero, child: child),
  );
}
