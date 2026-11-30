// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `activityInboxToolbar`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftActivityInboxToolbarRecipeStyle extends RaftRecipeSlots {
  RaftActivityInboxToolbarRecipeStyle({
    required RaftSlotStyle controls,
    required RaftSlotStyle selectionToolbar,
    required RaftSlotStyle selectionCount,
  }) : super([
         controls,
         selectionToolbar,
         selectionCount,
       ], RaftActivityInboxToolbarRecipe.slotNames);
  const RaftActivityInboxToolbarRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get controls => slotAt(0);
  RaftSlotStyle get selectionToolbar => slotAt(1);
  RaftSlotStyle get selectionCount => slotAt(2);
}

abstract final class RaftActivityInboxToolbarRecipe {
  static const String recipeName = 'activityInboxToolbar';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftActivityInboxToolbarRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftActivityInboxToolbarRecipeStyle._(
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
    'bhsDCGNvbnRyb2xzEHNlbGVjdGlvblRvb2xiYXIOsBBIQ291bnQXAAGNByALvwMGAikRjgPC'
    'AQcKGSeMAWUOGVBiAQMJBRQGCgkCEhMNEAUOFAcKCREQDAsDBAISAQAEDxUIFgAAAAEAAg==',
  );
}
