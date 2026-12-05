// raft-ui `Card` (`card.recipe.ts`): the one card shell. A flat `layer-card`
// box with a `line-hairline` outline and the container radius. [RaftCard] is
// the plain shell (a panel of content, a dialog surface); [RaftCard.item] is the
// product's SurfaceListItem (the same card as a row that can be selected or
// hovered); `variant: option` is the selectable choice inside a form.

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
  /// The card root with [padding] (default none).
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
    this.selected = false,
  }) : _item = false,
       selectedBackground = null,
       interactive = null;

  /// Web `SurfaceListItem`: the card as a row with `px-4 py-3`, selectable
  /// ([selected]) and hovered when [interactive] (default: when [onTap]).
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

  /// Content padding; null is none for the plain card, `px-4 py-3` for
  /// [RaftCard.item] and 12 for `variant: option`.
  final EdgeInsets? padding;
  final double? maxWidth;

  /// The card is a dialog's surface. Web draws every dialog on raft-ui's
  /// `DialogSurface` (`bg-layer-popover`).
  /// An explicit [background] still wins.
  final bool dialog;

  /// Call-site `bg-*` override of the Card fill (on an item: of the unselected,
  /// unhovered surface, e.g. MachineAgentList `bg-layer-canvas-muted`).
  final Color? background;

  /// Item only: a call-site `bg-*` that also wins over the selected fill (the
  /// MachineAgentList bulk bar).
  final Color? selectedBackground;

  /// Call-site `overflow-hidden`: the content is clipped to the rounded box.
  final bool clip;

  /// Call-site `border-transparent`: the border keeps its width (and takes
  /// its layout space) but paints nothing.
  final bool transparentBorder;

  /// Marks the row (an item) or the card selected: `info-soft`, and a
  /// card's press shows no hover.
  final bool selected;

  /// Item only: hover affordance; defaults to `onTap != null`.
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
      selected: widget.selected,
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
          if (!widget.selected) ...[
            'hover:overlay-subtle',
            'active:overlay-medium',
          ],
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
    final fill = widget.selected
        ? t.ui['info-soft']
        : widget.background ??
              (widget.dialog ? t.colors['layer-dialog'] : null);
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
      // `hover:overlay-medium` (raft-ui 0.95.3 styles.css; renamed from press-overlay): the wash laid over the resting fill.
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
      // A user pack that opts out of `surfaceItem.style: raft`: the Card
      // classes with the `raft` style's selected fill and hover wash.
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

  /// Web ServerSelector option (`variant: option`): raft-ui `Card variant="option"` rendered as a
  /// `<button class="w-full text-left">`. The raft-ui option recipe itself has
  /// no hover, active or focus styles, so a touch client would show no response
  /// at all. This is the design-system interactive form of that card: the
  /// recipe box plus [RaftInteractive] states, with the same treatment the
  /// other interactive cards use (the [RaftCard.item] hover) and a pressed
  /// fill. The 48dp hit area comes from [RaftInteractive] on touch density.
  ///
  /// - hover: `border-line-strong shadow-raft-sm`.
  /// - pressed: filled with the muted canvas.
  /// - focus-visible: a 2px ring.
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
