import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/widgets.dart';

class RaftViewportBreakpointScope extends StatelessWidget {
  const RaftViewportBreakpointScope({super.key, required this.child});
  final Widget child;

  static const breakpoints = <double>[640, 768, 1024, 1280];

  static double bandWidth(double width) {
    for (final limit in breakpoints) {
      if (width < limit) return limit - 1;
    }
    return breakpoints.last;
  }

  @override
  Widget build(BuildContext context) => _RaftViewportBand(
    width: bandWidth(MediaQuery.sizeOf(context).width),
    child: child,
  );
}

class _RaftViewportBand extends InheritedWidget {
  const _RaftViewportBand({required this.width, required super.child});
  final double width;
  @override
  bool updateShouldNotify(_RaftViewportBand oldWidget) =>
      width != oldWidget.width;
}

double raftBreakpointWidth(BuildContext context) =>
    context.dependOnInheritedWidgetOfExactType<_RaftViewportBand>()?.width ??
    RaftViewportBreakpointScope.bandWidth(MediaQuery.sizeOf(context).width);

enum RaftNavigationPlacement { bottom, rail }

enum RaftRailSide { start, end }

class RaftRailSideScope extends InheritedWidget {
  const RaftRailSideScope({
    super.key,
    required this.side,
    required super.child,
  });
  final RaftRailSide side;

  static RaftRailSide of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RaftRailSideScope>()?.side ??
      RaftRailSide.start;

  static bool onRight(RaftRailSide side, TextDirection direction) =>
      (side == RaftRailSide.end) != (direction == TextDirection.rtl);

  @override
  bool updateShouldNotify(RaftRailSideScope oldWidget) =>
      side != oldWidget.side;
}

class RaftRailEdgeScope extends InheritedWidget {
  const RaftRailEdgeScope({
    super.key,
    required this.onRight,
    required super.child,
  });
  final bool onRight;

  static bool onRightOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<RaftRailEdgeScope>()
          ?.onRight ??
      false;

  @override
  bool updateShouldNotify(RaftRailEdgeScope oldWidget) =>
      onRight != oldWidget.onRight;
}

abstract final class RaftWindowClass {
  static const double railMinWidth = 600;

  static const double wideAspectMaxHeightRatio = 1.75;

  static const double wideAspectMinWidth = 360;

  static const double railStripWidth = 72;

  static bool isSeparating(DisplayFeature feature) =>
      feature.type == DisplayFeatureType.hinge ||
      feature.type == DisplayFeatureType.fold &&
          feature.state == DisplayFeatureState.postureHalfOpened;

  static bool isVertical(DisplayFeature feature) =>
      feature.bounds.height >= feature.bounds.width;

  static List<DisplayFeature> separatingVerticalFolds(
    Iterable<DisplayFeature> features,
  ) => [
    for (final feature in features)
      if (isSeparating(feature) && isVertical(feature)) feature,
  ];

  static bool isRailSized(Size size) =>
      size.width >= railMinWidth ||
      size.width >= wideAspectMinWidth &&
          size.height / size.width < wideAspectMaxHeightRatio;

  static RaftNavigationPlacement phoneNavigationFor(
    Size size, {
    Iterable<DisplayFeature> displayFeatures = const [],
    TextDirection textDirection = TextDirection.ltr,
    RaftRailSide railSide = RaftRailSide.start,
  }) {
    if (!isRailSized(size)) return RaftNavigationPlacement.bottom;
    final strip = RaftRailSideScope.onRight(railSide, textDirection)
        ? Rect.fromLTRB(size.width - railStripWidth, 0, size.width, size.height)
        : Rect.fromLTWH(0, 0, railStripWidth, size.height);
    for (final fold in separatingVerticalFolds(displayFeatures)) {
      if (fold.bounds.overlaps(strip)) return RaftNavigationPlacement.bottom;
    }
    return RaftNavigationPlacement.rail;
  }

  static bool desktopNavigationOnRight(
    Size size, {
    required bool followsSide,
    required RaftRailSide railSide,
    required TextDirection textDirection,
    required double columnWidth,
    Iterable<DisplayFeature> Function()? displayFeatures,
  }) {
    if (!followsSide || !RaftRailSideScope.onRight(railSide, textDirection)) {
      return false;
    }
    final strip = Rect.fromLTRB(
      size.width - columnWidth,
      0,
      size.width,
      size.height,
    );
    for (final fold in separatingVerticalFolds(
      displayFeatures?.call() ?? const [],
    )) {
      if (fold.bounds.overlaps(strip)) return false;
    }
    return true;
  }

  static RaftNavigationPlacement phoneNavigationOf(BuildContext context) =>
      phoneNavigationFor(
        MediaQuery.sizeOf(context),
        displayFeatures: MediaQuery.displayFeaturesOf(context),
        textDirection: Directionality.of(context),
        railSide: RaftRailSideScope.of(context),
      );
}
