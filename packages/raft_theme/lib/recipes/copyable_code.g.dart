// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `copyableCode`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `size` axis of `copyableCode` (default `md`); `css` is the value as written in the raft-ui source.
enum RaftCopyableCodeRecipeSize {
  sm('sm'), md('md');
  const RaftCopyableCodeRecipeSize(this.css); final String css;
}

/// Resolved slots of [RaftCopyableCodeRecipe].
class RaftCopyableCodeRecipeStyle {
  const RaftCopyableCodeRecipeStyle({
    required this.root, required this.code, required this.codeInner, required this.action,
    required this.iconSwap});
  final RaftSlotStyle root, code, codeInner, action, iconSwap;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'code': code, 'codeInner': codeInner, 'action': action, 'iconSwap': iconSwap};
}

/// raft-ui recipe `copyableCode` (`dist/components/copyable-code/copyable-code.mjs`, index.mjs:4999).
///
/// Used by: CopyableCode, CopyableCodeAction, CopyableCodeRoot.
abstract final class RaftCopyableCodeRecipe {
  static const String recipeName = 'copyableCode';
  static const List<String> slotNames = ['root', 'code', 'codeInner', 'action', 'iconSwap'];
  static const List<RaftRecipeAxis> axes = [RaftRecipeAxis('size', ['sm', 'md'], 'md', false)];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftCopyableCodeRecipeStyle resolve({
    RaftCopyableCodeRecipeSize? size, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([size?.css], states, tokens);
    return RaftCopyableCodeRecipeStyle(root: s[0], code: s[1], codeInner: s[2], action: s[3], iconSwap: s[4]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1737, 1518, 2970, 2310, 2045, 1586],
    [..._classPrefix0, 2653],
    [997, 2970, 2310, 2170, 1036],
    [2741],
    [2665, 2024, 15, 19, 18, 22, 16, 17, 23, 2329, 1203, 1202, 1204, 1201, 1200, 1199, 1194, 1193, 1198, 1197, 1196, 1195, 2760, 20, 21],
    [..._classPrefix0, 2289, 2654],
  ];
  static const List<int> _classPrefix0 = [2310, 1519, 1573, 2696, 999, 1013, 970, 2860, 2843, 2632, 2061];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4], [0, 5, 2, 3, 4],
  ];
}
