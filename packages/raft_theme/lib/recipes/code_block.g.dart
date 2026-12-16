// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `codeBlock`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftCodeBlockRecipe].
class RaftCodeBlockRecipeStyle {
  const RaftCodeBlockRecipeStyle({
    required this.root, required this.header, required this.title, required this.actions,
    required this.corner, required this.body, required this.action, required this.wrapToggle,
    required this.preWrap});
  final RaftSlotStyle root, header, title, actions, corner, body, action, wrapToggle, preWrap;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'header': header, 'title': title, 'actions': actions, 'corner': corner, 'body': body,
    'action': action, 'wrapToggle': wrapToggle, 'preWrap': preWrap};
}

/// raft-ui recipe `codeBlock` (`dist/components/code-block/code-block.recipe.mjs`, index.mjs:13222).
///
/// Used by: CodeBlock, CodeBlockAction, CodeBlockActions, CodeBlockBody, CodeBlockHeader, CodeBlockPre, CodeBlockTitle, CodeBlockWrapToggle.
abstract final class RaftCodeBlockRecipe {
  static const String recipeName = 'codeBlock';
  static const List<String> slotNames = [
    'root', 'header', 'title', 'actions', 'corner', 'body', 'action', 'wrapToggle', 'preWrap'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftCodeBlockRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftCodeBlockRecipeStyle(
      root: s[0], header: s[1], title: s[2], actions: s[3], corner: s[4], body: s[5], action: s[6],
      wrapToggle: s[7], preWrap: s[8]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1735, 2665, 2359, 2310, 533, 2464, 2626, 2488, 2695, 999, 1013, 970, 2843],
    [1518, 1770, 2045, 1586, 1002, 1013, 2591, 2517, 1573, 2861, 2845],
    [2310, 1519, 2920, 1573, 2861],
    [2328, 1518, 2045, 1584, 668, 672, 673, 669, 671, 670],
    [2569, 729, 2993, 2750, 1214, 1213, 1211, 1212, 1925],
    [2665, 1611, 2310, 1618, 2047, 83, 2480, 1573, 464, 463, 460, 461, 2632, 2646, 2860, 2843, 465, 1060],
    [2023, 2741, 2045, 2050, 1551, 2765, 2694, 2270, 2266, 2843, 1936, 735, 1554, 1558, 486],
    [2023, 2741, 2045, 2050, 1551, 2781, 2694, 2266, 1001, 1023, 2843, 1936, 735, 1398, 1397, 1403, 1401, 1402, 1400, 1394, 1395, 1558, 486],
    [2976, 2979],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8],
  ];
}
