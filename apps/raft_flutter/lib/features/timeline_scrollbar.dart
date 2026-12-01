import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

abstract interface class RaftTimelineThumbDriver {
  double? beginThumbDrag();

  void moveThumb(double fraction);

  void endThumbDrag();
}

class RaftTimelineScrollbar extends RawScrollbar {
  const RaftTimelineScrollbar({
    super.key,
    required super.child,
    required ScrollController super.controller,
    required this.driver,
    this.endInset = 0,
  }) : super(
         // ds-allow: platform scrollbar chrome; mirrors the Material desktop Scrollbar this replaces (material/scrollbar.dart)
         fadeDuration: const Duration(milliseconds: 300),
         timeToFade: const Duration(milliseconds: 600),
         pressDuration: Duration.zero,
       );

  final RaftTimelineThumbDriver driver;
  final double endInset;

  @override
  RawScrollbarState<RaftTimelineScrollbar> createState() =>
      _RaftTimelineScrollbarState();
}

class _ThumbGrab {
  _ThumbGrab(this.start, this.fraction, this.movable, this.metrics);

  final double start, fraction;

  final double movable;

  final ScrollMetrics metrics;
  late double current = fraction;

  ScrollMetrics paint() {
    final range = metrics.maxScrollExtent - metrics.minScrollExtent;
    return FixedScrollMetrics(
      minScrollExtent: metrics.minScrollExtent,
      maxScrollExtent: metrics.maxScrollExtent,
      pixels: metrics.minScrollExtent + current * range,
      viewportDimension: metrics.viewportDimension,
      axisDirection: metrics.axisDirection,
      devicePixelRatio: metrics.devicePixelRatio,
    );
  }
}

class _RaftTimelineScrollbarState
    extends RawScrollbarState<RaftTimelineScrollbar> {
  static const _thicknessIdle = 8.0, _thicknessWithTrack = 12.0;
  static const _margin = 2.0, _minLength = 48.0;
  // ds-allow: platform scrollbar chrome; mirrors the Material desktop Scrollbar this replaces (material/scrollbar.dart)
  static const _radius = Radius.circular(8);

  // ds-allow: platform scrollbar chrome; mirrors the Material desktop Scrollbar this replaces (material/scrollbar.dart)
  static const _hoverDuration = Duration(milliseconds: 200);

  late final AnimationController hover = AnimationController(
    vsync: this,
    duration: _hoverDuration,
  )..addListener(updateScrollbarPainter);
  bool hovering = false;
  late ColorScheme colors;
  late ScrollbarThemeData theme;
  _ThumbGrab? grab;

  Set<WidgetState> get states => {
    if (grab != null) WidgetState.dragged,
    if (hovering) WidgetState.hovered,
  };

  @override
  bool get showScrollbar =>
      grab != null || (theme.thumbVisibility?.resolve(states) ?? false);

  @override
  bool get enableGestures => theme.interactive ?? true;

  bool get trackVisible => theme.trackVisibility?.resolve(states) ?? false;

  @override
  void didChangeDependencies() {
    // ds-allow: platform scrollbar chrome; mirrors the Material desktop Scrollbar this replaces (material/scrollbar.dart)
    colors = Theme.of(context).colorScheme;
    theme = ScrollbarTheme.of(context);
    hover.duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : _hoverDuration;
    super.didChangeDependencies();
  }

  @override
  void didUpdateWidget(RaftTimelineScrollbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.endInset != oldWidget.endInset) updateScrollbarPainter();
  }

  @override
  void dispose() {
    hover.dispose();
    super.dispose();
  }

  Color thumbColor() {
    final s = states, onSurface = colors.onSurface;
    final light = colors.brightness == Brightness.light;
    final themed = theme.thumbColor?.resolve(s);
    if (s.contains(WidgetState.dragged)) {
      return themed ?? onSurface.withValues(alpha: light ? .6 : .75);
    }
    final hovered = onSurface.withValues(alpha: light ? .5 : .65);
    if (trackVisible) return themed ?? hovered;
    return Color.lerp(
      themed ?? onSurface.withValues(alpha: light ? .1 : .3),
      themed ?? hovered,
      hover.value,
    )!;
  }

  @override
  void updateScrollbarPainter() {
    final s = states, track = showScrollbar && trackVisible;
    final light = colors.brightness == Brightness.light;
    scrollbarPainter
      ..color = thumbColor()
      ..trackColor = track
          ? theme.trackColor?.resolve(s) ??
                colors.onSurface.withValues(alpha: light ? .03 : .05)
          // ds-allow: platform scrollbar chrome; mirrors the Material desktop Scrollbar this replaces (material/scrollbar.dart)
          : const Color(0x00000000)
      ..trackBorderColor = track
          ? theme.trackBorderColor?.resolve(s) ??
                colors.onSurface.withValues(alpha: light ? .1 : .25)
          // ds-allow: platform scrollbar chrome; mirrors the Material desktop Scrollbar this replaces (material/scrollbar.dart)
          : const Color(0x00000000)
      ..textDirection = Directionality.of(context)
      ..thickness =
          theme.thickness?.resolve(s) ??
          (s.contains(WidgetState.hovered) && trackVisible
              ? _thicknessWithTrack
              : _thicknessIdle)
      ..radius = theme.radius ?? _radius
      ..crossAxisMargin = (theme.crossAxisMargin ?? _margin) + widget.endInset
      ..mainAxisMargin = theme.mainAxisMargin ?? 0
      ..minLength = theme.minThumbLength ?? _minLength
      ..padding = MediaQuery.paddingOf(context)
      ..ignorePointer = !enableGestures;
  }

  double mainAxis(Offset offset, ScrollMetrics metrics) =>
      switch (metrics.axisDirection) {
        AxisDirection.down => offset.dy,
        AxisDirection.up => -offset.dy,
        AxisDirection.right => offset.dx,
        AxisDirection.left => -offset.dx,
      };

  @override
  void handleThumbPressStart(Offset localPosition) {
    super.handleThumbPressStart(localPosition);
    final controller = widget.controller!;
    if (!controller.hasClients) return;
    final position = controller.position;
    final range = position.maxScrollExtent - position.minScrollExtent;
    final fraction = widget.driver.beginThumbDrag();
    final perUnit = range > 0 ? scrollbarPainter.getTrackToScroll(1) : 0;
    if (fraction == null || perUnit <= 0) return;
    grab = _ThumbGrab(
      mainAxis(localPosition, position),
      fraction,
      range / perUnit,
      position.copyWith(),
    );
    setState(() {});
    scrollbarPainter.update(grab!.paint(), position.axisDirection);
  }

  @override
  // ignore: must_call_super
  void handleThumbPressUpdate(Offset localPosition) {
    final g = grab;
    if (g == null) {
      super.handleThumbPressUpdate(localPosition);
      return;
    }
    final fraction =
        (g.fraction +
                (mainAxis(localPosition, g.metrics) - g.start) / g.movable)
            .clamp(0.0, 1.0);
    if (fraction == g.current && fraction > 0 && fraction < 1) return;
    g.current = fraction;
    scrollbarPainter.update(g.paint(), g.metrics.axisDirection);
    widget.driver.moveThumb(fraction);
  }

  @override
  void handleThumbPressEnd(Offset localPosition, Velocity velocity) {
    if (grab != null) {
      grab = null;
      widget.driver.endThumbDrag();
      setState(() {});
      final controller = widget.controller!;
      if (controller.hasClients) {
        final position = controller.position;
        scrollbarPainter.update(position, position.axisDirection);
      }
    }
    super.handleThumbPressEnd(localPosition, velocity);
  }

  @override
  void handleHover(PointerHoverEvent event) {
    super.handleHover(event);
    if (isPointerOverScrollbar(event.position, event.kind, forHover: true)) {
      setState(() => hovering = true);
      hover.forward();
    } else if (hovering) {
      setState(() => hovering = false);
      hover.reverse();
    }
  }

  @override
  void handleHoverExit(PointerExitEvent event) {
    super.handleHoverExit(event);
    setState(() => hovering = false);
    hover.reverse();
  }

  bool keepGrab(Notification notification) {
    final g = grab;
    if (g != null) scrollbarPainter.update(g.paint(), g.metrics.axisDirection);
    return false;
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollNotification>(
        onNotification: keepGrab,
        child: NotificationListener<ScrollMetricsNotification>(
          onNotification: keepGrab,
          child: super.build(context),
        ),
      );
}
