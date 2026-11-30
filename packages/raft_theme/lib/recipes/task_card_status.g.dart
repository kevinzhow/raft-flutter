// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `taskCardStatus`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftTaskCardStatusRecipeStyle extends RaftRecipeSlots {
  RaftTaskCardStatusRecipeStyle({required RaftSlotStyle base})
    : super([base], RaftTaskCardStatusRecipe.slotNames);
  const RaftTaskCardStatusRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get base => slotAt(0);
}

abstract final class RaftTaskCardStatusRecipe {
  static const String recipeName = 'taskCardStatus';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftTaskCardStatusRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftTaskCardStatusRecipeStyle._(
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
    'YWABBGJhc2UmRgG4AZ0BOAEDAgK7AQICkQI+AQEB2wIECUoRAQjJAbUBERLqAYMBowECMSZL'
    'GDQRASYZHCEkGiUTHRANDw4YFyAMHh8VIhsWIwIAAQMGBwgEBQkLChESFAAA',
  );
}
