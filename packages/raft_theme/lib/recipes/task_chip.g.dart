// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `taskChip`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `status` axis of `taskChip`; `css` is the value as written in the raft-ui source.
enum RaftTaskChipRecipeStatus {
    backlog('backlog'), todo('todo'), inProgress('in-progress'), inReview('in-review'), done('done'),
    closed('closed');
  const RaftTaskChipRecipeStatus(this.css); final String css;
}

/// `variant` axis of `taskChip` (default `default`); `css` is the value as written in the raft-ui source.
enum RaftTaskChipRecipeVariant {
  default_('default'), inline('inline');
  const RaftTaskChipRecipeVariant(this.css); final String css;
}

/// `size` axis of `taskChip` (default `default`); `css` is the value as written in the raft-ui source.
enum RaftTaskChipRecipeSize {
  default_('default'), sm('sm');
  const RaftTaskChipRecipeSize(this.css); final String css;
}

/// Resolved slots of [RaftTaskChipRecipe].
class RaftTaskChipRecipeStyle {
  const RaftTaskChipRecipeStyle({required this.root});
  final RaftSlotStyle root;
  Map<String, RaftSlotStyle> get slots => {'root': root};
}

/// raft-ui recipe `taskChip` (`dist/components/tasks/task-chip.mjs`, index.mjs:25733).
///
/// Used by: TaskChip.
abstract final class RaftTaskChipRecipe {
  static const String recipeName = 'taskChip';
  static const List<String> slotNames = ['root'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('status', ['backlog', 'todo', 'in-progress', 'in-review', 'done', 'closed'], null, true),
    RaftRecipeAxis('variant', ['default', 'inline'], 'default', false),
    RaftRecipeAxis('size', ['default', 'sm'], 'default', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftTaskChipRecipeStyle resolve({
    RaftTaskChipRecipeStatus? status, RaftTaskChipRecipeVariant? variant, RaftTaskChipRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([status?.css, variant?.css, size?.css], states, tokens);
    return RaftTaskChipRecipeStyle(root: s[0]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [..._classPrefix0, 1817, 2044, 1585, 2687, 2639, 2655, 375, 2821, 2060],
    [..._classPrefix0, 2044, 2687, 375, 2821, 2060, 1799, 1584, 2638, 2642],
    [2023, 2170, 2045, 1585, 803, 2465, 2630, 2641, 717, 2064, 2900, 2974, 376, 379, 2364, 2721, 1543, 1548, 1546, 1000, 1575, 1576, 2843, 357, 359, 695, 696, 694, 1551, 1558],
    [..._classPrefix1, 1817, 2044, 1585, 2687, 2639, 2655, 375, 2821, 2060],
    [..._classPrefix1, 2044, 2687, 375, 2821, 2060, 1799, 1584, 2638, 2642],
    [..._classPrefix2, 993, 2029, 2033, 2044, 1584, 2629, 2641, 803, 1849, 716, 2066, 1576, 2704, 380, 375, 358],
    [..._classPrefix3, 1817, 2044, 1585, 2687, 2639, 2655, 375, 2821, 2060],
    [..._classPrefix3, 2044, 2687, 375, 2821, 2060, 1799, 1584, 2638, 2642],
    [..._classPrefix2, 992, 2044, 1584, 2629, 2641, 803, 1849, 716, 2066, 1576, 2704, 380, 375, 358],
    [..._classPrefix4, 1817, 2044, 1585, 2687, 2639, 2655, 375, 2821, 2060],
    [..._classPrefix4, 2044, 2687, 375, 2821, 2060, 1799, 1584, 2638, 2642],
    [..._classPrefix2, 990, 2044, 1584, 2629, 2641, 803, 1849, 716, 2066, 1576, 2704, 380, 375, 358],
    [..._classPrefix5, 1817, 2044, 1585, 2687, 2639, 2655, 375, 2821, 2060],
    [..._classPrefix5, 2044, 2687, 375, 2821, 2060, 1799, 1584, 2638, 2642],
    [..._classPrefix2, 991, 2044, 1584, 2629, 2641, 803, 1849, 716, 2066, 1576, 2704, 380, 375, 358],
    [..._classPrefix6, 1817, 2044, 1585, 2687, 2639, 2655, 375, 2821, 2060],
    [..._classPrefix6, 2044, 2687, 375, 2821, 2060, 1799, 1584, 2638, 2642],
    [..._classPrefix2, 989, 2044, 1584, 2629, 2641, 803, 1849, 716, 2066, 1576, 2704, 380, 375, 358],
    [..._classPrefix7, 1817, 2044, 1585, 2687, 2639, 2655, 375, 2821, 2060],
    [..._classPrefix7, 2044, 2687, 375, 2821, 2060, 1799, 1584, 2638, 2642],
    [..._classPrefix2, 988, 2044, 1584, 2629, 2641, 803, 1849, 716, 2066, 1576, 2704, 380, 375, 358],
  ];
  static const List<int> _classPrefix0 = [2023, 2170, 803, 2465, 717, 2900, 2974, 376, 379, 2364, 2721, 1543, 1548, 1546, 1000, 1575, 1576, 2843, 357, 359, 695, 696, 694, 1551, 1558];
  static const List<int> _classPrefix1 = [..._classPrefix0, 993, 2029, 2033];
  static const List<int> _classPrefix2 = [2023, 2170, 2465, 2900, 2974, 376, 2364, 2721, 1543, 1548, 1546, 1000, 1575, 2843, 359, 695, 696, 694, 1551, 1558];
  static const List<int> _classPrefix3 = [..._classPrefix0, 992];
  static const List<int> _classPrefix4 = [..._classPrefix0, 990];
  static const List<int> _classPrefix5 = [..._classPrefix0, 991];
  static const List<int> _classPrefix6 = [..._classPrefix0, 989];
  static const List<int> _classPrefix7 = [..._classPrefix0, 988];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0], [1], [2], [2], [3], [4], [5], [5], [6], [7], [8], [8], [9], [10], [11], [11], [12], [13], [14], [14],
    [15], [16], [17], [17], [18], [19], [20], [20],
  ];
}
