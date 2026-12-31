// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `choiceList`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftChoiceListRecipe].
class RaftChoiceListRecipeStyle {
  const RaftChoiceListRecipeStyle({
    required this.root, required this.searchInput, required this.frame, required this.scroller,
    required this.rows, required this.group, required this.section, required this.heading, required this.item,
    required this.media, required this.body, required this.label, required this.description,
    required this.meta, required this.metaGrouped, required this.metaGroups, required this.metaGroup,
    required this.metaSeparator, required this.metaFacts, required this.metaFact, required this.action,
    required this.note, required this.footer});
  final RaftSlotStyle
    root, searchInput, frame, scroller, rows, group, section, heading, item, media, body, label, description,
    meta, metaGrouped, metaGroups, metaGroup, metaSeparator, metaFacts, metaFact, action, note, footer;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'searchInput': searchInput, 'frame': frame, 'scroller': scroller, 'rows': rows,
    'group': group, 'section': section, 'heading': heading, 'item': item, 'media': media, 'body': body,
    'label': label, 'description': description, 'meta': meta, 'metaGrouped': metaGrouped,
    'metaGroups': metaGroups, 'metaGroup': metaGroup, 'metaSeparator': metaSeparator, 'metaFacts': metaFacts,
    'metaFact': metaFact, 'action': action, 'note': note, 'footer': footer};
}

/// raft-ui recipe `choiceList` (`dist/components/choice-list/choice-list.recipe.mjs`, index.mjs:33142).
///
/// Used by: ChoiceList.
abstract final class RaftChoiceListRecipe {
  static const String recipeName = 'choiceList';
  static const List<String> slotNames = [
    'root', 'searchInput', 'frame', 'scroller', 'rows', 'group', 'section', 'heading', 'item', 'media',
    'body', 'label', 'description', 'meta', 'metaGrouped', 'metaGroups', 'metaGroup', 'metaSeparator',
    'metaFacts', 'metaFact', 'action', 'note', 'footer'
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('scroll', ['true', 'false'], null, true),
    RaftRecipeAxis('fill', ['true', 'false'], null, true),
    RaftRecipeAxis('hasAction', ['true', 'false'], null, true)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftChoiceListRecipeStyle resolve({
    bool? scroll, bool? fill, bool? hasAction, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([scroll?.toString(), fill?.toString(), hasAction?.toString()], states, tokens);
    return RaftChoiceListRecipeStyle(
      root: s[0], searchInput: s[1], frame: s[2], scroller: s[3], rows: s[4], group: s[5], section: s[6],
      heading: s[7], item: s[8], media: s[9], body: s[10], label: s[11], description: s[12], meta: s[13],
      metaGrouped: s[14], metaGroups: s[15], metaGroup: s[16], metaSeparator: s[17], metaFacts: s[18],
      metaFact: s[19], action: s[20], note: s[21], footer: s[22]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1615, 2314, 1590],
    [281],
    _classPrefix0,
    [2292, 2314, 2480],
    [1615, 1622, 1601, 1610],
    [1046, 1051, 1615, 1627, 1630, 1601, 1610],
    [1046, 1051, 1615, 1627, 1630],
    [1046, 2638, 2615, 2494, 1579, 2841, 1572, 2852],
    _classPrefix1,
    [1522, 1827, 2748, 2049, 1982],
    [1615, 2314, 1523, 1587],
    [2927, 1580, 2850, 1983],
    [1001, 2927, 1579, 2849, 1578, 2855, 1984],
    [1001, 2472, 1579, 2849, 1578, 2855, 1984],
    [2344, 1522, 1531, 2049],
    [1522, 2314, 2049],
    [2960, 2748, 2843],
    [2314],
    [2981],
    [2672, 3000, 1052, 1522, 1827, 2049, 2734, 2585, 2356, 2564, 1579, 2875],
    [2638, 2653, 1579, 2840, 2852],
    [2748, 1024, 1018, 2480],
    [..._classPrefix1, 2587],
    [2314, 1590, 1522, 2292, 1523, 1527],
    [..._classPrefix0, 2292, 1523],
    [2292, 2314, 2480, 1523],
    [2672, 3000, 1052, 1522, 1827, 2049, 2734, 2356, 2564, 1579, 2875, 2590],
    [..._classPrefix1, 2588],
    [2292, 2314, 2480, 2093],
    [2292, 2314, 2480, 2093, 1523],
  ];
  static const List<int> _classPrefix0 = [1522, 2314, 1527, 2469, 2702, 1003, 1017, 973];
  static const List<int> _classPrefix1 = [1046, 1522, 2314, 2051, 1591, 2701, 2638, 2726, 2311, 2668, 2563, 2569, 2865, 1579, 2875, 2392, 2390, 1285];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    ..._combinationBlock1,
    ..._combinationBlock2,
    [23, 1, 24, 29, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 13, 14, 15, 16, 17, 18, 26, 20, 21],
    [23, 1, 24, 29, 4, 5, 6, 7, 27, 9, 10, 11, 12, 12, 13, 14, 15, 16, 17, 18, 26, 20, 21],
    [23, 1, 24, 29, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 13, 14, 15, 16, 17, 18, 26, 20, 21],
    ..._combinationBlock2,
    ..._combinationBlock1,
  ];

  static const List<List<int>> _combinationBlock0 = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21],
    [0, 1, 2, 3, 4, 5, 6, 7, 22, 9, 10, 11, 12, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21],
  ];

  static const List<List<int>> _combinationBlock1 = [
    ..._combinationBlock0,
    [23, 1, 24, 25, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 13, 14, 15, 16, 17, 18, 26, 20, 21],
    [23, 1, 24, 25, 4, 5, 6, 7, 27, 9, 10, 11, 12, 12, 13, 14, 15, 16, 17, 18, 26, 20, 21],
    [23, 1, 24, 25, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 13, 14, 15, 16, 17, 18, 26, 20, 21],
    ..._combinationBlock0,
  ];

  static const List<List<int>> _combinationBlock2 = [
    [0, 1, 2, 28, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 13, 14, 15, 16, 17, 18, 26, 20, 21],
    [0, 1, 2, 28, 4, 5, 6, 7, 27, 9, 10, 11, 12, 12, 13, 14, 15, 16, 17, 18, 26, 20, 21],
    [0, 1, 2, 28, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 13, 14, 15, 16, 17, 18, 26, 20, 21],
  ];
}
