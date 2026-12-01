import 'package:flutter/material.dart';

import '../control_typography.dart';
import '../design_primitives.dart';
import '../icons.dart';
import '../recipe_surface.dart';
import '../recipes/badge.g.dart';
import '../recipes/recipe_runtime.dart';
import '../text_scaling.dart' show RaftChrome;
import '../theme.dart';
import '../tokens/tokens.dart';
import 'avatar.dart' show raftStickerEdge;
import 'css_box.dart';
import 'text_baseline.dart';
import 'ui_tokens.dart';

const Color _clearFill = Color(0x00000000);

@immutable
class RaftBadgeColors {
  const RaftBadgeColors({
    required this.fill,
    required this.foreground,
    this.ink,
    this.edge,
    this.hairline,
  });

  final Color fill;
  final Color foreground;

  final Color? ink, edge;

  final Color? hairline;

  static RaftBadgeColors resolve(
    RaftUiColors ui,
    RaftBadgeRecipeAppearance appearance,
    RaftBadgeRecipeVariant variant, {
    bool hovered = false,
    bool disabled = false,
  }) {
    const clear = _clearFill;
    if (disabled) {
      return RaftBadgeColors(
        fill: ui.fillMuted,
        foreground: ui.foregroundDisabled,
      );
    }
    Color over(Color fill, Color pressed) =>
        hovered ? Color.alphaBlend(pressed, fill) : fill;
    Color opaque(Color c) => c.a < 1 ? raftChromeBlend(c, ui.layerCanvas) : c;
    switch (appearance) {
      case RaftBadgeRecipeAppearance.solid:
        final fill = switch (variant) {
          RaftBadgeRecipeVariant.default_ ||
          RaftBadgeRecipeVariant.you ||
          RaftBadgeRecipeVariant.busy => ui.stickerPaper,
          RaftBadgeRecipeVariant.muted => ui.inactive,
          RaftBadgeRecipeVariant.primary => ui.brand,
          RaftBadgeRecipeVariant.information => ui.info,
          RaftBadgeRecipeVariant.accent => ui.attention,
          RaftBadgeRecipeVariant.success => ui.success,
          RaftBadgeRecipeVariant.warning => ui.warning,
          RaftBadgeRecipeVariant.danger => ui.danger,
        };
        return RaftBadgeColors(
          fill: over(fill, ui.stickerPressed),
          foreground: ui.stickerInk,
          ink: ui.stickerInk,
          edge: raftStickerEdge(ui),
        );
      case RaftBadgeRecipeAppearance.soft:
        final fill = switch (variant) {
          RaftBadgeRecipeVariant.default_ ||
          RaftBadgeRecipeVariant.you ||
          RaftBadgeRecipeVariant.busy => opaque(ui.fillMuted),
          RaftBadgeRecipeVariant.muted => opaque(ui['inactive-soft']),
          RaftBadgeRecipeVariant.primary => opaque(ui['brand-soft']),
          RaftBadgeRecipeVariant.information => opaque(ui['info-soft']),
          RaftBadgeRecipeVariant.accent => opaque(ui['attention-soft']),
          RaftBadgeRecipeVariant.success => opaque(ui['success-soft']),
          RaftBadgeRecipeVariant.warning => opaque(ui['warning-soft']),
          RaftBadgeRecipeVariant.danger => opaque(ui['danger-soft']),
        };
        return RaftBadgeColors(
          fill: over(fill, ui.fillPressed),
          foreground: ui.foreground,
        );
      case RaftBadgeRecipeAppearance.outline:
        final foreground = switch (variant) {
          RaftBadgeRecipeVariant.primary => ui['brand-strong'],
          RaftBadgeRecipeVariant.information => ui['info-strong'],
          RaftBadgeRecipeVariant.accent => ui['attention-strong'],
          RaftBadgeRecipeVariant.success => ui['success-strong'],
          RaftBadgeRecipeVariant.warning => ui['warning-strong'],
          RaftBadgeRecipeVariant.danger => ui['danger-strong'],
          _ => ui.foregroundMuted,
        };
        final backdrop = hovered
            ? Color.alphaBlend(ui.fillPressed, ui.layerCanvas)
            : ui.layerCanvas;
        Color opaqueOver(Color c) => c.a < 1 ? raftChromeBlend(c, backdrop) : c;
        return RaftBadgeColors(
          fill: hovered ? ui.fillPressed : clear,
          foreground: opaqueOver(foreground),
          hairline: opaqueOver(ui.lineHairline),
        );
    }
  }
}

enum RaftBadgeStateVariant {
  you,
  busy;

  String get css => name;
}

class RaftBadge extends StatelessWidget {
  const RaftBadge({
    super.key,
    this.label = '',
    this.appearance = RaftBadgeRecipeAppearance.solid,
    this.variant = RaftBadgeRecipeVariant.default_,
    this.leading,
    this.trailing,
    this.glyph,
    this.glyphSize,
    this.onPressed,
    this.disabled = false,
    this.foreground,
    this.radius,
    this.center = false,
    this.fontFamily,
    this.semanticLabel,
    this.fill,
    this.wrap = false,
    this.stateVariant,
  });

  final RaftBadgeStateVariant? stateVariant;

  final String label;
  final RaftBadgeRecipeAppearance appearance;
  final RaftBadgeRecipeVariant variant;
  final Widget? leading;

  final Widget? trailing;

  final RaftGlyph? glyph;

  final double? glyphSize;

  final VoidCallback? onPressed;

  final bool disabled;

  final Color? foreground;
  final double? radius;
  final bool center;

  final String? fontFamily;

  final String? semanticLabel;

  final Color? fill;

  final bool wrap;

  @override
  Widget build(BuildContext context) {
    final interactive = onPressed != null && !disabled;
    if (onPressed == null) return _body(context, hovered: false);
    return RaftInteractive(
      onPressed: disabled ? null : onPressed,
      semanticLabel: semanticLabel,
      builder: (context, st) =>
          _body(context, hovered: (st.hovered || st.pressed) && interactive),
    );
  }

  Widget _body(BuildContext context, {required bool hovered}) {
    final t = RaftTokens.of(context);
    final ui = t.ui;
    final solid = appearance == RaftBadgeRecipeAppearance.solid;
    final outline = appearance == RaftBadgeRecipeAppearance.outline;
    var colors = RaftBadgeColors.resolve(
      ui,
      appearance,
      variant,
      hovered: hovered,
      disabled: disabled,
    );
    final RaftSlotStyle? recipe = RaftBadgeRecipe.resolveProps(
      {
        'appearance': appearance.css,
        'variant': stateVariant?.css ?? variant.css,
      },
      states: t.recipeStates(responsive: true),
      tokens: t.recipeTokens,
    )['root'];
    if (recipe != null && stateVariant != null && !outline && !disabled) {
      final wash = recipe.backgroundColor?.resolve(t.recipeTokens);
      final base = wash == null
          ? _clearFill
          : (wash.a < 1 ? raftChromeBlend(wash, ui.layerCanvas) : wash);
      colors = RaftBadgeColors(
        fill: hovered && wash != null
            ? Color.alphaBlend(solid ? ui.stickerPressed : ui.fillPressed, base)
            : base,
        foreground: colors.foreground,
        ink: colors.ink,
        edge: colors.edge,
      );
    }
    final fill = this.fill != null && !disabled && !solid && !outline
        ? this.fill!
        : colors.fill;
    final fg = foreground != null && !disabled
        ? foreground!
        : colors.foreground;
    final mono = outline || (solid && variant == RaftBadgeRecipeVariant.accent);
    var style = t.scale(
      mono ? RaftTypeScale.monoMeta : RaftTypeScale.caption,
      weight: solid
          ? FontWeight.w700
          : outline
          ? FontWeight.w400
          : FontWeight.w600,
      mono: mono,
      color: fg,
    );
    if (solid) {
      style = style.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      );
    }
    if (fontFamily != null) {
      style = style.copyWith(
        fontFamily: fontFamily,
        fontFamilyFallback: const [],
      );
    }
    style = RaftControlTypography.of(context, style);
    final iconSize = glyphSize ?? (solid ? 13.0 : 14.0);
    final baselineShift = raftBaselineShift(
      mono ? RaftFontMetrics.spaceMono : RaftFontMetrics.spaceGrotesk,
      12,
      16,
    );
    final children = <Widget>[
      if (leading != null) leading!,
      if (glyph != null) RaftIcon(glyph!, size: iconSize, color: fg),
      if (label.isNotEmpty)
        Flexible(
          child: RaftBaselineShift(
            dy: baselineShift,
            child: Text(
              label,
              maxLines: wrap ? null : 1,
              softWrap: wrap,
              overflow: wrap ? TextOverflow.visible : TextOverflow.clip,
              textScaler: RaftChrome.boundedScalerOf(context),
              style: style,
            ),
          ),
        ),
      if (trailing != null) trailing!,
    ];
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          children[i],
        ],
      ],
    );
    final ringed = solid && !disabled;
    final box = RaftCssBox(
      radius:
          radius ??
          recipe?.borderRadius?.topLeft.x ??
          (solid
              ? t.size('radius.sticker', fallback: 4)
              : t.size('radius.chip', fallback: 6)),
      fill: fill,
      insetRingWidth: ringed ? 1.5 : (outline && !disabled ? 1 : 0),
      insetRingColor: ringed ? colors.ink : colors.hairline,
      rings: ringed && colors.edge != null
          ? [RaftRing(1.5, colors.edge!)]
          : const [],
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: DefaultTextStyle.merge(
        style: style,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: solid ? 8 : 0,
            minHeight: recipe?.height ?? (solid ? 20 : 22),
          ),
          child: Center(widthFactor: 1, heightFactor: 1, child: row),
        ),
      ),
    );
    return semanticLabel == null
        ? box
        : Semantics(label: semanticLabel, image: onPressed == null, child: box);
  }
}
