import 'package:flutter/material.dart';

import 'recipe_surface.dart';
import 'recipes/kbd.g.dart';
import 'theme.dart';

class RaftKbd extends StatelessWidget {
  const RaftKbd(this.keys, {super.key});

  final String keys;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context), rt = t.recipeTokens;
    final root = RaftKbdRecipe.resolve(
      states: t.recipeStates(responsive: true),
      tokens: rt,
    ).root;
    return ExcludeSemantics(
      child: RaftRecipeBox(
        style: root,
        tokens: rt,
        child: Text(keys, style: root.textStyle(rt)),
      ),
    );
  }
}
