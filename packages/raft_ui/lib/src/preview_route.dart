import 'package:flutter/material.dart';

import 'window_chrome.dart';

abstract interface class RaftPreviewRoute {}

class RaftPreviewPageRoute<T> extends MaterialPageRoute<T>
    implements RaftPreviewRoute {
  RaftPreviewPageRoute({required WidgetBuilder builder, super.settings})
    : super(
        builder: (context) => RaftWindowChromePadding(child: builder(context)),
      );

  bool _keepWindowChrome = false;

  @override
  void install() {
    _keepWindowChrome = RaftWindowChromeScope.hasHost(navigator!.context);
    super.install();
  }

  @override
  bool get opaque => !_keepWindowChrome;

  @override
  bool canTransitionFrom(TransitionRoute<dynamic> previousRoute) =>
      !_keepWindowChrome && super.canTransitionFrom(previousRoute);

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      _keepWindowChrome ? null : super.delegatedTransition;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _keepWindowChrome
      ? child
      : super.buildTransitions(context, animation, secondaryAnimation, child);
}
