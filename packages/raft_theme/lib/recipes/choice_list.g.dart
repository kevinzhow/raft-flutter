// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `choiceList`.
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

/// raft-ui recipe `choiceList` (`dist/components/choice-list/choice-list.recipe.mjs`, index.mjs:33137).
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
    [1611, 2310, 1586],
    [280],
    _classPrefix0,
    [2288, 2310, 2476],
    [1611, 1618, 1597, 1606],
    [1042, 1047, 1611, 1623, 1626, 1597, 1606],
    [1042, 1047, 1611, 1623, 1626],
    [1042, 2631, 2608, 2490, 1575, 2834, 1568, 2845],
    _classPrefix1,
    [1518, 1823, 2741, 2045, 1978],
    [1611, 2310, 1519, 1583],
    [2920, 1576, 2843, 1979],
    [997, 2920, 1575, 2842, 1574, 2848, 1980],
    [997, 2468, 1575, 2842, 1574, 2848, 1980],
    [2340, 1518, 1527, 2045],
    [1518, 2310, 2045],
    [2953, 2741, 2836],
    [2310],
    [2974],
    [2665, 2993, 1048, 1518, 1823, 2045, 2727, 2578, 2352, 2560, 1575, 2868],
    [2631, 2646, 1575, 2833, 2845],
    [2741, 1020, 1014, 2476],
    [..._classPrefix1, 2580],
    [2310, 1586, 1518, 2288, 1519, 1523],
    [..._classPrefix0, 2288, 1519],
    [2288, 2310, 2476, 1519],
    [2665, 2993, 1048, 1518, 1823, 2045, 2727, 2352, 2560, 1575, 2868, 2583],
    [..._classPrefix1, 2581],
    [2288, 2310, 2476, 2089],
    [2288, 2310, 2476, 2089, 1519],
  ];
  static const List<int> _classPrefix0 = [1518, 2310, 1523, 2465, 2695, 999, 1013, 969];
  static const List<int> _classPrefix1 = [1042, 1518, 2310, 2047, 1587, 2694, 2631, 2719, 2307, 2661, 2559, 2565, 2858, 1575, 2868, 2388, 2386, 1281];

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
