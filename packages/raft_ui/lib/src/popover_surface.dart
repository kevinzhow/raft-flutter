import 'package:flutter/material.dart';

import 'tokens/tokens.dart';
import 'theme.dart';
import 'recipe_surface.dart';
import 'recipe_background_scope.dart';
import 'recipes/popover.g.dart';
import 'recipes/recipe_runtime.dart';
import 'surface_background_scope.dart';

@immutable
class RaftPopoverShadow {
  const RaftPopoverShadow(this.color, this.offset, this.blur, this.spread);
  final Color color;
  final Offset offset;
  final double blur, spread;
  double get sigma => blur / 2;
}

@immutable
class RaftPopoverSurfaceRecipe {
  const RaftPopoverSurfaceRecipe(this.tokens);
  final RaftTokens tokens;
  double get borderWidth => 0;
  double get radius => tokens.size('radius.popover', fallback: 6);

  double get ringWidth => tokens.size('stroke.popoverRing', fallback: 0);
  Color get ringColor => tokens.colors['line-seam']!;
  Color get background => tokens.popover;
  Color get borderColor => tokens.colors['line-strong']!;
  RaftShadow get _shadow => tokens.themeShadows.xl;

  Color? get topInset => _shadow.hasInset ? _shadow.inset[0].color : null;
  Color? get innerRing =>
      _shadow.inset.length > 1 ? _shadow.inset[1].color : null;

  List<RaftPopoverShadow> get cssShadows => [
    for (final l in _shadow.layers)
      if (!l.inset) RaftPopoverShadow(l.color, l.offset, l.blur, l.spread),
  ];
}

class RaftPopoverSurface extends StatelessWidget {
  const RaftPopoverSurface({
    super.key,
    required this.child,
    this.recipe,
    this.surfaceStyle,
    this.padding,
    this.snapShadowToDevicePixels = false,
  }) : _item = false,
       assert(recipe == null || surfaceStyle == null);

  const RaftPopoverSurface.item({super.key, required this.child})
    : recipe = null,
      surfaceStyle = null,
      padding = null,
      snapShadowToDevicePixels = false,
      _item = true;

  final Widget child;
  final RaftPopoverSurfaceRecipe? recipe;
  final bool _item;

  final RaftSlotStyle? surfaceStyle;

  final EdgeInsets? padding;
  final bool snapShadowToDevicePixels;
  @override
  Widget build(BuildContext context) {
    final tokens = RaftTokens.of(context);
    final style = _item
        ? RaftPopoverRecipe.resolve(
            size: RaftPopoverRecipeSize.item,
            tokens: tokens.recipeTokens,
            states: tokens.recipeStates(),
          ).content
        : surfaceStyle;
    if (style != null) {
      final rt = style.tokens ?? tokens.recipeTokens;
      return RaftRecipeBox(
        style: style,
        tokens: rt,
        clip: true,
        padding: padding,
        snapShadowToDevicePixels: snapShadowToDevicePixels,
        child: RaftRecipeBackgroundScope(
          style: style,
          tokens: rt,
          child: child,
        ),
      );
    }
    final r = recipe ?? RaftPopoverSurfaceRecipe(tokens);
    return CustomPaint(
      painter: _PopoverOutside(r),
      foregroundPainter: _PopoverInset(r),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(r.radius),
        child: Padding(
          padding: EdgeInsets.all(r.borderWidth),
          child: RaftSurfaceBackgroundScope(
            color:
                r.background.a == 1 && r.innerRing == null && r.topInset == null
                ? r.background
                : null,
            child: child,
          ),
        ),
      ),
    );
  }
}

class _PopoverOutside extends CustomPainter {
  const _PopoverOutside(this.recipe);
  final RaftPopoverSurfaceRecipe recipe;
  @override
  void paint(Canvas canvas, Size size) {
    final shape = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(recipe.radius),
    );
    for (final shadow in recipe.cssShadows.reversed) {
      final expanded = shape.inflate(shadow.spread).shift(shadow.offset);
      if (expanded.width <= 0 || expanded.height <= 0) continue;
      final paint = Paint()..color = shadow.color;
      if (shadow.sigma > 0) {
        paint.maskFilter = MaskFilter.blur(BlurStyle.normal, shadow.sigma);
      }
      canvas.drawRRect(expanded, paint);
    }
    if (recipe.ringWidth > 0) {
      canvas.drawRRect(
        shape.inflate(recipe.ringWidth),
        Paint()..color = recipe.ringColor,
      );
    }
    canvas.drawRRect(shape, Paint()..color = recipe.background);
    if (recipe.borderWidth > 0) {
      final edge = recipe.borderWidth / 2;
      canvas.drawRRect(
        shape.deflate(edge),
        Paint()
          ..color = recipe.borderColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = recipe.borderWidth,
      );
    }
  }

  @override
  bool shouldRepaint(_PopoverOutside oldDelegate) =>
      oldDelegate.recipe != recipe;
}

class _PopoverInset extends CustomPainter {
  const _PopoverInset(this.recipe);
  final RaftPopoverSurfaceRecipe recipe;
  @override
  void paint(Canvas canvas, Size size) {
    if (recipe.innerRing == null && recipe.topInset == null) return;
    final shape = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(recipe.radius),
    );
    canvas.save();
    canvas.clipRRect(shape);
    void fillOutside(RRect hole, Color color) {
      final path = Path()
        ..fillType = PathFillType.evenOdd
        ..addRect((Offset.zero & size).inflate(2))
        ..addRRect(hole);
      canvas.drawPath(path, Paint()..color = color);
    }

    if (recipe.innerRing != null) {
      fillOutside(shape.deflate(1), recipe.innerRing!);
    }
    if (recipe.topInset != null) {
      fillOutside(shape.shift(const Offset(0, 1)), recipe.topInset!);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PopoverInset oldDelegate) => oldDelegate.recipe != recipe;
}
