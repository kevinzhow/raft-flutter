import 'package:flutter/material.dart';

import '../control_typography.dart';
import '../design_primitives.dart';
import '../recipe_surface.dart'
    show RaftRecipeBinding, RaftRecipeBox, RaftSlotPaint;
import '../recipes/checkbox.g.dart';
import '../recipes/checkbox_indicator.g.dart';
import '../recipes/field.g.dart' as field_recipe;
import '../recipes/recipe_runtime.dart' show CssNum;
import '../icons.dart';
import '../theme.dart';
import 'css_box.dart';
import '../space.dart';
import '../tokens/tokens.dart' show RaftTypeScale;
import 'ui_tokens.dart';

enum RaftCheckboxMark { check, minus }

enum RaftCheckboxShape { square, circle }

@immutable
class RaftCheckboxIndicatorStyle {
  const RaftCheckboxIndicatorStyle({
    this.fill,
    this.borderColor,
    this.markColor,
    this.borderWidth,
    this.radius,
    this.markSize,
    this.markStrokeWidth,
  });
  final Color? fill, borderColor, markColor;
  final double? borderWidth, radius, markSize, markStrokeWidth;
}

class RaftCheckboxIndicator extends StatelessWidget {
  const RaftCheckboxIndicator({
    super.key,
    required this.checked,
    this.mark = RaftCheckboxMark.check,
    this.shape = RaftCheckboxShape.square,
    this.disabled = false,
    this.previewOnHover = false,
    this.hovered = false,
    this.size = 20,
    this.style,
  });

  final bool checked, disabled, previewOnHover;

  final bool hovered;
  final RaftCheckboxMark mark;
  final RaftCheckboxShape shape;
  final double size;

  final RaftCheckboxIndicatorStyle? style;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final rt = t.recipeTokens;
    final root = RaftCheckboxIndicatorRecipe.resolve(
      shape: shape == RaftCheckboxShape.circle
          ? RaftCheckboxIndicatorRecipeShape.circle
          : RaftCheckboxIndicatorRecipeShape.square,
      checked: checked,
      disabled: disabled,
      previewOnHover: previewOnHover,
      states: t.recipeStates(
        responsive: true,
        extra: [if (hovered) 'group:hover'],
      ),
      tokens: rt,
    ).root;
    final showMark = checked || previewOnHover;
    final svg = root.target("& svg:not([class*='size-'])");
    final stroke = root.target('& svg')?['stroke-width'];
    final markScale = size / (root.width ?? size);
    final inline = style;
    return ExcludeSemantics(
      child: RaftRecipeBox(
        style: root,
        tokens: rt,
        width: size,
        height: size,
        alignment: Alignment.center,
        applyText: false,
        applyOpacity: false,
        decorationOverride: (d) {
          d = raftSnapBorder(context, d);
          if (inline == null) return d;
          final side = (d.border as Border).top;
          return d.copyWith(
            color: inline.fill ?? d.color,
            border: Border.all(
              color: inline.borderColor ?? side.color,
              width: inline.borderWidth ?? side.width,
            ),
            borderRadius: inline.radius == null
                ? d.borderRadius
                : BorderRadius.circular(inline.radius!),
          );
        },
        child: showMark
            ? RaftIcon(
                mark == RaftCheckboxMark.minus
                    ? RaftGlyph.minus
                    : RaftGlyph.check,
                size: inline?.markSize ?? (svg?.width ?? size) * markScale,
                strokeWidth:
                    inline?.markStrokeWidth ??
                    (stroke is CssNum
                        ? stroke.value
                        : const RaftIcon(RaftGlyph.check).strokeWidth),
                color: inline?.markColor ?? root.foreground(rt),
              )
            : null,
      ),
    );
  }
}

class RaftCheckbox extends StatelessWidget {
  const RaftCheckbox({
    super.key,
    required this.value,
    this.onChanged,
    this.indeterminate = false,
    this.shape = RaftCheckboxShape.square,
    this.semanticLabel,
    this.focusNode,
    this.size = 20,
  });

  final bool value, indeterminate;
  final ValueChanged<bool>? onChanged;
  final RaftCheckboxShape shape;
  final String? semanticLabel;
  final FocusNode? focusNode;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final disabled = onChanged == null;
    final rt = t.recipeTokens;
    return RaftInteractive(
      onPressed: disabled
          ? null
          : () => onChanged!(indeterminate ? true : !value),
      button: false,
      checked: indeterminate ? null : value,
      focusNode: focusNode,
      semanticLabel: semanticLabel,
      builder: (context, st) => Semantics(
        mixed: indeterminate,
        child: RaftRecipeBox(
          style: RaftCheckboxRecipe.resolve(
            states: t.recipeStates(
              responsive: true,
              focusVisible: st.focusVisible,
              extra: [if (disabled) 'data-disabled'],
            ),
            tokens: rt,
          ).root,
          tokens: rt,
          width: size,
          height: size,
          applyText: false,
          applyOpacity: false,
          child: ExcludeSemantics(
            child: RaftCheckboxIndicator(
              checked: value || indeterminate,
              mark: indeterminate
                  ? RaftCheckboxMark.minus
                  : RaftCheckboxMark.check,
              shape: shape,
              disabled: disabled,
              size: size,
            ),
          ),
        ),
      ),
    );
  }
}

class RaftCheckboxRow extends StatelessWidget {
  const RaftCheckboxRow({
    super.key,
    required this.title,
    this.description,
    required this.value,
    required this.onChanged,
    this.dense = false,
  }) : _formField = false,
       _caption = false;

  const RaftCheckboxRow.field({
    super.key,
    required this.title,
    this.description,
    required this.value,
    required this.onChanged,
  }) : dense = false,
       _formField = true,
       _caption = false;

  const RaftCheckboxRow.caption({
    super.key,
    required this.title,
    required this.description,
    required this.value,
    required this.onChanged,
  }) : dense = false,
       _formField = false,
       _caption = true;

  final String title;
  final String? description;
  final bool value;

  final ValueChanged<bool>? onChanged;

  final bool dense;
  final bool _formField;
  final bool _caption;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final ui = t.ui;
    final disabled = onChanged == null;
    final field = _formField
        ? field_recipe.RaftFieldRecipe.resolve(
            states: t.recipeStates(
              responsive: true,
              extra: [if (disabled) 'group/field:data-disabled'],
            ),
            tokens: t.recipeTokens,
          )
        : null;
    final titleText = title;
    return RaftInteractive(
      onPressed: disabled ? null : () => onChanged!(!value),
      button: false,
      checked: value,
      semanticLabel: titleText,
      builder: (context, st) => Padding(
        padding: field != null || _caption
            ? EdgeInsets.zero
            : EdgeInsets.symmetric(
                vertical: dense ? RaftSpace.x1 : RaftSpace.x2,
              ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: field?.item.columnGap ?? RaftSpace.x3,
          children: [
            Padding(
              padding: EdgeInsets.only(top: _caption ? RaftSpace.half : 0),
              child: RaftRecipeBox(
                style: RaftCheckboxRecipe.resolve(
                  states: t.recipeStates(
                    responsive: true,
                    focusVisible: st.focusVisible,
                    extra: [if (disabled) 'data-disabled'],
                  ),
                  tokens: t.recipeTokens,
                ).root,
                tokens: t.recipeTokens,
                applyText: false,
                child: RaftCheckboxIndicator(
                  checked: value,
                  disabled: disabled,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: _caption ? RaftSpace.half : 0,
                children: [
                  Text(
                    titleText,
                    style: RaftControlTypography.of(
                      context,
                      field?.label.text(t.recipeTokens) ??
                          t.scale(
                            _caption
                                ? RaftTypeScale.subhead
                                : RaftTypeScale.callout,
                            weight: FontWeight.w600,
                            color: disabled
                                ? ui.foregroundDisabled
                                : ui.foreground,
                          ),
                    ),
                  ),
                  if (description != null)
                    Text(
                      description!,
                      style:
                          field?.description.text(t.recipeTokens) ??
                          t.scale(
                            _caption
                                ? RaftTypeScale.caption
                                : RaftTypeScale.footnote,
                            color: disabled
                                ? ui.foregroundDisabled
                                : ui.foregroundMuted,
                          ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
