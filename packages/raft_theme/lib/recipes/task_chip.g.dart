// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `taskChip`.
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

/// raft-ui recipe `taskChip` (`dist/components/tasks/task-chip.mjs`, index.mjs:25738).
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
    [..._classPrefix0, 1821, 2048, 1589, 2694, 2646, 2662, 377, 2828, 2064],
    [..._classPrefix0, 2048, 2694, 377, 2828, 2064, 1803, 1588, 2645, 2649],
    [2027, 2174, 2049, 1589, 807, 2469, 2637, 2648, 721, 2068, 2907, 2981, 378, 381, 2368, 2728, 1547, 1552, 1550, 1004, 1579, 1580, 2850, 359, 361, 699, 700, 698, 1555, 1562],
    [..._classPrefix1, 1821, 2048, 1589, 2694, 2646, 2662, 377, 2828, 2064],
    [..._classPrefix1, 2048, 2694, 377, 2828, 2064, 1803, 1588, 2645, 2649],
    [..._classPrefix2, 997, 2033, 2037, 2048, 1588, 2636, 2648, 807, 1853, 720, 2070, 1580, 2711, 382, 377, 360],
    [..._classPrefix3, 1821, 2048, 1589, 2694, 2646, 2662, 377, 2828, 2064],
    [..._classPrefix3, 2048, 2694, 377, 2828, 2064, 1803, 1588, 2645, 2649],
    [..._classPrefix2, 996, 2048, 1588, 2636, 2648, 807, 1853, 720, 2070, 1580, 2711, 382, 377, 360],
    [..._classPrefix4, 1821, 2048, 1589, 2694, 2646, 2662, 377, 2828, 2064],
    [..._classPrefix4, 2048, 2694, 377, 2828, 2064, 1803, 1588, 2645, 2649],
    [..._classPrefix2, 994, 2048, 1588, 2636, 2648, 807, 1853, 720, 2070, 1580, 2711, 382, 377, 360],
    [..._classPrefix5, 1821, 2048, 1589, 2694, 2646, 2662, 377, 2828, 2064],
    [..._classPrefix5, 2048, 2694, 377, 2828, 2064, 1803, 1588, 2645, 2649],
    [..._classPrefix2, 995, 2048, 1588, 2636, 2648, 807, 1853, 720, 2070, 1580, 2711, 382, 377, 360],
    [..._classPrefix6, 1821, 2048, 1589, 2694, 2646, 2662, 377, 2828, 2064],
    [..._classPrefix6, 2048, 2694, 377, 2828, 2064, 1803, 1588, 2645, 2649],
    [..._classPrefix2, 993, 2048, 1588, 2636, 2648, 807, 1853, 720, 2070, 1580, 2711, 382, 377, 360],
    [..._classPrefix7, 1821, 2048, 1589, 2694, 2646, 2662, 377, 2828, 2064],
    [..._classPrefix7, 2048, 2694, 377, 2828, 2064, 1803, 1588, 2645, 2649],
    [..._classPrefix2, 992, 2048, 1588, 2636, 2648, 807, 1853, 720, 2070, 1580, 2711, 382, 377, 360],
  ];
  static const List<int> _classPrefix0 = [2027, 2174, 807, 2469, 721, 2907, 2981, 378, 381, 2368, 2728, 1547, 1552, 1550, 1004, 1579, 1580, 2850, 359, 361, 699, 700, 698, 1555, 1562];
  static const List<int> _classPrefix1 = [..._classPrefix0, 997, 2033, 2037];
  static const List<int> _classPrefix2 = [2027, 2174, 2469, 2907, 2981, 378, 2368, 2728, 1547, 1552, 1550, 1004, 1579, 2850, 361, 699, 700, 698, 1555, 1562];
  static const List<int> _classPrefix3 = [..._classPrefix0, 996];
  static const List<int> _classPrefix4 = [..._classPrefix0, 994];
  static const List<int> _classPrefix5 = [..._classPrefix0, 995];
  static const List<int> _classPrefix6 = [..._classPrefix0, 993];
  static const List<int> _classPrefix7 = [..._classPrefix0, 992];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0], [1], [2], [2], [3], [4], [5], [5], [6], [7], [8], [8], [9], [10], [11], [11], [12], [13], [14], [14],
    [15], [16], [17], [17], [18], [19], [20], [20],
  ];
}
