import 'package:raft_theme/recipes/input_group.g.dart' as raft;

import 'recipes/input_group.g.dart';
import 'recipes/recipe_runtime.dart';

export 'package:raft_theme/recipes/input_group.g.dart'
    show RaftInputGroupRecipeSize;

RaftInputGroupRecipeStyle resolveSizedInputGroup({
  required raft.RaftInputGroupRecipeSize size,
  required RaftInputGroupRecipeAlign align,
  required RaftInputGroupRecipeVariant variant,
  required RaftRecipeStates states,
  RaftTokenResolver? tokens,
}) => raft.RaftInputGroupRecipe.resolve(
  size: size,
  align: align,
  variant: variant,
  states: states,
  tokens: tokens,
);
