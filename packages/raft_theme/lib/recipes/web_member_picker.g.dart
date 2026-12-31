// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `webMemberPicker`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftWebMemberPickerRecipe].
class RaftWebMemberPickerRecipeStyle {
  const RaftWebMemberPickerRecipeStyle({
    required this.root, required this.group, required this.row, required this.label, required this.empty,
    required this.badge, required this.scroller, required this.rows});
  final RaftSlotStyle root, group, row, label, empty, badge, scroller, rows;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'group': group, 'row': row, 'label': label, 'empty': empty, 'badge': badge,
    'scroller': scroller, 'rows': rows};
}

/// raft-ui recipe `webMemberPicker` (`Web src/components/channel/MemberChoiceList.tsx sha256:5634b162f13022036856a584eb8ca41f375f650ac998d071a4ee0699842f69fe`, index.mjs:1).
///
/// Used by: MemberChoiceList.
abstract final class RaftWebMemberPickerRecipe {
  static const String recipeName = 'webMemberPicker';
  static const List<String> slotNames = [
    'root', 'group', 'row', 'label', 'empty', 'badge', 'scroller', 'rows'
  ];
  static const List<RaftRecipeAxis> axes = [RaftRecipeAxis('fill', ['false', 'true'], 'false', false)];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftWebMemberPickerRecipeStyle resolve({
    bool? fill, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([fill?.toString()], states, tokens);
    return RaftWebMemberPickerRecipeStyle(
      root: s[0], group: s[1], row: s[2], label: s[3], empty: s[4], badge: s[5], scroller: s[6], rows: s[7]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    _classPrefix0,
    [1046, 2638, 2615, 2494, 1579, 2841, 1572, 2852],
    [1046, 1522, 2314, 2051, 1591, 2701, 2638, 2726, 2311, 2668, 2563, 2569, 2865, 1579, 2875, 2392, 2390, 1285],
    [1580, 2850, 1983, 2314, 2927],
    [2638, 2653, 1579, 2840, 2852],
    [1522, 2314, 2049, 1589],
    [2292, 2314, 2480, 2093],
    [1615, 1622, 1601, 1610],
    [..._classPrefix0, 2292, 1523],
    [2292, 2314, 2480, 1523],
  ];
  static const List<int> _classPrefix0 = [1522, 2314, 1527, 2469, 2702, 1003, 1017, 973];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7], [8, 1, 2, 3, 4, 5, 9, 7],
  ];
}
