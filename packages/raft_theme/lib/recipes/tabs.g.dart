// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `tabs`.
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

/// raft-ui recipe `tabs` (`dist/components/tabs/tabs.mjs`, index.mjs:21261).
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
    [2977],
    [..._classPrefix1, 2049, 2471, 2475, 1195, 2722],
    [1929],
    [..._classPrefix2, 2054, 1589, 2703, 1005, 1027, 2639, 786, 760, 1940, 739, 2726, 1230, 1227, 1233, 1246, 1238, 1239, 1565, 1562, 1220, 1283],
    [2672, 3000, 2027, 2049, 1598],
    [],
    [2464],
    [2977, 1522, 1527],
    [..._classPrefix3, 2049, 2471, 2475, 1195, 2722],
    [2977, 1522, 2051],
    [..._classPrefix1, 1527, 2052, 2473, 2474, 1196],
    [..._classPrefix2, 1589, 2703, 1005, 1027, 2639, 786, 760, 1940, 739, 2726, 1230, 1227, 1233, 1246, 1238, 1239, 1565, 1562, 1220, 1283, 2058],
    [2464, 2314, 1523],
    [..._classPrefix3, 1527, 2052, 2473, 2474, 1196],
    [..._classPrefix4, 2049, 2471, 2475, 1195, 194, 2638, 2165, 2721],
    [..._classPrefix6, 1241, 1512, 2061, 899, 862],
    [..._classPrefix4, 2454, 2049, 2471, 2475, 1195, 194, 2638, 2165, 2721],
    [..._classPrefix6, 1242, 1512, 2061, 899, 862],
    [..._classPrefix7, 1527, 2052, 2473, 2474, 1196, 1586, 1020, 1018],
    [..._classPrefix8, 1240],
    [..._classPrefix7, 2454, 1527, 2052, 2473, 2474, 1196, 1586, 1014, 1018],
    [..._classPrefix8, 1243],
  ];
  static const List<int> _classPrefix0 = [2672, 2047, 1522, 2978, 2477, 2981, 2725, 280, 2088];
  static const List<int> _classPrefix1 = [..._classPrefix0, 1587, 182, 2480, 2166];
  static const List<int> _classPrefix2 = [2672, 2047, 1522, 2748, 1062, 2903, 641, 2049, 2981, 2464, 1126, 1083, 1579, 2840, 1580, 2855, 770, 776, 499, 501, 517, 487, 1290, 1292, 1824];
  static const List<int> _classPrefix3 = [..._classPrefix1, 2454];
  static const List<int> _classPrefix4 = [..._classPrefix0, 1594];
  static const List<int> _classPrefix5 = [2672, 2047, 1522, 2748, 1062, 2903, 2726, 641, 2049, 1589, 2981, 2464, 1126, 1083, 1579, 2840, 1580, 2855, 770, 776, 499, 501, 517, 487, 1290, 1292];
  static const List<int> _classPrefix6 = [..._classPrefix5, 1794, 2054, 2708, 1004, 997, 2633, 787, 757, 908, 866, 915, 884, 1541, 1542, 1953, 744, 1245];
  static const List<int> _classPrefix7 = [2672, 2047, 1522, 2978, 2174, 2477, 2981, 2725, 280, 2088];
  static const List<int> _classPrefix8 = [..._classPrefix5, 2708, 1004, 997, 787, 757, 908, 866, 915, 884, 1541, 1542, 1953, 744, 1245, 2058, 1809, 2641, 893];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 2], [7, 8, 2, 3, 4, 5, 6, 2], [9, 10, 2, 11, 4, 5, 12, 2],
    [9, 13, 2, 11, 4, 5, 12, 2], [0, 14, 2, 15, 4, 5, 6, 2], [7, 16, 2, 17, 4, 5, 6, 2],
    [9, 18, 2, 19, 4, 5, 12, 2], [9, 20, 2, 21, 4, 5, 12, 2],
  ];
}
