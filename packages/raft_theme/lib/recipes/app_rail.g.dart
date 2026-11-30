// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `appRail`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftAppRailRecipeStyle extends RaftRecipeSlots {
  RaftAppRailRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle header,
    required RaftSlotStyle nav,
    required RaftSlotStyle footer,
    required RaftSlotStyle item,
    required RaftSlotStyle itemIcon,
    required RaftSlotStyle itemLabel,
    required RaftSlotStyle itemBadge,
    required RaftSlotStyle itemIndicator,
  }) : super([
         root,
         header,
         nav,
         footer,
         item,
         itemIcon,
         itemLabel,
         itemBadge,
         itemIndicator,
       ], RaftAppRailRecipe.slotNames);
  const RaftAppRailRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get header => slotAt(1);
  RaftSlotStyle get nav => slotAt(2);
  RaftSlotStyle get footer => slotAt(3);
  RaftSlotStyle get item => slotAt(4);
  RaftSlotStyle get itemIcon => slotAt(5);
  RaftSlotStyle get itemLabel => slotAt(6);
  RaftSlotStyle get itemBadge => slotAt(7);
  RaftSlotStyle get itemIndicator => slotAt(8);
}

abstract final class RaftAppRailRecipe {
  static const String recipeName = 'appRail';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftAppRailRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) =>
      RaftAppRailRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = RaftCompiledRecipe(
    raftRecipeEngine,
    recipeName,
    axes,
    'pwISCQRyb290BmhlYWRlcgNuYXYGZoAPB2VyBGl0ZW0IiAQESWNvbgmICARMYWJlbJAJBUJh'
    'ZGdlDZAcf25kaWNhdG9yTrcBBZ4CBoABAQICAgFLBSEDAQkDBwZ/HBwBDAIHawEDAQKZAgIj'
    'BQEDIwoFC64BDxNvPwYDCAUNmgECEwk1gAEcRyQREhANBA0IDBAEIwERECARRiIJCyJGJDBD'
    'TBgXFEoJCj4iTUQwMSkWFwUWIk0jJDA9KDs5DSEHBDQ2MxAODxIRDA0MgCALJDAxKyg5BjQ1'
    'GD4tgC0dOCAfAkVBFRlKAywLGxocHR4lCAQ+LTAxAUcVCgABgAgTKjdCPBNLLi8/QCdJJjJI'
    'BDoKAQCAAA4BAAIAAwAEAAUABgAHAAg=',
  );
}
