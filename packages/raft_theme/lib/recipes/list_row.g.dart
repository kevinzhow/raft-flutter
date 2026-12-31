// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `listRow`.
// ignore_for_file: type=lint

import 'recipe_combination_table.dart';
import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `variant` axis of `listRow` (default `default`); `css` is the value as written in the raft-ui source.
enum RaftListRowRecipeVariant {
  default_('default'), plain('plain'), entry('entry');
  const RaftListRowRecipeVariant(this.css); final String css;
}

/// Resolved slots of [RaftListRowRecipe].
class RaftListRowRecipeStyle {
  const RaftListRowRecipeStyle({
    required this.group, required this.root, required this.icon, required this.body, required this.line,
    required this.title, required this.subtitle, required this.description, required this.meta,
    required this.value, required this.chevron});
  final RaftSlotStyle group, root, icon, body, line, title, subtitle, description, meta, value, chevron;
  Map<String, RaftSlotStyle> get slots => {
    'group': group, 'root': root, 'icon': icon, 'body': body, 'line': line, 'title': title,
    'subtitle': subtitle, 'description': description, 'meta': meta, 'value': value, 'chevron': chevron};
}

/// raft-ui recipe `listRow` (`dist/components/list-row/list-row.recipe.mjs`, index.mjs:4404).
///
/// Used by: ListRow, ListRowBody, ListRowBottom, ListRowChevron, ListRowDescription, ListRowGroup, ListRowIcon, ListRowMeta, ListRowSubtitle, ListRowTitle, ListRowTop, ListRowValue.
abstract final class RaftListRowRecipe {
  static const String recipeName = 'listRow';
  static const List<String> slotNames = [
    'group', 'root', 'icon', 'body', 'line', 'title', 'subtitle', 'description', 'meta', 'value', 'chevron'
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('variant', ['default', 'plain', 'entry'], 'default', false),
    RaftRecipeAxis('interactive', ['true', 'false'], 'true', false),
    RaftRecipeAxis('attached', ['true', 'false'], 'false', false),
    RaftRecipeAxis('cell', ['false', 'true'], 'false', false),
    RaftRecipeAxis('wrap', ['true', 'false'], 'false', false)
  ];
  static const List<RaftRecipePackBinding> _packBindings = [
    RaftRecipePackBinding('group', 'border-top-left-radius', RaftRecipeTokenKind.number, 'radius.container'),
    RaftRecipePackBinding('group', 'border-top-right-radius', RaftRecipeTokenKind.number, 'radius.container'),
    RaftRecipePackBinding('group', 'border-bottom-left-radius', RaftRecipeTokenKind.number, 'radius.container'),
    RaftRecipePackBinding('group', 'border-bottom-right-radius', RaftRecipeTokenKind.number, 'radius.container'),
  ];

  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos, bindings: _packBindings);

  static RaftListRowRecipeStyle resolve({
    RaftListRowRecipeVariant? variant, bool? interactive, bool? attached, bool? cell, bool? wrap,
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([variant?.css, interactive?.toString(), attached?.toString(), cell?.toString(), wrap?.toString()], states, tokens);
    return RaftListRowRecipeStyle(
      group: s[0], root: s[1], icon: s[2], body: s[3], line: s[4], title: s[5], subtitle: s[6],
      description: s[7], meta: s[8], value: s[9], chevron: s[10]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1522, 2314, 1527, 2469, 2702, 1003, 1017, 973, 2850],
    [..._classPrefix2, 2407, 2406, 2408, 2397, 2404, 2401],
    [1522, 2748, 2049, 2054, 2816, 384, 378, 1697, 1696, 1695],
    [1522, 2314, 1523, 1527, 1587],
    [1522, 2314, 2049, 1590],
    [2314, 1523, 2927, 2838, 1580, 1680, 2815],
    [2314, 1523, 2927, 2849, 1578, 2812],
    [2314, 1523, 2927, 2840, 2813, 2980, 2869],
    [2314, 2927, 1577, 2868, 1578, 2809, 2814],
    [2161, 2748, 2927, 2875, 2814],
    [1522, 2748, 2049, 2054, 2814, 384, 378],
    [2314, 1523, 2927, 2840, 2813],
    [..._classPrefix3, 2388, 2387, 2389, 2385, 2386, 2404, 2401],
    [..._classPrefix5, 2407, 2406, 2408, 2397, 2404, 2401],
    [..._classPrefix4, 686],
    _classPrefix3,
    _classPrefix5,
    [..._classPrefix8, 2305, 2407, 2406, 2408, 2397, 2404, 2401],
    [..._classPrefix10, 2305, 2388, 2387, 2389, 2385, 2386, 2404, 2401],
    [..._classPrefix11, 2407, 2406, 2408, 2397, 2404, 2401],
    [..._classPrefix9, 2388, 2387, 2389, 2385, 2386, 2404, 2401],
    [..._classPrefix8, 908, 866, 920, 910, 892, 901, 881, 879, 686, 687],
    [..._classPrefix10, 687],
    _classPrefix11,
    _classPrefix9,
    [..._classPrefix13, 2407, 2406, 2408, 2397, 2404, 2401],
    [..._classPrefix14, 2388, 2387, 2389, 2385, 2386, 2404, 2401],
    _classPrefix13,
    _classPrefix14,
  ];
  static const List<int> _classPrefix0 = [1753, 1522, 2977, 2314, 2049, 1592, 2865, 1579, 2368, 585, 583, 584, 2812, 586, 2403, 2402, 2400, 2399, 1471, 1464, 1462, 1463, 824, 818, 816, 817];
  static const List<int> _classPrefix1 = [..._classPrefix0, 2309, 2666, 588];
  static const List<int> _classPrefix2 = [..._classPrefix1, 2672, 2641, 2464, 1544, 1545, 1421];
  static const List<int> _classPrefix3 = [..._classPrefix1, 2082, 2672, 2047, 997, 2744, 2464, 531, 532, 533, 2212, 530, 2597, 2529, 908, 866, 931, 876, 884, 897, 909, 900, 912, 877, 1541, 1542, 1420];
  static const List<int> _classPrefix4 = [..._classPrefix2, 908, 866, 920, 910, 892, 901, 881, 879];
  static const List<int> _classPrefix5 = [..._classPrefix4, 685, 726];
  static const List<int> _classPrefix6 = [..._classPrefix0, 2647, 587];
  static const List<int> _classPrefix7 = [..._classPrefix6, 2672, 2641, 2464, 1544, 1545, 1421];
  static const List<int> _classPrefix8 = [..._classPrefix7, 2612];
  static const List<int> _classPrefix9 = [..._classPrefix6, 2082, 2672, 2047, 997, 2744, 2464, 531, 532, 533, 2212, 530, 2597, 2529, 908, 866, 931, 876, 884, 897, 909, 900, 912, 877, 1541, 1542, 1420];
  static const List<int> _classPrefix10 = [..._classPrefix9, 2612];
  static const List<int> _classPrefix11 = [..._classPrefix7, 908, 866, 920, 910, 892, 901, 881, 879, 685, 726];
  static const List<int> _classPrefix12 = [1753, 1522, 2977, 2314, 2049, 1592, 2655, 2865, 1579, 2368, 585, 583, 584, 2812, 586, 2403, 2402, 2400, 2399, 1471, 1464, 1462, 1463, 824, 818, 816, 817];
  static const List<int> _classPrefix13 = [..._classPrefix12, 2672, 2641, 2464, 1544, 1545, 1421];
  static const List<int> _classPrefix14 = [..._classPrefix12, 2082, 2672, 2047, 997, 2744, 2464, 531, 532, 533, 2212, 530, 2597, 2529, 908, 866, 931, 876, 884, 897, 909, 900, 912, 877, 1541, 1542, 1420];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const _combos = RaftRecipeCombinationTable(48, [
    RaftRecipeCombinationColumn([], [0]),
    RaftRecipeCombinationColumn([(stride: 16, options: 3), (stride: 8, options: 2), (stride: 4, options: 2), (stride: 2, options: 2)], [1, 12, 13, 12, 14, 15, 16, 15, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 25, 26, 27, 28, 27, 28]),
    RaftRecipeCombinationColumn([], [2]),
    RaftRecipeCombinationColumn([], [3]),
    RaftRecipeCombinationColumn([], [4]),
    RaftRecipeCombinationColumn([], [5]),
    RaftRecipeCombinationColumn([], [6]),
    RaftRecipeCombinationColumn([(stride: 1, options: 2)], [7, 11]),
    RaftRecipeCombinationColumn([], [8]),
    RaftRecipeCombinationColumn([], [9]),
    RaftRecipeCombinationColumn([], [10]),
  ]);
}
