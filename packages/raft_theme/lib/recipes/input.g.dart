// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `input`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftInputRecipeStyle extends RaftRecipeSlots {
  RaftInputRecipeStyle({required RaftSlotStyle root})
    : super([root], RaftInputRecipe.slotNames);
  const RaftInputRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
}

abstract final class RaftInputRecipe {
  static const String recipeName = 'input';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftInputRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftInputRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = RaftCompiledRecipe(
    raftRecipeEngine,
    recipeName,
    axes,
    'QUABBHJvb3QZjwceC6wCXwMDBgQKAz8MAd4BvQRAXAkqK2MCTzABGQ4YERINFQwPEwECABYQ'
    'FBcJCgsDBgUECAcAAA==',
    const [
      RaftRecipePackBinding(
        'root',
        'border-top-left-radius',
        RaftRecipeTokenKind.number,
        'radius.control',
      ),
      RaftRecipePackBinding(
        'root',
        'border-top-right-radius',
        RaftRecipeTokenKind.number,
        'radius.control',
      ),
      RaftRecipePackBinding(
        'root',
        'border-bottom-left-radius',
        RaftRecipeTokenKind.number,
        'radius.control',
      ),
      RaftRecipePackBinding(
        'root',
        'border-bottom-right-radius',
        RaftRecipeTokenKind.number,
        'radius.control',
      ),
    ],
  );
}
