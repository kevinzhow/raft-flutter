// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `search`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftSearchRecipeStyle extends RaftRecipeSlots {
  RaftSearchRecipeStyle({
    required RaftSlotStyle frame,
    required RaftSlotStyle filtersRow,
    required RaftSlotStyle viewport,
    required RaftSlotStyle summary,
    required RaftSlotStyle section,
    required RaftSlotStyle sectionHeading,
    required RaftSlotStyle list,
  }) : super([
         frame,
         filtersRow,
         viewport,
         summary,
         section,
         sectionHeading,
         list,
       ], RaftSearchRecipe.slotNames);
  const RaftSearchRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get frame => slotAt(0);
  RaftSlotStyle get filtersRow => slotAt(1);
  RaftSlotStyle get viewport => slotAt(2);
  RaftSlotStyle get summary => slotAt(3);
  RaftSlotStyle get section => slotAt(4);
  RaftSlotStyle get sectionHeading => slotAt(5);
  RaftSlotStyle get list => slotAt(6);
}

abstract final class RaftSearchRecipe {
  static const String recipeName = 'search';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftSearchRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) =>
      RaftSearchRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = RaftCompiledRecipe(
    raftRecipeEngine,
    recipeName,
    axes,
    'qwErBwVmcmFtZQpmaWx0ZXJzUm93CHZpZXdwb3J0B3N1bW1hcnkHc2VjdGlvbg6gB3dIZWFk'
    'aW5nBGxpc3Qh/AOSAxsFDL4DAQMtBwcD1AG6AXogOBinAQcFZQMCCwIBFAJQYgECBwkFDBEG'
    'BwEfAA8HHQMEARgcEAcRBhIBGhUUBwIOGRYJHiABDgsbBQ0LGRcTCR4IIAQFBwobAAAAAQAC'
    'AAMABAAFAAY=',
  );
}
