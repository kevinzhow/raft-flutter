// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `searchTrigger`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftSearchTriggerRecipeStyle extends RaftRecipeSlots {
  RaftSearchTriggerRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle label,
    required RaftSlotStyle shortcut,
  }) : super([root, label, shortcut], RaftSearchTriggerRecipe.slotNames);
  const RaftSearchTriggerRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get label => slotAt(1);
  RaftSlotStyle get shortcut => slotAt(2);
}

abstract final class RaftSearchTriggerRecipe {
  static const String recipeName = 'searchTrigger';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftSearchTriggerRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftSearchTriggerRecipeStyle._(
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
    'fXwDBHJvb3QFbGFiZWwIc2hvcnRjdXQpyQKPAQLhAUkBAgIGgAEeC4sDAQIDCgIkJhABCqgB'
    '1QERdIgBEHOcAR4eFBBWDw0+BicDJh8YFygaGyIZFh4gCgsJJRUjFCQhHSYRAxMPDgwNEAcG'
    'BAUIAQIAAxsSJwIcIgAAAAEAAg==',
  );
}
