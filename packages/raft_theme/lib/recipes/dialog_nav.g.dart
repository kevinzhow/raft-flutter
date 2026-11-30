// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `dialogNav`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftDialogNavRecipeStyle extends RaftRecipeSlots {
  RaftDialogNavRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle content,
  }) : super([root, content], RaftDialogNavRecipe.slotNames);
  const RaftDialogNavRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get content => slotAt(1);
}

abstract final class RaftDialogNavRecipe {
  static const String recipeName = 'dialogNav';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftDialogNavRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftDialogNavRecipeStyle._(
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
    'LSwCBHJvb3QHY29udGVudAm6BwK8AwQ73APeA1LNAQIGBwgBAAYFAwIDBAAAAAE=',
  );
}
