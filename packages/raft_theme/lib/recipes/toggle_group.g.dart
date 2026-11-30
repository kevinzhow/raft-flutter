// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `toggleGroup`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftToggleGroupRecipeStyle extends RaftRecipeSlots {
  RaftToggleGroupRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle item,
    required RaftSlotStyle label,
  }) : super([root, item, label], RaftToggleGroupRecipe.slotNames);
  const RaftToggleGroupRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get item => slotAt(1);
  RaftSlotStyle get label => slotAt(2);
}

abstract final class RaftToggleGroupRecipe {
  static const String recipeName = 'toggleGroup';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftToggleGroupRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftToggleGroupRecipeStyle._(
    _r.eval(const [], states, tokens),
    slotNames,
  );
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = RaftCompiledRecipe(
    raftRecipeEngine,
    recipeName,
    axes,
    'jgEoAwRyb290BGl0ZW0FbGFiZWw1zAMMAt8BxgEmCBZVAQYBfQIBA2IBAgGQAF9CBUoRAQgH'
    'vQF8PhEFbz5KgAEEAhKHATQIJFgQOxMwAwsiJSMICQoLHy0EKysiICYnLyMkHjQoKSoyGhkM'
    'AQIuBgcFLBwwHTEAIQMTEhQYFhcVEBEbDg8NATMAAAABAAI=',
  );
}
