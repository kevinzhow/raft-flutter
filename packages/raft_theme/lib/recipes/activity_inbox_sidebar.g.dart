// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `activityInboxSidebar`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftActivityInboxSidebarRecipeStyle extends RaftRecipeSlots {
  RaftActivityInboxSidebarRecipeStyle({
    required RaftSlotStyle sidebar,
    required RaftSlotStyle sidebarBody,
    required RaftSlotStyle sidebarContent,
  }) : super([
         sidebar,
         sidebarBody,
         sidebarContent,
       ], RaftActivityInboxSidebarRecipe.slotNames);
  const RaftActivityInboxSidebarRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get sidebar => slotAt(0);
  RaftSlotStyle get sidebarBody => slotAt(1);
  RaftSlotStyle get sidebarContent => slotAt(2);
}

abstract final class RaftActivityInboxSidebarRecipe {
  static const String recipeName = 'activityInboxSidebar';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftActivityInboxSidebarRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftActivityInboxSidebarRecipeStyle._(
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
    'YwkDB3NpZGViYXILoAcEQm9keQ6gCwlDb250ZW50FzoBiAACCswCkAcvAfMDLALXBzsRjQNX'
    'zgEDBxUREhYQDw4BDhAUCgkAAggLDBMBBAcFAw0GAAAAAQAC',
  );
}
