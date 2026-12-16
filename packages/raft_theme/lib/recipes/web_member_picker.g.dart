// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `webMemberPicker`.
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
    [1042, 2631, 2608, 2490, 1575, 2834, 1568, 2845],
    [1042, 1518, 2310, 2047, 1587, 2694, 2631, 2719, 2307, 2661, 2559, 2565, 2858, 1575, 2868, 2388, 2386, 1281],
    [1576, 2843, 1979, 2310, 2920],
    [2631, 2646, 1575, 2833, 2845],
    [1518, 2310, 2045, 1585],
    [2288, 2310, 2476, 2089],
    [1611, 1618, 1597, 1606],
    [..._classPrefix0, 2288, 1519],
    [2288, 2310, 2476, 1519],
  ];
  static const List<int> _classPrefix0 = [1518, 2310, 1523, 2465, 2695, 999, 1013, 969];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7], [8, 1, 2, 3, 4, 5, 9, 7],
  ];
}
