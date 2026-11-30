import 'recipe_surface.dart';
import 'recipes/banner.g.dart';
import 'recipes/recipe_runtime.dart';
import 'theme.dart';

RaftBannerRecipeStyle raftBannerSlots(
  RaftTokens t,
  RaftBannerRecipeStyle source,
  RaftBannerRecipeSize size,
  RaftBannerRecipeStatus status, {
  bool hasButton = false,
}) {
  final foreground = t.colors['foreground-banner-body'] ?? t.muted;
  final callout = t.typeSlot('callout');
  final bodySize = callout.fontSize;
  final bodyLine = callout.lineHeight;
  final desc = {
    ...source.description.properties,
    'color': CssColor(foreground.toARGB32(), null, foreground),
    'font-size': CssNum(bodySize, 'px'),
    'line-height': CssNum(bodyLine, 'px'),
  };
  final root = {...source.root.properties};
  final color = t.colors['line-banner'] ?? t.line;
  final border = t.size('stroke.bannerBorder', fallback: 0);
  final ring = t.size('stroke.bannerRing', fallback: 0);
  final fill =
      t.colors[switch (status) {
        RaftBannerRecipeStatus.destructive => 'layer-banner-destructive',
        RaftBannerRecipeStatus.warning => 'layer-banner-warning',
        RaftBannerRecipeStatus.info => 'layer-banner-info',
        RaftBannerRecipeStatus.success => 'layer-banner-success',
        _ => 'fill-muted',
      }]!;
  root['background-color'] = CssColor(fill.toARGB32(), null, fill);
  final inlinePad = switch (size) {
    RaftBannerRecipeSize.sm => 12.0,
    RaftBannerRecipeSize.lg => 16.0,
    _ => t.size('space.bannerInline', fallback: 12),
  };
  final blockPad = switch (size) {
    // `has-[>banner-action,>banner-close]:py-[calc((--banner-button - 1lh)/2 + 4px)]`
    RaftBannerRecipeSize.sm =>
      hasButton ? ((t.desktop ? 34 : 32) - bodyLine) / 2 + 4 : 8.0,
    RaftBannerRecipeSize.lg => 14.0,
    _ => 12.0,
  };
  for (final side in ['top', 'right', 'bottom', 'left']) {
    root['border-$side-width'] = CssNum(border, 'px');
    root['border-$side-style'] = const CssKeyword('solid');
    root['border-$side-color'] = CssColor(color.toARGB32(), null, color);
    root['padding-$side'] = CssNum(
      side == 'left' || side == 'right' ? inlinePad : blockPad,
      'px',
    );
  }
  final radius = CssNum(t.size('radius.banner', fallback: 4), 'px');
  for (final corner in [
    'top-left',
    'top-right',
    'bottom-left',
    'bottom-right',
  ]) {
    root['border-$corner-radius'] = radius;
  }
  root['column-gap'] = CssNum(
    size == RaftBannerRecipeSize.sm
        ? 8
        : t.size('space.bannerGap', fallback: 8),
    'px',
  );
  root['font-size'] = CssNum(bodySize, 'px');
  root['line-height'] = CssNum(bodyLine, 'px');
  root['letter-spacing'] = CssNum(
    t.size('type.bannerBody.tracking', fallback: 0),
    'px',
  );
  if (ring > 0) {
    root['box-shadow'] = CssSeq([
      const CssKeyword('inset'),
      const CssNum(0),
      const CssNum(0),
      const CssNum(0),
      CssNum(ring, 'px'),
      CssColor(color.toARGB32(), null, color),
    ]);
  }
  return RaftBannerRecipeStyle(
    root: RaftSlotStyle(
      root,
      source.root.targets,
      source.root.classes,
      t.recipeTokens,
    ),
    title: source.title,
    description: RaftSlotStyle(
      desc,
      source.description.targets,
      source.description.classes,
      t.recipeTokens,
    ),
    action: source.action,
    close: source.close,
  );
}
