// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `messageMultiSelect`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftMessageMultiSelectRecipeStyle extends RaftRecipeSlots {
  RaftMessageMultiSelectRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle checkbox,
    required RaftSlotStyle toolbar,
    required RaftSlotStyle toolbarActions,
  }) : super([
         root,
         checkbox,
         toolbar,
         toolbarActions,
       ], RaftMessageMultiSelectRecipe.slotNames);
  const RaftMessageMultiSelectRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get checkbox => slotAt(1);
  RaftSlotStyle get toolbar => slotAt(2);
  RaftSlotStyle get toolbarActions => slotAt(3);
}

abstract final class RaftMessageMultiSelectRecipe {
  static const String recipeName = 'messageMultiSelect';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftMessageMultiSelectRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftMessageMultiSelectRecipeStyle._(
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
    'gQEXBARyb290CGNoZWNrYm94B3Rvb2xiYXIOoAcKQWN0aW9ucyEKAgGAAFMCgQf6AVGaAQED'
    'BDgCxQIBSAbkARIfmAENKzsfBA0JEgcEBQoUFQsMBx8ICRARFh4TChIPHRoZFwIGBAUAAQMY'
    'BxscIAcKFQsNEhMOAAAAAQACAAM=',
  );
}
