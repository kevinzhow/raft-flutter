// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `listRow`.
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
    [1518, 2310, 1523, 2465, 2695, 999, 1013, 969, 2843],
    [..._classPrefix2, 2403, 2402, 2404, 2393, 2400, 2397],
    [1518, 2741, 2045, 2050, 2809, 382, 376, 1693, 1692, 1691],
    [1518, 2310, 1519, 1523, 1583],
    [1518, 2310, 2045, 1586],
    [2310, 1519, 2920, 2831, 1576, 1676, 2808],
    [2310, 1519, 2920, 2842, 1574, 2805],
    [2310, 1519, 2920, 2833, 2806, 2973, 2862],
    [2310, 2920, 1573, 2861, 1574, 2802, 2807],
    [2157, 2741, 2920, 2868, 2807],
    [1518, 2741, 2045, 2050, 2807, 382, 376],
    [2310, 1519, 2920, 2833, 2806],
    [..._classPrefix3, 2384, 2383, 2385, 2381, 2382, 2400, 2397],
    [..._classPrefix5, 2403, 2402, 2404, 2393, 2400, 2397],
    [..._classPrefix4, 682],
    _classPrefix3,
    _classPrefix5,
    [..._classPrefix8, 2301, 2403, 2402, 2404, 2393, 2400, 2397],
    [..._classPrefix10, 2301, 2384, 2383, 2385, 2381, 2382, 2400, 2397],
    [..._classPrefix11, 2403, 2402, 2404, 2393, 2400, 2397],
    [..._classPrefix9, 2384, 2383, 2385, 2381, 2382, 2400, 2397],
    [..._classPrefix8, 904, 862, 916, 906, 888, 897, 877, 875, 682, 683],
    [..._classPrefix10, 683],
    _classPrefix11,
    _classPrefix9,
    [..._classPrefix13, 2403, 2402, 2404, 2393, 2400, 2397],
    [..._classPrefix14, 2384, 2383, 2385, 2381, 2382, 2400, 2397],
    _classPrefix13,
    _classPrefix14,
  ];
  static const List<int> _classPrefix0 = [1749, 1518, 2970, 2310, 2045, 1588, 2858, 1575, 2364, 583, 581, 582, 2805, 584, 2399, 2398, 2396, 2395, 1467, 1460, 1458, 1459, 820, 814, 812, 813];
  static const List<int> _classPrefix1 = [..._classPrefix0, 2305, 2659, 586];
  static const List<int> _classPrefix2 = [..._classPrefix1, 2665, 2634, 2460, 1540, 1541, 1417];
  static const List<int> _classPrefix3 = [..._classPrefix1, 2078, 2665, 2043, 993, 2737, 2460, 529, 530, 531, 2208, 528, 2590, 2525, 904, 862, 927, 872, 880, 893, 905, 896, 908, 873, 1537, 1538, 1416];
  static const List<int> _classPrefix4 = [..._classPrefix2, 904, 862, 916, 906, 888, 897, 877, 875];
  static const List<int> _classPrefix5 = [..._classPrefix4, 681, 722];
  static const List<int> _classPrefix6 = [..._classPrefix0, 2640, 585];
  static const List<int> _classPrefix7 = [..._classPrefix6, 2665, 2634, 2460, 1540, 1541, 1417];
  static const List<int> _classPrefix8 = [..._classPrefix7, 2605];
  static const List<int> _classPrefix9 = [..._classPrefix6, 2078, 2665, 2043, 993, 2737, 2460, 529, 530, 531, 2208, 528, 2590, 2525, 904, 862, 927, 872, 880, 893, 905, 896, 908, 873, 1537, 1538, 1416];
  static const List<int> _classPrefix10 = [..._classPrefix9, 2605];
  static const List<int> _classPrefix11 = [..._classPrefix7, 904, 862, 916, 906, 888, 897, 877, 875, 681, 722];
  static const List<int> _classPrefix12 = [1749, 1518, 2970, 2310, 2045, 1588, 2648, 2858, 1575, 2364, 583, 581, 582, 2805, 584, 2399, 2398, 2396, 2395, 1467, 1460, 1458, 1459, 820, 814, 812, 813];
  static const List<int> _classPrefix13 = [..._classPrefix12, 2665, 2634, 2460, 1540, 1541, 1417];
  static const List<int> _classPrefix14 = [..._classPrefix12, 2078, 2665, 2043, 993, 2737, 2460, 529, 530, 531, 2208, 528, 2590, 2525, 904, 862, 927, 872, 880, 893, 905, 896, 908, 873, 1537, 1538, 1416];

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
