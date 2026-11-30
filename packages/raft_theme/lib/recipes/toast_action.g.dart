// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `toastAction`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftToastActionRecipeStyle extends RaftRecipeSlots {
  RaftToastActionRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle content,
    required RaftSlotStyle loadingIndicator,
  }) : super([
         root,
         content,
         loadingIndicator,
       ], RaftToastActionRecipe.slotNames);
  const RaftToastActionRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get content => slotAt(1);
  RaftSlotStyle get loadingIndicator => slotAt(2);
}

abstract final class RaftToastActionRecipe {
  static const String recipeName = 'toastAction';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftToastActionRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftToastActionRecipeStyle._(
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
    'kwF/AwRyb290B2NvbnRlbnQQbG9hZGluZ0luZGljYXRvci5KgAMOAtkBARMGBgYWGgSYAQdj'
    'AQGpAhMDKBgCFwcS9QICDwXLAiMIBQIKVlcyEFgSTy0SAycmIBsoHR4sJw4NJBkpGCoSKx8I'
    'BgcKCQUhIiMWFxQTCwwPEQIDAAEHJi0SGx0eGhAHJQQcLRUdHgAAAAEAAg==',
  );
}
