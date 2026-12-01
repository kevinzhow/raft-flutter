import 'hover_region.dart';

import 'package:flutter/material.dart';

import 'card_parts.dart' show RaftCardScope;
import 'design_primitives.dart' show RaftInteractionState, RaftInteractive;
import 'raft/ui_tokens.dart';
import 'recipe_surface.dart';
import 'recipes/card.g.dart';
import 'recipes/recipe_router.dart' show resolveRecipeClasses;
import 'recipes/recipe_runtime.dart';
import 'recipes/token_binding.dart';
import 'theme.dart';

export 'recipes/card.g.dart' show RaftCardRecipeVariant;

class RaftCard extends StatefulWidget {
  const RaftCard({
    super.key,
    required this.child,
    this.variant = RaftCardRecipeVariant.default_,
    this.padding,
    this.maxWidth,
    this.background,
    this.dialog = false,
    this.clip = false,
    this.transparentBorder = false,
    this.onTap,
    this.semanticLabel,
    this.linkUrl,
  }) : _item = false,
       selected = false,
       selectedBackground = null,
       interactive = null;

  const RaftCard.item({
    super.key,
    required this.child,
    this.selected = false,
    this.onTap,
    this.interactive,
    this.padding,
    this.background,
    this.selectedBackground,
  }) : _item = true,
       variant = RaftCardRecipeVariant.default_,
       maxWidth = null,
       dialog = false,
       clip = false,
       transparentBorder = false,
       semanticLabel = null,
       linkUrl = null;

  final Widget child;
  final RaftCardRecipeVariant variant;

  final EdgeInsets? padding;
  final double? maxWidth;

  final bool dialog;

  final Color? background;

  final Color? selectedBackground;

  final bool clip;

  final bool transparentBorder;

  final bool selected;

  final bool? interactive;

  final VoidCallback? onTap;
  final String? semanticLabel;
  final Uri? linkUrl;
  final bool _item;

  @override
  State<RaftCard> createState() => _RaftCardState();
}

class _RaftCardState extends State<RaftCard> {
  bool hovered = false;

  EdgeInsets get _padding =>
      widget.padding ??
      (widget._item
          ? const EdgeInsets.symmetric(horizontal: 16, vertical: 12)
          : widget.variant == RaftCardRecipeVariant.option
          ? const EdgeInsets.all(12)
          : EdgeInsets.zero);

  @override
  Widget build(BuildContext context) => RaftCardScope(
    variant: widget.variant,
    child: widget._item
        ? _buildItem(context)
        : widget.variant == RaftCardRecipeVariant.option
        ? _buildOption(context)
        : _buildPlain(context),
  );

  Widget _buildPlain(BuildContext context) {
    if (widget.onTap == null) return _plainSurface(context);
    return Semantics(
      container: true,
      link: widget.linkUrl != null,
      linkUrl: widget.linkUrl,
      child: RaftInteractive(
        button: widget.linkUrl == null,
        onPressed: widget.onTap,
        semanticContainer: false,
        semanticLabel: widget.semanticLabel,
        builder: _plainSurface,
      ),
    );
  }

  Widget _plainSurface(
    BuildContext context, [
    RaftInteractionState? interaction,
  ]) {
    final t = RaftTokens.of(context);
    final tokens = RaftRecipeTokens(t);
    var root = RaftCardRecipe.resolve(
      states: RaftRecipeStates({if (t.dark) RaftRecipeStates.dark}),
      tokens: tokens,
    ).root;
    if (interaction != null) {
      root = resolveRecipeClasses(
        [
          ...root.classes,
          'hover:overlay-subtle',
          'active:overlay-medium',
          'focus-visible:shadow-focus',
        ],
        t.recipeStates(
          hovered: interaction.hovered,
          pressed: interaction.pressed,
          focusVisible: interaction.focusVisible,
        ),
        tokens,
      );
    }
    final fill =
        widget.background ?? (widget.dialog ? t.colors['layer-dialog'] : null);
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: widget.maxWidth ?? double.infinity),
      child: RaftRecipeBox(
        declareSurface: true,
        style: root.withCssUsedBorderWidths(),
        tokens: tokens,
        width: double.infinity,
        padding: _padding,
        applyText: false,
        clip: widget.clip,
        decorationOverride: fill == null && !widget.transparentBorder
            ? null
            : (d) {
                final border = d.border;
                return d.copyWith(
                  color: fill ?? d.color,
                  border: widget.transparentBorder && border is Border
                      ? Border(
                          top: border.top.copyWith(color: Colors.transparent),
                          right: border.right.copyWith(
                            color: Colors.transparent,
                          ),
                          bottom: border.bottom.copyWith(
                            color: Colors.transparent,
                          ),
                          left: border.left.copyWith(color: Colors.transparent),
                        )
                      : border,
                );
              },
        child: DefaultTextStyle.merge(
          style: root.textStyle(tokens),
          child: widget.child,
        ),
      ),
    );
  }

  Widget _buildItem(BuildContext context) {
    final t = RaftTokens.of(context);
    final rt = t.recipeTokens;
    final interactive = widget.interactive ?? widget.onTap != null;
    final hover = interactive && hovered;
    if (t.option('surfaceItem.style', or: 'recipe') == 'raft') {
      final ui = t.ui;
      final base = widget.selected
          ? (widget.selectedBackground ?? ui['info-soft'])
          : (widget.background ?? ui.layerCard);
      final fill = hover && !widget.selected
          ? Color.alphaBlend(ui.fillPressed, base)
          : base;
      final root = RaftCardRecipe.resolve(
        states: t.recipeStates(),
        tokens: rt,
      ).root;
      Widget raft = RaftRecipeBox(
        declareSurface: true,
        style: root.withCssUsedBorderWidths(),
        tokens: rt,
        width: double.infinity,
        padding: _padding,
        applyText: false,
        decorationOverride: (d) => d.copyWith(color: fill),
        child: widget.child,
      );
      if (interactive) {
        raft = RaftHoverRegion(
          cursor: widget.onTap != null
              ? SystemMouseCursors.click
              : MouseCursor.defer,
          onEnter: (_) => setState(() => hovered = true),
          onExit: (_) => setState(() => hovered = false),
          child: GestureDetector(onTap: widget.onTap, child: raft),
        );
      }
      return Semantics(
        selected: widget.selected,
        button: widget.onTap != null,
        child: raft,
      );
    }
    var card = RaftCardRecipe.resolve(
      states: t.recipeStates(),
      tokens: rt,
    ).root;
    {
      final classes = [
        ...card.classes.where(
          (name) =>
              !widget.selected ||
              (name != 'bg-layer-card' && name != 'border-line-hairline'),
        ),
        if (widget.selected) ...['bg-info-soft', 'border-line-hairline'],
        if (interactive && !widget.selected) 'hover:overlay-medium',
      ];
      card = resolveRecipeClasses(classes, t.recipeStates(hovered: hover), rt);
    }

    Widget item = RaftRecipeBox(
      declareSurface: true,
      style: card,
      tokens: rt,
      width: double.infinity,
      padding: _padding,
      clip: true,
      decorationOverride: widget.selected && widget.selectedBackground != null
          ? (d) => d.copyWith(color: widget.selectedBackground)
          : widget.background != null && !widget.selected
          ? (d) => d.copyWith(
              color: hover ? t.colors['layer-panel'] : widget.background,
            )
          : null,
      child: widget.child,
    );
    if (interactive) {
      item = RaftHoverRegion(
        cursor: widget.onTap != null
            ? SystemMouseCursors.click
            : MouseCursor.defer,
        onEnter: (_) => setState(() => hovered = true),
        onExit: (_) => setState(() => hovered = false),
        child: GestureDetector(onTap: widget.onTap, child: item),
      );
    }
    return Semantics(
      selected: widget.selected,
      button: widget.onTap != null,
      child: item,
    );
  }

  Widget _buildOption(BuildContext context) {
    final t = RaftTokens.of(context);
    final rt = t.recipeTokens;
    return RaftInteractive(
      onPressed: widget.onTap,
      semanticLabel: widget.semanticLabel,
      builder: (context, state) {
        final active = state.enabled && (state.hovered || state.pressed);
        final root = RaftCardRecipe.resolve(
          variant: RaftCardRecipeVariant.option,
          states: t.recipeStates(
            hovered: state.hovered,
            pressed: state.pressed,
            focusVisible: state.focusVisible,
            disabled: !state.enabled,
          ),
          tokens: rt,
        ).root;
        return RaftRecipeBox(
          declareSurface: true,
          style: root,
          tokens: rt,
          width: double.infinity,
          padding: _padding,
          decorationOverride: (base) {
            final pressed = state.enabled && state.pressed;
            return base.copyWith(
              color: pressed ? (t.colors['layer-canvas-muted']) : base.color,
              border: (active)
                  ? Border.all(color: t.colors['line-strong']!)
                  : base.border,
              boxShadow: [
                ...[...?base.boxShadow, if (active) ...t.shadows],
                if (state.focusVisible)
                  BoxShadow(
                    color: (t.ink).withValues(alpha: .8),
                    spreadRadius: 2,
                  ),
              ],
            );
          },
          child: widget.child,
        );
      },
    );
  }
}
