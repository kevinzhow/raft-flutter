// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `mobileNav`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftMobileNavRecipeStyle extends RaftRecipeSlots {
  RaftMobileNavRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle item,
    required RaftSlotStyle itemLabel,
  }) : super([root, item, itemLabel], RaftMobileNavRecipe.slotNames);
  const RaftMobileNavRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get item => slotAt(1);
  RaftSlotStyle get itemLabel => slotAt(2);
}

abstract final class RaftMobileNavRecipe {
  static const String recipeName = 'mobileNav';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftMobileNavRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftMobileNavRecipeStyle._(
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
    'pwELAwRyb290BGl0ZW0JiAR/TGFiZWw/ogEDtQIPAcsBaAsCDAQCBwgGBgUIAygdDgZlAQMB'
    'AQEEBJoCAiwBIhEBBQsQDNoCDwICB2uIAYMBGRFaAREEIB4kShtRLAMOKD4iKQYtJhYVEzc1'
    'PDMwOCo6LDEgHwIrMCEuJxQ2NDIkOyU8AAEDBA4IEA0SBwwRDwkWCgsFHR4XGhkbHBg5IwMw'
    'PS8AAAABAAI=',
  );
}
