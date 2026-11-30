// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `filterChip`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftFilterChipRecipeStyle extends RaftRecipeSlots {
  RaftFilterChipRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle label,
    required RaftSlotStyle remove,
  }) : super([root, label, remove], RaftFilterChipRecipe.slotNames);
  const RaftFilterChipRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get label => slotAt(1);
  RaftSlotStyle get remove => slotAt(2);
}

abstract final class RaftFilterChipRecipe {
  static const String recipeName = 'filterChip';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftFilterChipRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftFilterChipRecipeStyle._(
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
    'dHMDBHJvb3QFbGFiZWwGcmVtb3ZlJsYCBA4EA9oCGgayAYIEASIBCMQBfD4RBa0BSoMBNBUD'
    'AR9OHggbARVHBwJLBgMTEA4TFB4RDRwIGhYLIQwiAgMAAQIUJRQQHxESFSQdIw8FCQoEGyAG'
    'BxcYGQAAAAEAAg==',
  );
}
