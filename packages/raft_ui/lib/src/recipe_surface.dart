import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'package:raft_theme/recipes.dart' show RaftOuterShadowPainter;
export 'package:raft_theme/recipes.dart' show RaftOuterShadowPainter;

import 'control_typography.dart';
import 'css_opacity.dart';
import 'popover_shadow.dart';
import 'recipes/recipe_runtime.dart';
import 'text_scaling.dart' show RaftScaled;
import 'recipes/token_binding.dart';
import 'theme.dart';
import 'tokens/tokens.dart';
import 'raft/ui_tokens.dart' show raftChromeBlend;
import 'surface_background_scope.dart';

extension RaftRecipeBinding on RaftTokens {
  RaftRecipeTokens get recipeTokens => RaftRecipeTokens(this);

  RaftRecipeTokens get recipeSourceTokens => RaftRecipeTokens.source(this);

  RaftRecipeStates recipeStates({
    bool hovered = false,
    bool pressed = false,
    bool focusVisible = false,
    bool disabled = false,
    bool ariaDisabled = false,
    bool checked = false,
    Iterable<String> extra = const [],

    bool responsive = false,

    bool pointerCoarse = false,
  }) => RaftRecipeStates({
    if (dark) RaftRecipeStates.dark,
    if (hovered) RaftRecipeStates.hover,
    if (pressed) RaftRecipeStates.active,
    if (focusVisible) ...[
      RaftRecipeStates.focusVisible,
      RaftRecipeStates.focus,
    ],
    if (disabled) RaftRecipeStates.disabled,
    if (ariaDisabled) RaftRecipeStates.ariaDisabled,
    if (checked) RaftRecipeStates.checked,
    if (responsive && desktop) 'pointer-fine',
    if (pointerCoarse) 'pointer-coarse',
    ...extra,
  }, responsive && desktop ? viewportWidth : null);
}

const TextStyle raftCssText = TextStyle(
  leadingDistribution: TextLeadingDistribution.even,
);

extension RaftSlotPaint on RaftSlotStyle {
  RaftSlotStyle withCssUsedBorderWidths() {
    final widths = borderWidth;
    final used = <String, CssValue>{
      ...properties,
      for (final (side, width) in [
        ('top', widths.top),
        ('right', widths.right),
        ('bottom', widths.bottom),
        ('left', widths.left),
      ])
        if (width > 0)
          'border-$side-width': CssNum(
            math.max(1, width.floorToDouble()),
            'px',
          ),
    };
    return RaftSlotStyle(used, targets, classes, tokens);
  }

  RaftSlotStyle withoutTopBorder() => RaftSlotStyle(
    {...properties, 'border-top-width': const CssNum(0, 'px')},
    targets,
    classes,
    tokens,
  );

  Color? foreground(RaftTokenResolver tokens, {Color? inherited}) =>
      color?.resolve(tokens, currentColor: inherited) ?? inherited;

  TextStyle text(RaftTokenResolver tokens, {TextStyle? base}) {
    final inherited = base ?? const TextStyle();
    final own = textStyle(tokens, currentColor: inherited.color);
    var merged = raftCssText.merge(inherited).merge(own);
    final px = lineHeightPx;
    if (px != null && merged.fontSize != null) {
      merged = merged.copyWith(height: px / merged.fontSize!);
    }
    return merged.copyWith(leadingDistribution: TextLeadingDistribution.even);
  }

  List<RaftCssShadow> cssShadows(
    RaftTokenResolver tokens, {
    Color? currentColor,
  }) {
    final out = <RaftCssShadow>[];
    for (final layer in boxShadow) {
      switch (layer) {
        case RaftTokenShadow(:final token):
          final resolver = tokens;
          if (resolver is RaftRecipeTokens) {
            out.addAll(_themeShadow(resolver.tokens, token.name));
          } else {
            for (final s in tokens.shadow(token.name).reversed) {
              out.add(
                RaftCssShadow(
                  inset: false,
                  offset: s.offset,
                  blur: s.blurRadius,
                  spread: s.spreadRadius,
                  color: s.color,
                ),
              );
            }
          }
        case RaftLiteralShadow():
          out.add(
            RaftCssShadow(
              inset: layer.inset,
              offset: layer.offset,
              blur: layer.blur,
              spread: layer.spread,
              color: layer.color.resolve(tokens, currentColor: currentColor),
            ),
          );
      }
    }
    return out;
  }
}

List<RaftCssShadow> _themeShadow(RaftTokens t, String name) {
  final s = t.themeShadows;
  final css = RaftRecipeTokens.cssName(name);
  final shadow = switch (css) {
    'theme-shadow-xs' || 'shadow-raft-xs' => s.xs,
    'theme-shadow-sm' || 'shadow-raft-sm' => s.sm,
    'theme-shadow-md' || 'shadow-raft-md' => s.md,
    'theme-shadow-lg' || 'shadow-raft-lg' => s.lg,
    'theme-shadow-xl' || 'shadow-raft-xl' => s.xl,
    _ => null,
  };
  if (shadow != null) return shadow.layers;
  if (t.themeValues?.shadows.containsKey(css) ?? false) {
    return t.shadowLayers(css);
  }
  throw ArgumentError('Unknown shadow token $css');
}

double raftCssBlurRadius(double cssBlur) =>
    cssBlur <= 1 ? cssBlur / 2 : (cssBlur / 2 - .5) / .57735;

Color? raftCssColorLerp(Color? a, Color? b, double t) {
  if (a == null && b == null) return null;
  if (t == 0) return a;
  if (t == 1) return b;
  final alphaA = (a?.a ?? 0) * (1 - t);
  final alphaB = (b?.a ?? 0) * t;
  final alpha = alphaA + alphaB;
  if (alpha <= 0) return (b ?? a)!.withValues(alpha: 0);
  double channel(double? x, double? y) =>
      (((x ?? 0) * alphaA + (y ?? 0) * alphaB) / alpha).clamp(0, 1);
  return Color.from(
    alpha: alpha.clamp(0, 1),
    red: channel(a?.r, b?.r),
    green: channel(a?.g, b?.g),
    blue: channel(a?.b, b?.b),
  );
}

class RaftCssBoxDecoration extends RaftRecipeDecoration {
  const RaftCssBoxDecoration({
    super.color,
    super.border,
    super.borderRadius,
    super.boxShadow,
    super.gradient,
    super.image,
    super.backgroundBlendMode,
    super.shape,
  });

  factory RaftCssBoxDecoration.from(BoxDecoration d) => RaftCssBoxDecoration(
    color: d.color,
    border: d.border,
    borderRadius: d.borderRadius,
    boxShadow: d.boxShadow,
    gradient: d.gradient,
    image: d.image,
    backgroundBlendMode: d.backgroundBlendMode,
    shape: d.shape,
  );

  static RaftCssBoxDecoration interpolate(
    BoxDecoration? a,
    BoxDecoration? b,
    double t,
  ) {
    final d = BoxDecoration.lerp(a, b, t)!;
    if (t == 0 || t == 1) return RaftCssBoxDecoration.from(d);
    final from = a?.boxShadow ?? const <BoxShadow>[];
    final to = b?.boxShadow ?? const <BoxShadow>[];
    final shadows = <BoxShadow>[];
    for (var i = 0; i < math.max(from.length, to.length); i++) {
      final first = i < from.length ? from[i] : null;
      final last = i < to.length ? to[i] : null;
      final geometry = BoxShadow.lerp(first, last, t)!;
      shadows.add(
        geometry.copyWith(
          color: raftCssColorLerp(first?.color, last?.color, t)!,
        ),
      );
    }
    return RaftCssBoxDecoration.from(
      d.copyWith(
        color: raftCssColorLerp(a?.color, b?.color, t),
        boxShadow: shadows,
      ),
    );
  }

  @override
  BoxDecoration? lerpFrom(Decoration? a, double t) =>
      a == null || a is BoxDecoration
      ? interpolate(a as BoxDecoration?, this, t)
      : null;

  @override
  BoxDecoration? lerpTo(Decoration? b, double t) =>
      b == null || b is BoxDecoration
      ? interpolate(this, b as BoxDecoration?, t)
      : null;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) =>
      _CssBoxPainter(this, onChanged);
}

class _CssBoxPainter extends BoxPainter {
  _CssBoxPainter(this.decoration, VoidCallback? onChanged)
    : surface = RaftRecipeDecoration(
        color: decoration.color,
        border: decoration.border,
        borderRadius: decoration.borderRadius,
        gradient: decoration.gradient,
        image: decoration.image,
        backgroundBlendMode: decoration.backgroundBlendMode,
        shape: decoration.shape,
      ).createBoxPainter(onChanged),
      super(onChanged);

  final RaftCssBoxDecoration decoration;
  final BoxPainter surface;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    RaftOuterShadowPainter(
      decoration.boxShadow ?? const [],
      decoration.borderRadius?.resolve(configuration.textDirection) ??
          BorderRadius.zero,
      circle: decoration.shape == BoxShape.circle,
    ).paint(canvas, configuration.size!);
    canvas.restore();
    surface.paint(canvas, offset, configuration);
  }

  @override
  void dispose() {
    surface.dispose();
    super.dispose();
  }
}

class RaftRecipeBox extends StatelessWidget {
  const RaftRecipeBox({
    super.key,
    required this.style,
    required this.tokens,
    this.child,
    this.width,
    this.height,
    this.padding,
    this.alignment,
    this.clip = false,
    this.applyText = true,
    this.growWithText,
    this.applyOpacity = true,
    this.opacityCompositing = RaftOpacityCompositing.layer,
    this.applyTransform = true,
    this.decorationOverride,
    this.overflowCenter = false,
    this.controlLabel = false,
    this.declareSurface = false,
    this.compositeSharpStickerEdge = false,
    this.snapShadowToDevicePixels = false,
  });

  final bool controlLabel;

  final bool declareSurface;

  final bool compositeSharpStickerEdge;
  final bool snapShadowToDevicePixels;

  final bool overflowCenter;

  final RaftSlotStyle style;
  final RaftTokenResolver tokens;
  final Widget? child;

  final double? width, height;
  final EdgeInsets? padding;
  final AlignmentGeometry? alignment;
  final bool clip;
  final bool applyText, applyOpacity, applyTransform;

  final bool? growWithText;
  final RaftOpacityCompositing opacityCompositing;
  final BoxDecoration Function(BoxDecoration)? decorationOverride;

  @override
  Widget build(BuildContext context) {
    final inherited = DefaultTextStyle.of(context).style;
    var textStyle = style.text(tokens, base: inherited);
    if (controlLabel) textStyle = RaftControlTypography.of(context, textStyle);
    final current = textStyle.color;
    final layers = style.cssShadows(tokens, currentColor: current);
    final background = style.backgroundColor?.resolve(
      tokens,
      currentColor: current,
    );
    final overlay = _uniformBackgroundImage(
      style['background-image'],
      tokens,
      current,
    );
    final originalBorder = style.border(tokens, currentColor: current);
    BoxDecoration decoration = RaftRecipeDecoration(
      cssGeometry: true,
      color: background == null || overlay == null
          ? overlay ?? background
          : background.a == 1
          ? raftChromeBlend(overlay, background)
          : Color.alphaBlend(overlay, background),
      border: originalBorder,
      borderRadius: style.borderRadius,
      boxShadow: [
        for (final l in layers.reversed)
          if (!l.inset)
            BoxShadow(
              color: l.color,
              offset: l.offset,
              blurRadius: raftCssBlurRadius(l.blur),
              spreadRadius: l.spread,
            ),
      ],
    );
    final sourceOuterShadows = decoration.boxShadow;
    if (decorationOverride != null) {
      decoration = decorationOverride!(decoration);
    }
    final fill = decoration.color;
    final hasOverlay = [style.before, style.after].any(
      (slot) =>
          slot != null &&
          (switch (slot['background-image']) {
                null || CssKeyword(value: 'none') => false,
                _ => true,
              } ||
              (slot.backgroundColor?.resolve(tokens, currentColor: current).a ??
                      0) >
                  0),
    );
    final plainImage = switch (style['background-image']) {
      null || CssKeyword(value: 'none') => true,
      _ => overlay != null,
    };
    final uniformSurface =
        (style.opacity ?? 1) == 1 &&
        plainImage &&
        decoration.image == null &&
        decoration.gradient == null &&
        decoration.backgroundBlendMode == null &&
        !layers.any((l) => l.inset && l.color.a > 0) &&
        !hasOverlay;
    final ownedSurface = uniformSurface && fill?.a == 1 ? fill : null;
    final unpainted =
        uniformSurface &&
        (fill?.a == 0 || (fill == null && style['background-color'] == null));
    final backdrop = RaftSurfaceBackgroundScope.of(context);
    final borderBackdrop = ownedSurface ?? (unpainted ? backdrop : null);
    final border = decoration.border;
    if (declareSurface &&
        backdrop?.a == 1 &&
        borderBackdrop != null &&
        border is Border &&
        originalBorder is Border) {
      BorderSide side(String name, BorderSide actual, BorderSide original) {
        final ink = style['border-$name-color'];
        return ink is CssVar &&
                ink.token != null &&
                ink.fallback == null &&
                actual == original &&
                actual.width > 0 &&
                actual.style != BorderStyle.none &&
                actual.color.a > 0 &&
                actual.color.a < 1
            ? actual.copyWith(
                color: raftChromeBlend(actual.color, borderBackdrop),
              )
            : actual;
      }

      decoration = decoration.copyWith(
        border: Border(
          top: side('top', border.top, originalBorder.top),
          right: side('right', border.right, originalBorder.right),
          bottom: side('bottom', border.bottom, originalBorder.bottom),
          left: side('left', border.left, originalBorder.left),
        ),
      );
    }
    final outerShadows = decoration.boxShadow ?? const <BoxShadow>[];
    final floatingPopover =
        snapShadowToDevicePixels &&
        identical(decoration.boxShadow, sourceOuterShadows) &&
        style.classes.contains('rounded-container') &&
        style.classes.contains('bg-layer-popover') &&
        style.classes.contains('shadow-float');
    final preciseStickerEdge =
        compositeSharpStickerEdge &&
        ownedSurface != null &&
        backdrop?.a == 1 &&
        identical(decoration.boxShadow, sourceOuterShadows) &&
        style.boxShadow.every(
          (s) =>
              s is RaftLiteralShadow &&
              (s.color.resolve(tokens, currentColor: current).a == 0 ||
                  (!s.inset &&
                      s.color is RaftTokenColor &&
                      (s.color as RaftTokenColor).token.name == 'stickerEdge' &&
                      (s.color as RaftTokenColor).fallback == null)),
        );
    decoration = RaftRecipeDecoration(
      cssGeometry: true,
      color: decoration.color,
      border: decoration.border,
      borderRadius: decoration.borderRadius,
      shape: decoration.shape,
      image: decoration.image,
      gradient: decoration.gradient,
      backgroundBlendMode: decoration.backgroundBlendMode,
    );
    final inset = [
      for (final l in layers)
        if (l.inset) l,
    ];
    final before = style.before;
    final sheen = before?['background-image'];
    Widget? content = child;
    if (content != null && applyText) {
      content = DefaultTextStyle(
        style: textStyle,
        child: IconTheme.merge(
          data: IconThemeData(color: current),
          child: content,
        ),
      );
    }
    if (declareSurface && content != null) {
      content = RaftSurfaceBackgroundScope(
        color: unpainted ? backdrop : ownedSurface,
        child: content,
      );
    }
    final radius =
        decoration.borderRadius?.resolve(Directionality.of(context)) ??
        BorderRadius.zero;
    final w = width ?? style.width;
    final h = height ?? style.height;
    final grows =
        h != null && (growWithText ?? applyText) && RaftScaled.grows(context);
    if (content != null && h != null && overflowCenter && !grows) {
      content = RaftCssOverflowY(child: content);
    }
    Widget box = Container(
      width: w,
      height: grows ? null : h,
      constraints: BoxConstraints(
        minWidth: style.minWidth ?? 0,
        minHeight: grows
            ? math.max(style.minHeight ?? 0, h)
            : style.minHeight ?? 0,
        maxWidth: style.maxWidth ?? double.infinity,
        maxHeight: style.maxHeight ?? double.infinity,
      ),
      alignment: alignment,
      padding: padding ?? style.padding,
      decoration: inset.isEmpty && sheen == null
          ? decoration
          : RaftLayeredDecoration(
              decoration,
              inset,
              radius,
              sheen == null ? null : _sheenGradient(sheen),
              decoration.border?.dimensions.resolve(TextDirection.ltr) ??
                  EdgeInsets.zero,
            ),
      clipBehavior: clip ? Clip.antiAlias : Clip.none,
      child: content,
    );
    {
      final paintedChild = box;
      final dpr = MediaQuery.devicePixelRatioOf(context);
      final shadowRadius =
          decoration.borderRadius?.resolve(TextDirection.ltr) ??
          BorderRadius.zero;
      Offset? origin(BuildContext paintContext) {
        final render = paintContext.findRenderObject();
        if (render is! RenderBox || !render.attached) return null;
        final matrix = render.getTransformTo(null).storage;
        for (var index = 0; index < 16; index++) {
          if (index == 12 || index == 13) continue;
          if (matrix[index] != (index % 5 == 0 ? 1 : 0)) return null;
        }
        final offset = Offset(matrix[12], matrix[13]);
        return offset.isFinite ? offset : null;
      }

      box = Builder(
        builder: (paintContext) => CustomPaint(
          painter: floatingPopover
              ? RaftPopoverShadowPainter(
                  outerShadows,
                  shadowRadius,
                  devicePixelRatio: dpr,
                  origin: () => origin(paintContext),
                )
              : RaftOuterShadowPainter(
                  outerShadows,
                  shadowRadius,
                  circle: decoration.shape == BoxShape.circle,
                  cssGeometry: true,
                  opaqueBackdrop: preciseStickerEdge ? backdrop : null,
                  compositeOnOpaque: preciseStickerEdge
                      ? raftChromeBlend
                      : null,
                  devicePixelRatio: dpr,
                  pixelAligned: () {
                    final offset = origin(paintContext);
                    if (offset == null) return false;
                    final render =
                        paintContext.findRenderObject()! as RenderBox;
                    return [
                      offset.dx * dpr,
                      offset.dy * dpr,
                      render.size.width * dpr,
                      render.size.height * dpr,
                    ].every((v) => (v - v.round()).abs() < 1e-7);
                  },
                ),
          child: paintedChild,
        ),
      );
    }
    if (applyTransform) {
      final translate = style.translate ?? Offset.zero;
      final scale = style.scale ?? 1;
      {
        box = Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..translateByDouble(translate.dx, translate.dy, 0, 1)
            ..scaleByDouble(scale, scale, 1, 1),
          child: box,
        );
      }
    }
    final opacity = style.opacity;
    if (applyOpacity) {
      box = switch (opacityCompositing) {
        RaftOpacityCompositing.layer => Opacity(
          opacity: opacity ?? 1,
          child: box,
        ),
        RaftOpacityCompositing.alphaFilter => RaftCssOpacity(
          opacity: opacity ?? 1,
          child: box,
        ),
      };
    }
    return box;
  }
}

Color? _uniformBackgroundImage(
  CssValue? image,
  RaftTokenResolver tokens,
  Color? currentColor,
) {
  if (image case CssFunction(name: 'linear-gradient', :final args)
      when args.length == 2) {
    final first = RaftColorRef.fromCss(args[0]);
    final second = RaftColorRef.fromCss(args[1]);
    if (first == null || second == null) return null;
    final color = first.resolve(tokens, currentColor: currentColor);
    if (color != second.resolve(tokens, currentColor: currentColor)) {
      return null;
    }
    return color;
  }
  return null;
}

Gradient? _sheenGradient(CssValue v) {
  final text = v.toString();
  if (!text.startsWith('linear-gradient')) return null;
  final stop = RegExp(
    r'oklab\(([\d.]+)%\s+0\s+0\s*/\s*([\d.]+)%\)\s*([\d.]+)%',
  );
  final stops = stop.allMatches(text).toList();
  if (stops.length < 2) return null;
  final ls = [for (final m in stops) double.parse(m.group(1)!) / 100];
  final as = [for (final m in stops) double.parse(m.group(2)!) / 100];
  final ps = [for (final m in stops) double.parse(m.group(3)!) / 100];
  const n = 16;
  final colors = <Color>[];
  final positions = <double>[];
  for (var i = 0; i < stops.length - 1; i++) {
    for (var k = 0; k <= n; k++) {
      if (i > 0 && k == 0) continue;
      final f = k / n;
      final alpha = as[i] + (as[i + 1] - as[i]) * f;
      final premult =
          ls[i] * as[i] + (ls[i + 1] * as[i + 1] - ls[i] * as[i]) * f;
      final l = alpha == 0 ? (as[i] == 0 ? ls[i + 1] : ls[i]) : premult / alpha;
      final c = _oklabLToSrgb(l);
      colors.add(Color.fromRGBO(c, c, c, alpha));
      positions.add(ps[i] + (ps[i + 1] - ps[i]) * f);
    }
  }
  return LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: colors,
    stops: positions,
  );
}

int _oklabLToSrgb(double l) {
  final lin = l * l * l;
  final c = lin <= .0031308
      ? 12.92 * lin
      : 1.055 * math.pow(lin, 1 / 2.4) - .055;
  return (c * 255).round().clamp(0, 255);
}

class RaftLayeredDecoration extends Decoration {
  const RaftLayeredDecoration(
    this.base,
    this.layers,
    this.radius,
    this.sheen,
    this.border,
  );
  final BoxDecoration base;
  final List<RaftCssShadow> layers;
  final BorderRadius radius;
  final Gradient? sheen;
  final EdgeInsets border;
  @override
  EdgeInsetsGeometry get padding => base.padding;
  @override
  bool hitTest(Size size, Offset position, {TextDirection? textDirection}) =>
      base.hitTest(size, position, textDirection: textDirection);
  @override
  Path getClipPath(Rect rect, TextDirection textDirection) =>
      base.getClipPath(rect, textDirection);
  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) =>
      _InsetPainter(this, onChanged);
}

class _InsetPainter extends BoxPainter {
  _InsetPainter(this.d, VoidCallback? onChanged)
    : fill = RaftRecipeDecoration(
        color: d.base.color,
        borderRadius: d.base.borderRadius,
        shape: d.base.shape,
      ).createBoxPainter(onChanged),
      super(onChanged);
  final RaftLayeredDecoration d;
  final BoxPainter fill;
  @override
  void dispose() {
    fill.dispose();
    super.dispose();
  }

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size!;
    fill.paint(canvas, offset, configuration);
    final radius = raftCssRadiusForBox(
      d.radius,
      offset & size,
      configuration.textDirection,
    );
    final outer = radius.toRRect(offset & size);
    if (d.sheen != null) {
      canvas.drawRRect(
        outer,
        Paint()..shader = d.sheen!.createShader(offset & size),
      );
    }
    final paddingBox = d.border.deflateRect(offset & size);
    final bw = math.max(d.border.top, d.border.left);
    Radius shrink(Radius r) => Radius.circular(math.max(0, r.x - bw));
    final inner = RRect.fromRectAndCorners(
      paddingBox,
      topLeft: shrink(radius.topLeft),
      topRight: shrink(radius.topRight),
      bottomLeft: shrink(radius.bottomLeft),
      bottomRight: shrink(radius.bottomRight),
    );
    for (final l in d.layers.reversed) {
      canvas.save();
      canvas.clipRRect(inner);
      final hole = inner.shift(l.offset).deflate(l.spread);
      final path = Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(inner.outerRect.inflate(l.blur + l.spread.abs() + 20))
        ..addRRect(hole);
      final paint = Paint()..color = l.color;
      if (l.blur > 0) {
        paint.maskFilter = MaskFilter.blur(BlurStyle.normal, l.blurSigma);
      }
      canvas.drawPath(path, paint);
      canvas.restore();
    }
    d.base.border?.paint(
      canvas,
      offset & size,
      shape: d.base.shape,
      borderRadius: d.base.borderRadius == null ? null : radius,
    );
  }
}

class RaftCssOverflowY extends SingleChildRenderObjectWidget {
  const RaftCssOverflowY({super.key, super.child});
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderCssOverflowY();
}

class _RenderCssOverflowY extends RenderShiftedBox {
  _RenderCssOverflowY() : super(null);

  @override
  void performLayout() {
    final c = constraints;
    final child = this.child;
    if (child == null) {
      size = c.smallest;
      return;
    }
    child.layout(
      BoxConstraints(minWidth: c.minWidth, maxWidth: c.maxWidth),
      parentUsesSize: true,
    );
    size = c.constrain(Size(child.size.width, child.size.height));
    final data = child.parentData! as BoxParentData;
    data.offset = Offset(0, (size.height - child.size.height) / 2);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final child = this.child;
    if (child == null) return constraints.smallest;
    final size = child.getDryLayout(
      BoxConstraints(
        minWidth: constraints.minWidth,
        maxWidth: constraints.maxWidth,
      ),
    );
    return constraints.constrain(size);
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      child?.getMinIntrinsicWidth(double.infinity) ?? 0;
  @override
  double computeMaxIntrinsicWidth(double height) =>
      child?.getMaxIntrinsicWidth(double.infinity) ?? 0;
  @override
  double computeMinIntrinsicHeight(double width) =>
      child?.getMinIntrinsicHeight(width) ?? 0;
  @override
  double computeMaxIntrinsicHeight(double width) =>
      child?.getMaxIntrinsicHeight(width) ?? 0;
}
