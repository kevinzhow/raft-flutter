import 'dart:math' as math;

import 'hover_region.dart';

import 'package:flutter/material.dart';
import 'package:raft_theme/recipes/drawer.g.dart' as raft_drawer;

import 'icons.dart';
import 'localization.dart';
import 'panel_layout.dart' show RaftSnappedDecoratedBox;
import 'raft/button.dart' show RaftButton;
import 'raft/css_box.dart' show RaftBorderSnap;
import 'recipe_surface.dart';
import 'recipes/button_variants.g.dart';
import 'recipes/drawer.g.dart';
import 'recipes/recipe_runtime.dart'
    show CssNum, RaftShadowLayers, RaftSlotStyle;
import 'settings_layout.dart' show RaftSpace;
import 'surface_background_scope.dart';
import 'system_inset.dart';
import 'theme.dart';

abstract final class RaftSheetMetrics {
  static const maxWidth = 640.0;

  static const largeDetent = .9;

  static const mediumDetent = .6;

  static const handleArea = RaftSpace.x5 + RaftSpace.x1;
  static const handleWidth = 36.0, handleHeight = RaftSpace.x1;

  static const minDragTarget = 44.0;

  static RaftSlotStyle _popup(RaftTokens t) => RaftDrawerRecipe.resolve(
    side: RaftDrawerRecipeSide.down,
    axis: RaftDrawerRecipeAxis.y,
    states: t.recipeStates(),
    tokens: t.recipeTokens,
  ).popup;

  static RaftSlotStyle _swipeHandle(RaftTokens t) => RaftDrawerRecipe.resolve(
    side: RaftDrawerRecipeSide.down,
    axis: RaftDrawerRecipeAxis.y,
    states: t.recipeStates(),
    tokens: t.recipeTokens,
  ).swipeHandle;

  static Color fill(RaftTokens t) =>
      _popup(t).backgroundColor?.resolve(t.recipeTokens) ??
      t.colors['layer-popover']!;

  static double snapOverlayOpacity(RaftTokens t) {
    final overlay = RaftDrawerRecipe.resolve(
      side: RaftDrawerRecipeSide.down,
      axis: RaftDrawerRecipeAxis.y,
      snapPoints: true,
      states: t.recipeStates(),
      tokens: t.recipeTokens,
    ).overlay;
    return switch (overlay['--drawer-overlay-min-opacity']) {
      CssNum(:final value) => value,
      _ => 0,
    };
  }

  static List<BoxShadow> shadows(RaftTokens t) =>
      _popup(t).boxShadow.toBoxShadows(t.recipeTokens);

  static double topRadius(RaftTokens t) =>
      _popup(t).borderRadius?.topLeft.x ?? RaftSpace.x4;

  static double handleBox(RaftTokens t) => _swipeHandle(t).height ?? handleArea;

  static double? handleMarkTop(RaftTokens t) =>
      _swipeHandle(t).before?.length('top');

  static Color handleColor(RaftTokens t) => t.colors['line-seam']!;

  static ShapeBorder shape(RaftTokens t) => RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(topRadius(t))),
    side: BorderSide.none,
  );
}

class RaftSheetPanel extends StatelessWidget {
  const RaftSheetPanel({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final shadows = RaftSheetMetrics.shadows(t);
    final fill = RaftSheetMetrics.fill(t);
    final surface = Material(
      color: fill,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RaftSheetMetrics.shape(t),
      child: RaftSurfaceBackgroundScope(
        color: fill.a == 1 ? fill : null,
        child: child,
      ),
    );
    if (shadows.isEmpty) return surface;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(RaftSheetMetrics.topRadius(t)),
        ),
        boxShadow: shadows,
      ),
      child: surface,
    );
  }
}

class RaftSheetSurface extends StatelessWidget {
  const RaftSheetSurface({super.key, required this.child, this.height});
  final Widget child;
  final double? height;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.bottomCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: RaftSheetMetrics.maxWidth),
      child: SizedBox(
        height: height,
        child: RaftSheetPanel(child: child),
      ),
    ),
  );
}

class RaftSheetScope extends InheritedWidget {
  const RaftSheetScope({
    super.key,
    required this.scrollController,
    this.pointerDrag,
    required super.child,
  });
  final ScrollController? scrollController;

  final RaftSheetPointerDrag? pointerDrag;

  static RaftSheetScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RaftSheetScope>();

  @override
  bool updateShouldNotify(RaftSheetScope oldWidget) =>
      scrollController != oldWidget.scrollController ||
      pointerDrag != oldWidget.pointerDrag;
}

abstract interface class RaftSheetPointerDrag {
  void update(double dy);
  void end(double velocityDy);
}

class _PointerDragArea extends StatelessWidget {
  const _PointerDragArea({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final drag = RaftSheetScope.maybeOf(context)?.pointerDrag;
    if (drag == null) return child;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onVerticalDragUpdate: (d) => drag.update(d.delta.dy),
      onVerticalDragEnd: (d) => drag.end(d.velocity.pixelsPerSecond.dy),
      child: RaftHoverRegion(cursor: SystemMouseCursors.grab, child: child),
    );
  }
}

class RaftSheetHandle extends StatelessWidget {
  const RaftSheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final markTop = RaftSheetMetrics.handleMarkTop(t);
    final mark = SizedBox(
      key: const ValueKey('raft-sheet-handle'),
      width: RaftSheetMetrics.handleWidth,
      height: RaftSheetMetrics.handleHeight,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: RaftSheetMetrics.handleColor(t),
          borderRadius: BorderRadius.circular(RaftSheetMetrics.handleHeight),
        ),
      ),
    );
    return SizedBox(
      height: RaftSheetMetrics.handleBox(t),
      child: markTop == null
          ? Center(child: mark)
          : Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: EdgeInsets.only(top: markTop),
                child: mark,
              ),
            ),
    );
  }
}

class RaftSheetClose extends StatelessWidget {
  const RaftSheetClose({
    super.key,
    required this.onPressed,
    this.tooltip = 'Close',
  });
  final VoidCallback? onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final slots = raft_drawer.RaftDrawerRecipe.resolve(
      side: raft_drawer.RaftDrawerRecipeSide.down,
      axis: raft_drawer.RaftDrawerRecipeAxis.y,
      states: t.recipeStates(responsive: true),
      tokens: t.recipeTokens,
    );
    final box = slots.closeButton.width ?? 44;
    final radius = slots.closeButton.borderRadius?.topLeft.x ?? 10;
    final icon = slots.closeIcon.width ?? 22;
    return RaftButton(
      tone: RaftButtonRecipeVariant.ghost,
      size: RaftButtonRecipeSize.iconLg,
      glyph: RaftGlyph.x,
      iconBuilder: (_, color) =>
          RaftIcon(RaftGlyph.x, size: icon, color: color),
      semanticLabel: raftText(context, tooltip),
      onPressed: onPressed,
      physicalHeight: box,
      visualWidth: box,
      styleBuilder: (context, state, style) => style.copyWith(
        properties: {
          ...style.properties,
          for (final corner in [
            'top-left',
            'top-right',
            'bottom-left',
            'bottom-right',
          ])
            'border-$corner-radius': CssNum(radius, 'px'),
        },
      ),
    );
  }
}

class RaftSheet extends StatelessWidget {
  const RaftSheet({
    super.key,
    required this.body,
    this.header,
    this.headerExtent = 0,
    this.headerColor,
    this.footer,
    this.padding = EdgeInsets.zero,
    this.insetBodyViewport = false,
    this.showHandle = true,
  }) : assert(header == null || headerExtent > 0, 'a header needs its height'),
       fixed = null;

  const RaftSheet.fixed({super.key, required Widget child})
    : fixed = child,
      body = const SizedBox.shrink(),
      header = null,
      headerExtent = 0,
      headerColor = null,
      footer = null,
      insetBodyViewport = false,
      showHandle = true,
      padding = EdgeInsets.zero;

  final Widget body;

  final Widget? header, footer;
  final double headerExtent;
  final Color? headerColor;
  final bool showHandle;
  final EdgeInsetsGeometry padding;
  final bool insetBodyViewport;
  final Widget? fixed;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom > 0
        ? 0.0
        : raftBottomInset(context);
    final fixed = this.fixed;
    if (fixed != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _PointerDragArea(child: RaftSheetHandle()),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottom),
              child: fixed,
            ),
          ),
        ],
      );
    }
    final controller = RaftSheetScope.maybeOf(context)?.scrollController;
    final t = RaftTokens.of(context);
    final headFill = headerColor ?? t.canvas;
    final headerSlot = header == null
        ? null
        : SizedBox(height: headerExtent, child: header);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!showHandle && headerSlot != null)
          _PointerDragArea(
            child: RaftSnappedDecoratedBox(
              decoration: BoxDecoration(color: headFill),
              paintDevicePixelRatio: RaftBorderSnap.emulatedDeviceScaleFactor
                  ? 1
                  : null,
              child: RaftSurfaceBackgroundScope(
                color: headFill.a == 1 ? headFill : null,
                child: headerSlot,
              ),
            ),
          ),
        Expanded(
          child: Padding(
            padding: insetBodyViewport ? padding : EdgeInsets.zero,
            child: CustomScrollView(
              controller: controller,
              slivers: [
                if (showHandle)
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _PinnedHeader(
                      extent: math.max(
                        RaftSheetMetrics.handleBox(t) + headerExtent,
                        RaftSheetMetrics.minDragTarget,
                      ),
                      color: RaftSheetMetrics.fill(t),
                      child: _PointerDragArea(
                        child: Column(
                          children: [const RaftSheetHandle(), ?headerSlot],
                        ),
                      ),
                    ),
                  ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: insetBodyViewport ? EdgeInsets.zero : padding,
                    child: body,
                  ),
                ),
              ],
            ),
          ),
        ),
        ?footer,
        SizedBox(height: footer == null ? 0 : bottom),
      ],
    );
  }
}

class _PinnedHeader extends SliverPersistentHeaderDelegate {
  const _PinnedHeader({
    required this.extent,
    required this.color,
    required this.child,
  });
  final double extent;
  final Color color;
  final Widget child;

  @override
  double get minExtent => extent;
  @override
  double get maxExtent => extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => ColoredBox(color: color, child: child);

  @override
  bool shouldRebuild(_PinnedHeader old) =>
      extent != old.extent || color != old.color || child != old.child;
}
