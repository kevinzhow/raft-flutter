// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `tabs`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `variant` axis of `tabs` (default `default`); `css` is the value as written in the raft-ui source.
enum RaftTabsRecipeVariant {
  default_('default'), underline('underline');
  const RaftTabsRecipeVariant(this.css); final String css;
}

/// `placement` axis of `tabs` (default `top`); `css` is the value as written in the raft-ui source.
enum RaftTabsRecipePlacement {
  top('top'), bottom('bottom'), left('left'), right('right');
  const RaftTabsRecipePlacement(this.css); final String css;
}

/// Resolved slots of [RaftTabsRecipe].
class RaftTabsRecipeStyle {
  const RaftTabsRecipeStyle({
    required this.root, required this.list, required this.background, required this.tab,
    required this.content, required this.label, required this.panel, required this.indicator});
  final RaftSlotStyle root, list, background, tab, content, label, panel, indicator;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'list': list, 'background': background, 'tab': tab, 'content': content, 'label': label,
    'panel': panel, 'indicator': indicator};
}

/// raft-ui recipe `tabs` (`dist/components/tabs/tabs.mjs`, index.mjs:21256).
///
/// Used by: SortableTabsList, SortableTabsTab, Tabs, TabsLabel, TabsList, TabsPanel, TabsTab.
abstract final class RaftTabsRecipe {
  static const String recipeName = 'tabs';
  static const List<String> slotNames = [
    'root', 'list', 'background', 'tab', 'content', 'label', 'panel', 'indicator'
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('variant', ['default', 'underline'], 'default', false),
    RaftRecipeAxis('placement', ['top', 'bottom', 'left', 'right'], 'top', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftTabsRecipeStyle resolve({
    RaftTabsRecipeVariant? variant, RaftTabsRecipePlacement? placement,
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([variant?.css, placement?.css], states, tokens);
    return RaftTabsRecipeStyle(
      root: s[0], list: s[1], background: s[2], tab: s[3], content: s[4], label: s[5], panel: s[6],
      indicator: s[7]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2970],
    [..._classPrefix1, 2045, 2467, 2471, 1191, 2715],
    [1925],
    [..._classPrefix2, 2050, 1585, 2696, 1001, 1023, 2632, 782, 756, 1936, 735, 2719, 1226, 1223, 1229, 1242, 1234, 1235, 1561, 1558, 1216, 1279],
    [2665, 2993, 2023, 2045, 1594],
    [],
    [2460],
    [2970, 1518, 1523],
    [..._classPrefix3, 2045, 2467, 2471, 1191, 2715],
    [2970, 1518, 2047],
    [..._classPrefix1, 1523, 2048, 2469, 2470, 1192],
    [..._classPrefix2, 1585, 2696, 1001, 1023, 2632, 782, 756, 1936, 735, 2719, 1226, 1223, 1229, 1242, 1234, 1235, 1561, 1558, 1216, 1279, 2054],
    [2460, 2310, 1519],
    [..._classPrefix3, 1523, 2048, 2469, 2470, 1192],
    [..._classPrefix4, 2045, 2467, 2471, 1191, 193, 2631, 2161, 2714],
    [..._classPrefix6, 1237, 1508, 2057, 895, 858],
    [..._classPrefix4, 2450, 2045, 2467, 2471, 1191, 193, 2631, 2161, 2714],
    [..._classPrefix6, 1238, 1508, 2057, 895, 858],
    [..._classPrefix7, 1523, 2048, 2469, 2470, 1192, 1582, 1016, 1014],
    [..._classPrefix8, 1236],
    [..._classPrefix7, 2450, 1523, 2048, 2469, 2470, 1192, 1582, 1010, 1014],
    [..._classPrefix8, 1239],
  ];
  static const List<int> _classPrefix0 = [2665, 2043, 1518, 2971, 2473, 2974, 2718, 279, 2084];
  static const List<int> _classPrefix1 = [..._classPrefix0, 1583, 181, 2476, 2162];
  static const List<int> _classPrefix2 = [2665, 2043, 1518, 2741, 1058, 2896, 639, 2045, 2974, 2460, 1122, 1079, 1575, 2833, 1576, 2848, 766, 772, 497, 499, 515, 485, 1286, 1288, 1820];
  static const List<int> _classPrefix3 = [..._classPrefix1, 2450];
  static const List<int> _classPrefix4 = [..._classPrefix0, 1590];
  static const List<int> _classPrefix5 = [2665, 2043, 1518, 2741, 1058, 2896, 2719, 639, 2045, 1585, 2974, 2460, 1122, 1079, 1575, 2833, 1576, 2848, 766, 772, 497, 499, 515, 485, 1286, 1288];
  static const List<int> _classPrefix6 = [..._classPrefix5, 1790, 2050, 2701, 1000, 993, 2626, 783, 753, 904, 862, 911, 880, 1537, 1538, 1949, 740, 1241];
  static const List<int> _classPrefix7 = [2665, 2043, 1518, 2971, 2170, 2473, 2974, 2718, 279, 2084];
  static const List<int> _classPrefix8 = [..._classPrefix5, 2701, 1000, 993, 783, 753, 904, 862, 911, 880, 1537, 1538, 1949, 740, 1241, 2054, 1805, 2634, 889];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 2], [7, 8, 2, 3, 4, 5, 6, 2], [9, 10, 2, 11, 4, 5, 12, 2],
    [9, 13, 2, 11, 4, 5, 12, 2], [0, 14, 2, 15, 4, 5, 6, 2], [7, 16, 2, 17, 4, 5, 6, 2],
    [9, 18, 2, 19, 4, 5, 12, 2], [9, 20, 2, 21, 4, 5, 12, 2],
  ];
}
