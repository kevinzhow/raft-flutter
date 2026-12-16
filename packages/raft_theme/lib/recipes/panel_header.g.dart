// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `panelHeader`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `size` axis of `panelHeader`; `css` is the value as written in the raft-ui source.
enum RaftPanelHeaderRecipeSize {
  sm('sm'), md('md');
  const RaftPanelHeaderRecipeSize(this.css); final String css;
}

/// Resolved slots of [RaftPanelHeaderRecipe].
class RaftPanelHeaderRecipeStyle {
  const RaftPanelHeaderRecipeStyle({
    required this.header, required this.sectionHeader, required this.headerIcon, required this.headerContent,
    required this.heading, required this.title, required this.meta, required this.status,
    required this.activity, required this.actions});
  final RaftSlotStyle
    header, sectionHeader, headerIcon, headerContent, heading, title, meta, status, activity, actions;
  Map<String, RaftSlotStyle> get slots => {
    'header': header, 'sectionHeader': sectionHeader, 'headerIcon': headerIcon,
    'headerContent': headerContent, 'heading': heading, 'title': title, 'meta': meta, 'status': status,
    'activity': activity, 'actions': actions};
}

/// raft-ui recipe `panelHeader` (`dist/components/panel/panel-header.recipe.mjs`, index.mjs:3205).
///
/// Used by: PanelActions, PanelActivity, PanelHeader, PanelHeaderContent, PanelHeaderIcon, PanelHeading, PanelMeta, PanelSectionHeader, PanelStatus, PanelTitle.
abstract final class RaftPanelHeaderRecipe {
  static const String recipeName = 'panelHeader';
  static const List<String> slotNames = [
    'header', 'sectionHeader', 'headerIcon', 'headerContent', 'heading', 'title', 'meta', 'status',
    'activity', 'actions'
  ];
  static const List<RaftRecipeAxis> axes = [RaftRecipeAxis('size', ['sm', 'md'], null, true)];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftPanelHeaderRecipeStyle resolve({
    RaftPanelHeaderRecipeSize? size, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([size?.css], states, tokens);
    return RaftPanelHeaderRecipeStyle(
      header: s[0], sectionHeader: s[1], headerIcon: s[2], headerContent: s[3], heading: s[4], title: s[5],
      meta: s[6], status: s[7], activity: s[8], actions: s[9]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1960, 1954, 1518, 1780, 2741, 2045, 1588, 2120, 2622, 292, 295, 1002, 1014, 968, 2843, 2131, 2134, 2136],
    [1518, 1780, 2741, 2045, 1588, 2120, 2622, 292, 295, 1002, 1014, 968, 2843, 2131, 2134, 2136, 2115, 2133, 2130, 2110, 2109, 2108, 2104, 2107, 2105, 2106, 2103, 2102, 2101, 2100],
    [1518, 2771, 2741, 2045, 2050, 2267, 2265, 2704, 1001, 1018, 945, 2867, 2678, 2682, 2374, 2375, 1095, 1094, 1093],
    [1518, 2310, 1519, 1523, 2050, 2190, 2192, 2193, 2191],
    [1518, 2310, 2045, 1586],
    [2920, 1575, 2854, 1568, 2843],
    [2310, 2920, 1575, 2834, 2845, 2189, 2279],
    [2023, 2741, 2045, 1584, 1000, 993, 2475, 1575, 2834, 1572, 2365, 2845, 502, 499],
    [2023, 2741, 2045, 1585, 1575, 2834, 2845, 502, 499, 140],
    [1518, 2741, 2045, 1583, 2228, 569],
    [2310, 2920, 1575, 2845, 2189, 2279, 2842],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9], [0, 1, 2, 3, 4, 5, 6, 7, 8, 9], [0, 1, 2, 3, 4, 5, 10, 7, 8, 9],
  ];
}
