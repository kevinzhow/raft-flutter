// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `copyableCode`.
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
    [1741, 1522, 2977, 2314, 2049, 1590],
    [..._classPrefix0, 2660],
    [1001, 2977, 2314, 2174, 1040],
    [2748],
    [2672, 2028, 15, 19, 18, 22, 16, 17, 23, 2333, 1207, 1206, 1208, 1205, 1204, 1203, 1198, 1197, 1202, 1201, 1200, 1199, 2767, 20, 21],
    [..._classPrefix0, 2293, 2661],
  ];
  static const List<int> _classPrefix0 = [2314, 1523, 1577, 2703, 1003, 1017, 974, 2867, 2850, 2639, 2065];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4], [0, 5, 2, 3, 4],
  ];
}
