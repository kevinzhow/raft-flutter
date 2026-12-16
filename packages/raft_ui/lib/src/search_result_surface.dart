import 'package:flutter/material.dart';

import 'raft/ui_tokens.dart';

import 'design_primitives.dart';
import 'interaction.dart';
import 'page_recipes.dart';
import 'recipe_surface.dart';
import 'recipes/button_variants.g.dart';
import 'recipes/recipe_runtime.dart';
import 'recipes/search_entity.g.dart';
import 'recipes/search_message.g.dart';
import 'text_scaling.dart';
import 'theme.dart';

/// Interactive SearchEntityResult / SearchMessageResult recipe surface.
/// Business identity and navigation stay with the consumer.
class RaftSearchResultSurface extends StatelessWidget {
  const RaftSearchResultSurface({
    super.key,
    required this.child,
    required this.onPressed,
    this.entity = false,
    this.selected = false,
    this.nested = false,
    this.first = false,
    this.pageLayout = false,
  });

  final Widget child;
  final VoidCallback onPressed;
  final bool entity, selected, nested, pageLayout;

  /// First child of a thread card: no divider above it.
  final bool first;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return RaftInteractive(
      onPressed: onPressed,
      selected: selected,
      builder: (context, interaction) {
        final states = t.recipeStates(
          hovered: interaction.hovered,
          pressed: interaction.pressed,
          focusVisible: interaction.focusVisible,
          extra: [
            if (selected) 'data-selected=true',
            if (nested) 'data-nested=true',
          ],
        );
        if (t.option('searchResult.selection', or: 'card') == 'flat') {
          final compact =
              (pageLayout || entity) && t.desktop ||
              entity && RaftInteraction.of(context).touch;
          final recipe = RaftSearchRecipe(t, mobile: false);
          final radius = BorderRadius.circular(recipe.cardRadius);
          final selection = pageLayout
              ? raftChromeBlend(t.ui['brand-soft'], t.ui.layerCanvas)
              : t.ui['brand-soft'];
          return Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            padding: EdgeInsets.symmetric(
              horizontal: pageLayout ? recipe.pageInset - 8 : 12,
              vertical: compact ? 8 : 12,
            ),
            decoration: BoxDecoration(
              borderRadius: radius,
              color: selected
                  ? selection
                  : interaction.hovered
                  ? t.ui.fillPressed
                  : null,
            ),
            foregroundDecoration: interaction.focusVisible
                ? BoxDecoration(
                    border: Border.all(color: t.ui.foreground, width: 2),
                    borderRadius: radius,
                  )
                : null,
            child: child,
          );
        }
        final style = entity
            ? RaftSearchEntityRecipe.resolve(
                states: states,
                tokens: t.recipeTokens,
              ).entity
            : RaftSearchMessageRecipe.resolve(
                states: states,
                tokens: t.recipeTokens,
              ).message;
        return RaftRecipeBox(
          // Chromium paints a hairline (`border-[0.5px]`) as 1px.
          style: first
              ? style.withCssUsedBorderWidths().withoutTopBorder()
              : style.withCssUsedBorderWidths(),
          tokens: t.recipeTokens,
          child: child,
        );
      },
    );
  }
}

/// TasksPanel filter Button: sm recipe, with the product's `box-border
/// h-8 min-h-8 gap-2 py-0` overrides. The recipe retains its sm inline padding.
class RaftTaskFilterButton extends StatelessWidget {
  const RaftTaskFilterButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.selected = false,
  });
  final Widget child;
  final VoidCallback? onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return RaftInteractive(
      onPressed: onPressed,
      selected: selected,
      builder: (context, state) {
        final root = RaftButtonRecipe.resolve(
          size: RaftButtonRecipeSize.sm,
          variant: selected
              ? RaftButtonRecipeVariant.primary
              : RaftButtonRecipeVariant.outline,
          states: t.recipeStates(
            hovered: state.hovered,
            pressed: state.pressed,
            focusVisible: state.focusVisible,
            disabled: !state.enabled,
          ),
          tokens: t.recipeTokens,
        ).root;
        final height = RaftScaled.extent(context, RaftMetrics.buttonMd);
        final slot = RaftSlotStyle(
          {
            ...root.properties,
            // 32px at the default text size (Web), grown with larger text so
            // the label keeps room above and below (Dynamic Type contract).
            'height': CssNum(height, 'px'),
            'min-height': CssNum(height, 'px'),
            'padding-top': const CssNum(0, 'px'),
            'padding-bottom': const CssNum(0, 'px'),
          },
          root.targets,
          root.classes,
          t.recipeTokens,
        );
        return RaftRecipeBox(
          style: slot,
          tokens: t.recipeTokens,
          overflowCenter: true,
          controlLabel: true,
          child: Center(widthFactor: 1, heightFactor: 1, child: child),
        );
      },
    );
  }
}
