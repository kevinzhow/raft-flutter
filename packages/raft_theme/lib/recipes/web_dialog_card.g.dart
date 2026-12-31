// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `webDialogCard`.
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
    [1521, 2895, 2076, 2994, 1522, 2968, 208, 1527, 2099, 2464, 2468, 2704, 977, 2850, 2743, 2684, 2688, 2176],
    [1522, 2051, 2053, 1590],
    [2292, 1523],
    [1522, 2314, 1527, 2485, 2252],
    [2085, 1579, 2875, 2855, 2185, 2348],
    [2085, 1572, 2314, 1579, 2861, 2850],
    [197, 187, 2208, 2748],
    [2176],
    [2776],
    [2185, 1522, 2051, 2053, 1590],
    [],
    [2994, 1521, 2041, 2902, 1029, 2074, 1780, 2098, 2977, 2177, 2924, 2912, 1486, 1498, 2338, 2468, 2708, 2712, 977, 2743, 2684, 2688, 2367, 1522, 1527, 2850, 2464, 2599, 2531, 426, 425, 424, 423, 321, 319, 325, 320, 318, 323, 324, 322, 1426, 1423, 1427],
    [1964, 1958, 1522, 1784, 2748, 2049, 1592, 2124, 2629, 293, 296, 1006, 1018, 972, 2850, 2135, 2138, 2140],
    [2641, 2618, 2507],
    [2085, 1579, 2875, 2855, 2184],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8], [0, 9, 2, 3, 10, 5, 6, 7, 8], [11, 12, 2, 13, 14, 5, 6, 7, 8],
    [11, 12, 2, 13, 10, 5, 6, 7, 8],
  ];
}
