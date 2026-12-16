// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `webDialogCard`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `presentation` axis of `webDialogCard` (default `centered`); `css` is the value as written in the raft-ui source.
enum RaftWebDialogCardRecipePresentation {
  centered('centered'), sheet('sheet');
  const RaftWebDialogCardRecipePresentation(this.css); final String css;
}

/// Resolved slots of [RaftWebDialogCardRecipe].
class RaftWebDialogCardRecipeStyle {
  const RaftWebDialogCardRecipeStyle({
    required this.root, required this.header, required this.scrollArea, required this.body,
    required this.description, required this.title, required this.close, required this.defaultWidth,
    required this.glyph});
  final RaftSlotStyle root, header, scrollArea, body, description, title, close, defaultWidth, glyph;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'header': header, 'scrollArea': scrollArea, 'body': body, 'description': description,
    'title': title, 'close': close, 'defaultWidth': defaultWidth, 'glyph': glyph};
}

/// raft-ui recipe `webDialogCard` (`Web src/components/ui/DialogCard.tsx sha256:0bb808b3b4694099b983cc3fb83981d6e61ee5acfb9a887078d56c0f2e31d1e0; src/components/ui/headEdges.ts sha256:aa41d09b463a41ad21f74f21ac0268c502181f553505e06637c22361f0b48d5d; src/components/ui/NarrowDialog.tsx sha256:2ec2678935b9b80ea8cdd4c65a0643bd136c3387a7737d707f4082caee9dcf7e; src/components/ui/narrowSheet.ts sha256:043a8bafadc347d462390c4c5447c83b932fd669868ffc096af1271fbb027bb7`, index.mjs:1).
///
/// Used by: DialogCard.
abstract final class RaftWebDialogCardRecipe {
  static const String recipeName = 'webDialogCard';
  static const List<String> slotNames = [
    'root', 'header', 'scrollArea', 'body', 'description', 'title', 'close', 'defaultWidth', 'glyph'
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('presentation', ['centered', 'sheet'], 'centered', false),
    RaftRecipeAxis('description', ['true', 'false'], 'false', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftWebDialogCardRecipeStyle resolve({
    RaftWebDialogCardRecipePresentation? presentation, bool? description,
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([presentation?.css, description?.toString()], states, tokens);
    return RaftWebDialogCardRecipeStyle(
      root: s[0], header: s[1], scrollArea: s[2], body: s[3], description: s[4], title: s[5], close: s[6],
      defaultWidth: s[7], glyph: s[8]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1517, 2888, 2072, 2987, 1518, 2961, 207, 1523, 2095, 2460, 2464, 2697, 973, 2843, 2736, 2677, 2681, 2172],
    [1518, 2047, 2049, 1586],
    [2288, 1519],
    [1518, 2310, 1523, 2481, 2248],
    [2081, 1575, 2868, 2848, 2181, 2344],
    [2081, 1568, 2310, 1575, 2854, 2843],
    [196, 186, 2204, 2741],
    [2172],
    [2769],
    [2181, 1518, 2047, 2049, 1586],
    [],
    [2987, 1517, 2037, 2895, 1025, 2070, 1776, 2094, 2970, 2173, 2917, 2905, 1482, 1494, 2334, 2464, 2701, 2705, 973, 2736, 2677, 2681, 2363, 1518, 1523, 2843, 2460, 2592, 2527, 424, 423, 422, 421, 319, 317, 323, 318, 316, 321, 322, 320, 1422, 1419, 1423],
    [1960, 1954, 1518, 1780, 2741, 2045, 1588, 2120, 2622, 292, 295, 1002, 1014, 968, 2843, 2131, 2134, 2136],
    [2634, 2611, 2503],
    [2081, 1575, 2868, 2848, 2180],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8], [0, 9, 2, 3, 10, 5, 6, 7, 8], [11, 12, 2, 13, 14, 5, 6, 7, 8],
    [11, 12, 2, 13, 10, 5, 6, 7, 8],
  ];
}
