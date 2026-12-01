import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

double raftBottomInset(BuildContext context) =>
    MediaQuery.paddingOf(context).bottom;

double raftOverlayBottomInset(BuildContext context) =>
    math.max(raftBottomInset(context), MediaQuery.viewInsetsOf(context).bottom);

double raftSystemBottomInset(BuildContext context) =>
    MediaQuery.viewPaddingOf(context).bottom;

double raftTabBarClearance() => 68;

EdgeInsets raftScrollPadding(
  BuildContext context, [
  EdgeInsetsGeometry base = EdgeInsets.zero,
  double clearance = 0,
]) {
  final resolved = base.resolve(Directionality.of(context));
  return resolved.copyWith(
    bottom: resolved.bottom + clearance + raftBottomInset(context),
  );
}

class RaftNavigationBarStyle extends StatelessWidget {
  const RaftNavigationBarStyle({
    super.key,
    required this.background,
    required this.child,
  });

  final Color background;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle(
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
      systemNavigationBarIconBrightness: background.computeLuminance() < .5
          ? Brightness.light
          : Brightness.dark,
    ),
    child: child,
  );
}

class RaftBottomInsetSurface extends StatelessWidget {
  const RaftBottomInsetSurface({
    super.key,
    this.color,
    this.decoration,
    this.padding = EdgeInsets.zero,
    this.avoidKeyboard = false,
    this.avoidSides = false,
    required this.child,
  }) : assert(color == null || decoration == null);

  final Color? color;
  final BoxDecoration? decoration;

  final EdgeInsets padding;

  final bool avoidKeyboard;

  final bool avoidSides;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final background = decoration?.color ?? color;
    final inset = avoidKeyboard
        ? raftOverlayBottomInset(context)
        : raftBottomInset(context);
    final sides = avoidSides ? MediaQuery.paddingOf(context) : EdgeInsets.zero;
    final surface = DecoratedBox(
      decoration: decoration ?? BoxDecoration(color: color),
      child: Padding(
        padding: padding.copyWith(
          left: padding.left + sides.left,
          right: padding.right + sides.right,
          bottom: padding.bottom + inset,
        ),
        child: child,
      ),
    );
    return background == null
        ? surface
        : RaftNavigationBarStyle(background: background, child: surface);
  }
}
