import 'package:flutter/widgets.dart';
import 'package:raft_theme/recipes/recipe_runtime.dart';

import 'design_primitives.dart' show RaftInteractive, RaftInteractionState;
import 'panel_layout.dart' show RaftSnappedDecoratedBox;
import 'raft/css_box.dart' show RaftBorderSnap;
import 'raft/ui_tokens.dart' show raftChromeBlend;
import 'recipe_surface.dart';
import 'recipes/message_embed.g.dart' as embed;
import 'surface_background_scope.dart';
import 'theme.dart';

enum RaftMessageEmbedSize { item, content }

TextStyle raftSlotTextStyle(
  RaftTokens t,
  RaftSlotStyle slot, {
  bool tabular = false,
}) {
  final base = slot.textStyle(t.recipeTokens);
  return raftCssText
      .merge(base)
      .copyWith(
        fontFamily: base.fontFamily ?? t.bodyFont,
        fontFamilyFallback: base.fontFamilyFallback ?? t.fontFallback,
        fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
      );
}

embed.RaftMessageEmbedRecipeStyle raftMessageEmbedSlots(
  BuildContext context, {
  RaftMessageEmbedSize? size,
  bool hovered = false,
  bool pressed = false,
  bool focusVisible = false,
  bool interactive = false,
}) {
  final t = RaftTokens.of(context);
  final states = RaftRecipeStates({
    if (t.dark) RaftRecipeStates.dark,
    if (hovered) RaftRecipeStates.hover,
    if (pressed) RaftRecipeStates.active,
    if (focusVisible) RaftRecipeStates.focusVisible,
    if (interactive) 'data-interactive=true',
  }, MediaQuery.sizeOf(context).width);
  final slots = embed.RaftMessageEmbedRecipe.resolveProps(
    {'size': size?.name},
    states: states,
    tokens: t.recipeTokens,
  );
  return embed.RaftMessageEmbedRecipeStyle(
    root: slots['root']!,
    header: slots['header']!,
    content: slots['content']!,
    footer: slots['footer']!,
  );
}

EdgeInsets raftMessageEmbedHeaderPadding(BuildContext context) =>
    raftMessageEmbedSlots(context).header.padding;

class RaftMessageEmbedFrame extends StatelessWidget {
  const RaftMessageEmbedFrame({
    super.key,
    required this.child,
    this.size,
    this.onPressed,
    this.semanticLabel,
  });

  final Widget child;
  final RaftMessageEmbedSize? size;
  final VoidCallback? onPressed;
  final String? semanticLabel;

  Widget _frame(
    BuildContext context, {
    bool hovered = false,
    bool pressed = false,
    bool focusVisible = false,
  }) {
    final t = RaftTokens.of(context);
    final root = raftMessageEmbedSlots(
      context,
      size: size,
      hovered: hovered,
      pressed: pressed,
      focusVisible: focusVisible,
      interactive: onPressed != null,
    ).root;
    final max = root.maxWidth;
    var decoration = root.decoration(t.recipeTokens);
    final tier = onPressed == null
        ? null
        : pressed
        ? 'fill-medium'
        : hovered
        ? 'fill-subtle'
        : null;
    final base = decoration.color;
    final overlay = tier == null ? null : t.colors[tier];
    if (base != null && overlay != null) {
      decoration = decoration.copyWith(color: Color.alphaBlend(overlay, base));
    }
    final fill = decoration.color;
    final border = decoration.border;
    if (fill != null && fill.a == 1 && border is Border && border.isUniform) {
      final edge = border.top;
      if (edge.style == BorderStyle.solid &&
          edge.color.a > 0 &&
          edge.color.a < 1) {
        decoration = decoration.copyWith(
          border: Border.fromBorderSide(
            edge.copyWith(color: raftChromeBlend(edge.color, fill)),
          ),
        );
      }
    }
    final frame = RaftSnappedDecoratedBox(
      decoration: decoration,
      clipBehavior: Clip.antiAlias,
      paintDevicePixelRatio: RaftBorderSnap.emulatedDeviceScaleFactor
          ? 1
          : null,
      child: RaftSurfaceBackgroundScope(
        color: fill?.a == 1 ? fill : null,
        child: child,
      ),
    );
    return Align(
      alignment: Alignment.topLeft,
      widthFactor: 1,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: max == null || max.isInfinite ? double.infinity : max,
        ),
        child: SizedBox(width: double.infinity, child: frame),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (onPressed == null) return _frame(context);
    return RaftInteractive(
      onPressed: onPressed,
      semanticLabel: semanticLabel,
      builder: (context, RaftInteractionState state) => _frame(
        context,
        hovered: state.hovered,
        pressed: state.pressed,
        focusVisible: state.focusVisible,
      ),
    );
  }
}
