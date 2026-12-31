// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `sidebarRecipe`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftSidebarRecipe].
class RaftSidebarRecipeStyle {
  const RaftSidebarRecipeStyle({
    required this.sidebarRoot, required this.sidebarHeader, required this.sidebarHeaderMask,
    required this.sidebarHeaderMaskLayer, required this.sidebarHeaderTitle, required this.sidebarGroupLabel,
    required this.sidebarBody, required this.sidebarContent, required this.sidebarViewport,
    required this.sidebarContentInner});
  final RaftSlotStyle
    sidebarRoot, sidebarHeader, sidebarHeaderMask, sidebarHeaderMaskLayer, sidebarHeaderTitle,
    sidebarGroupLabel, sidebarBody, sidebarContent, sidebarViewport, sidebarContentInner;
  Map<String, RaftSlotStyle> get slots => {
    'sidebarRoot': sidebarRoot, 'sidebarHeader': sidebarHeader, 'sidebarHeaderMask': sidebarHeaderMask,
    'sidebarHeaderMaskLayer': sidebarHeaderMaskLayer, 'sidebarHeaderTitle': sidebarHeaderTitle,
    'sidebarGroupLabel': sidebarGroupLabel, 'sidebarBody': sidebarBody, 'sidebarContent': sidebarContent,
    'sidebarViewport': sidebarViewport, 'sidebarContentInner': sidebarContentInner};
}

/// raft-ui recipe `sidebarRecipe` (`dist/components/sidebar/sidebar.recipe.mjs`, index.mjs:5236).
///
/// Used by: SidebarBody, SidebarContent, SidebarGroupLabel, SidebarHeader, SidebarHeaderTitle, SidebarRoot.
abstract final class RaftSidebarRecipe {
  static const String recipeName = 'sidebarRecipe';
  static const List<String> slotNames = [
    'sidebarRoot', 'sidebarHeader', 'sidebarHeaderMask', 'sidebarHeaderMaskLayer', 'sidebarHeaderTitle',
    'sidebarGroupLabel', 'sidebarBody', 'sidebarContent', 'sidebarViewport', 'sidebarContentInner'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftSidebarRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftSidebarRecipeStyle(
      sidebarRoot: s[0], sidebarHeader: s[1], sidebarHeaderMask: s[2], sidebarHeaderMaskLayer: s[3],
      sidebarHeaderTitle: s[4], sidebarGroupLabel: s[5], sidebarBody: s[6], sidebarContent: s[7],
      sidebarViewport: s[8], sidebarContentInner: s[9]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2672, 1522, 2789, 2292, 2726, 1527, 536, 2213, 978, 2850, 2118, 1018, 2191],
    [1522, 2049, 1784, 2748, 1590, 1006, 1018, 2629, 978, 2850, 2119, 2137, 2134, 293, 296, 2746],
    [2573, 733, 2041, 2893, 2990, 1929],
    [733, 2041, 2893],
    [2927, 1572, 1579, 2861, 2850, 2137],
    [2642, 2618, 2492, 2264, 2262, 1579, 2849, 1572, 2369, 2907, 2852],
    [2672, 1522, 2292, 1523, 2469, 978, 2118],
    [2672, 1522, 2292, 2314, 1523],
    [2789, 2292, 1523, 2473, 2474],
    [2308, 2314, 2977, 2615, 2490],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
  ];
}
