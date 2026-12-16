// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `sidebarRecipe`.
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
    [2665, 1518, 2782, 2288, 2719, 1523, 534, 2209, 974, 2843, 2114, 1014, 2187],
    [1518, 2045, 1780, 2741, 1586, 1002, 1014, 2622, 974, 2843, 2115, 2133, 2130, 292, 295, 2739],
    [2569, 729, 2037, 2886, 2983, 1925],
    [729, 2037, 2886],
    [2920, 1568, 1575, 2854, 2843, 2133],
    [2635, 2611, 2488, 2260, 2258, 1575, 2842, 1568, 2365, 2900, 2845],
    [2665, 1518, 2288, 1519, 2465, 974, 2114],
    [2665, 1518, 2288, 2310, 1519],
    [2782, 2288, 1519, 2469, 2470],
    [2304, 2310, 2970, 2608, 2486],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
  ];
}
