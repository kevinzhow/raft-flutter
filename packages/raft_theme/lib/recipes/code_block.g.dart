// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `codeBlock`.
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
    [1739, 2672, 2363, 2314, 535, 2468, 2633, 2492, 2702, 1003, 1017, 974, 2850],
    [1522, 1774, 2049, 1590, 1006, 1017, 2598, 2521, 1577, 2868, 2852],
    [2314, 1523, 2927, 1577, 2868],
    [2332, 1522, 2049, 1588, 677, 676, 671, 673, 672, 675, 670, 674, 2574, 2579, 2578],
    [2573, 733, 3000, 2757, 1218, 1217, 1215, 1216, 1929],
    [2672, 1615, 2314, 1621, 2051, 83, 101, 301, 2484, 1577, 466, 465, 462, 463, 2639, 2653, 2867, 2850, 467, 1064],
    [2027, 2748, 2049, 2054, 1555, 2772, 2701, 2274, 2270, 2850, 1940, 739, 1558, 1562, 488],
    [2027, 2748, 2049, 2054, 1555, 2788, 2701, 2270, 1005, 1027, 2850, 1940, 739, 1402, 1401, 1407, 1405, 1406, 1404, 1398, 1399, 1562, 488],
    [2983, 2986],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8],
  ];
}
