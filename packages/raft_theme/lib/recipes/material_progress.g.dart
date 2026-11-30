// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `materialProgress`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftMaterialProgressRecipeStyle extends RaftRecipeSlots {
  RaftMaterialProgressRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle determinate,
    required RaftSlotStyle arc,
    required RaftSlotStyle arrow,
    required RaftSlotStyle indeterminate,
  }) : super([
         root,
         determinate,
         arc,
         arrow,
         indeterminate,
       ], RaftMaterialProgressRecipe.slotNames);
  const RaftMaterialProgressRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get determinate => slotAt(1);
  RaftSlotStyle get arc => slotAt(2);
  RaftSlotStyle get arrow => slotAt(3);
  RaftSlotStyle get indeterminate => slotAt(4);
}

abstract final class RaftMaterialProgressRecipe {
  static const String recipeName = 'materialProgress';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftMaterialProgressRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftMaterialProgressRecipeStyle._(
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
    'YB4FBHJvb3QLZGV0ZXJtaW5hdGUDYXJjBWFycm93DWluyAAXJw+wBQHOA9cBCg0B7AVdFvYB'
    'CiVAQgUECwoJDQYOAwQHCAIDBgwAAQWABQoBAAAAAQACAAMABA==',
  );
}
