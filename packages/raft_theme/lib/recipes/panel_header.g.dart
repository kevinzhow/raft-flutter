// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `panelHeader`.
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
    [1964, 1958, 1522, 1784, 2748, 2049, 1592, 2124, 2629, 293, 296, 1006, 1018, 972, 2850, 2135, 2138, 2140],
    [1522, 1784, 2748, 2049, 1592, 2124, 2629, 293, 296, 1006, 1018, 972, 2850, 2135, 2138, 2140, 2119, 2137, 2134, 2114, 2113, 2112, 2108, 2111, 2109, 2110, 2107, 2106, 2105, 2104],
    [1522, 2778, 2748, 2049, 2054, 2271, 2269, 2711, 1005, 1022, 949, 2874, 2685, 2689, 2378, 2379, 1099, 1098, 1097],
    [1522, 2314, 1523, 1527, 2054, 2194, 2196, 2197, 2195],
    [1522, 2314, 2049, 1590],
    [2927, 1579, 2861, 1572, 2850],
    [2314, 2927, 1579, 2841, 2852, 2193, 2283],
    [2027, 2748, 2049, 1588, 1004, 997, 2479, 1579, 2841, 1576, 2369, 2852, 504, 501],
    [2027, 2748, 2049, 1589, 1579, 2841, 2852, 504, 501, 141],
    [1522, 2748, 2049, 1587, 2232, 571],
    [2314, 2927, 1579, 2852, 2193, 2283, 2849],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9], [0, 1, 2, 3, 4, 5, 6, 7, 8, 9], [0, 1, 2, 3, 4, 5, 10, 7, 8, 9],
  ];
}
