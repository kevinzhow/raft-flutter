import 'package:flutter/material.dart';

import 'localization.dart' show raftText;
import 'recipe_surface.dart';
import 'recipes/label.g.dart';
import 'recipes/recipe_runtime.dart';
import 'theme.dart';

const double _ml1 = 4;

TextSpan raftLabelSpan(
  BuildContext context, {
  required String text,
  required TextStyle style,
  required RaftLabelRecipeStyle recipe,
  required RaftTokenResolver tokens,
  bool required = false,
  bool optional = false,
  String optionalLabel = '(optional)',
  bool disabled = false,
}) {
  return TextSpan(
    children: [
      TextSpan(text: raftText(context, text)),
      if (required) ...[
        WidgetSpan(child: SizedBox(width: _ml1)),
        TextSpan(
          text: '*',
          style: recipe.asterisk.text(tokens, base: style),
        ),
      ],
      if (optional) ...[
        WidgetSpan(child: SizedBox(width: _ml1)),
        TextSpan(
          text: raftText(context, optionalLabel),
          style: recipe.sub.text(tokens, base: style),
        ),
      ],
    ],
  );
}

class RaftLabel extends StatelessWidget {
  const RaftLabel(
    this.text, {
    super.key,
    this.size = RaftLabelRecipeSize.md,
    this.required = false,
    this.optional = false,
    this.optionalLabel = '(optional)',
    this.disabled = false,
  });

  final String text;
  final RaftLabelRecipeSize size;
  final bool required, optional, disabled;
  final String optionalLabel;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context), rt = t.recipeTokens;
    final recipe = RaftLabelRecipe.resolve(
      size: size,
      states: t.recipeStates(extra: [if (disabled) 'data-disabled']),
      tokens: rt,
    );
    final style = recipe.root.text(
      rt,
      base: DefaultTextStyle.of(context).style,
    );
    return Text.rich(
      style: style,
      raftLabelSpan(
        context,
        text: text,
        style: style,
        recipe: recipe,
        tokens: rt,
        required: required,
        optional: optional,
        optionalLabel: optionalLabel,
        disabled: disabled,
      ),
    );
  }
}
