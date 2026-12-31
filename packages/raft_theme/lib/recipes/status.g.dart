// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `status`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `variant` axis of `status` (default `default`); `css` is the value as written in the raft-ui source.
enum RaftStatusRecipeVariant {
    default_('default'), primary('primary'), information('information'), muted('muted'), accent('accent'),
    success('success'), warning('warning'), danger('danger');
  const RaftStatusRecipeVariant(this.css); final String css;
}

/// `size` axis of `status` (default `md`); `css` is the value as written in the raft-ui source.
enum RaftStatusRecipeSize {
  xs('xs'), sm('sm'), md('md'), lg('lg');
  const RaftStatusRecipeSize(this.css); final String css;
}

/// Resolved slots of [RaftStatusRecipe].
class RaftStatusRecipeStyle {
  const RaftStatusRecipeStyle({required this.root});
  final RaftSlotStyle root;
  Map<String, RaftSlotStyle> get slots => {'root': root};
}

/// raft-ui recipe `status` (`dist/components/status/status.mjs`, index.mjs:4714).
///
/// Used by: Status.
abstract final class RaftStatusRecipe {
  static const String recipeName = 'status';
  static const List<String> slotNames = ['root'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('variant', ['default', 'primary', 'information', 'muted', 'accent', 'success', 'warning', 'danger'], 'default', false),
    RaftRecipeAxis('size', ['xs', 'sm', 'md', 'lg'], 'md', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftStatusRecipeStyle resolve({
    RaftStatusRecipeVariant? variant, RaftStatusRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([variant?.css, size?.css], states, tokens);
    return RaftStatusRecipeStyle(root: s[0]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2672, 2026, 2748, 942, 1022, 627, 2758, 2696, 1003],
    [..._classPrefix0, 2763],
    [..._classPrefix0, 2764],
    [..._classPrefix0, 2774],
    [2672, 2026, 2748, 942, 1022, 626, 2758, 2696, 1003],
    [..._classPrefix1, 2763],
    [..._classPrefix1, 2764],
    [..._classPrefix1, 2774],
    [2672, 2026, 2748, 942, 1022, 624, 2758, 2696, 1003],
    [..._classPrefix2, 2763],
    [..._classPrefix2, 2764],
    [..._classPrefix2, 2774],
    [2672, 2026, 2748, 942, 1022, 625, 2758, 2696, 1003],
    [..._classPrefix3, 2763],
    [..._classPrefix3, 2764],
    [..._classPrefix3, 2774],
    [2672, 2026, 2748, 942, 1022, 622, 2758, 2696, 1003],
    [..._classPrefix4, 2763],
    [..._classPrefix4, 2764],
    [..._classPrefix4, 2774],
    [2672, 2026, 2748, 942, 1022, 628, 2758, 2696, 1003],
    [..._classPrefix5, 2763],
    [..._classPrefix5, 2764],
    [..._classPrefix5, 2774],
    [2672, 2026, 2748, 942, 1022, 629, 2758, 2696, 1003],
    [..._classPrefix6, 2763],
    [..._classPrefix6, 2764],
    [..._classPrefix6, 2774],
    [2672, 2026, 2748, 942, 1022, 623, 2758, 2696, 1003],
    [..._classPrefix7, 2763],
    [..._classPrefix7, 2764],
    [..._classPrefix7, 2774],
  ];
  static const List<int> _classPrefix0 = [2672, 2026, 2748, 942, 2697, 1005, 1022, 627];
  static const List<int> _classPrefix1 = [2672, 2026, 2748, 942, 2697, 1005, 1022, 626];
  static const List<int> _classPrefix2 = [2672, 2026, 2748, 942, 2697, 1005, 1022, 624];
  static const List<int> _classPrefix3 = [2672, 2026, 2748, 942, 2697, 1005, 1022, 625];
  static const List<int> _classPrefix4 = [2672, 2026, 2748, 942, 2697, 1005, 1022, 622];
  static const List<int> _classPrefix5 = [2672, 2026, 2748, 942, 2697, 1005, 1022, 628];
  static const List<int> _classPrefix6 = [2672, 2026, 2748, 942, 2697, 1005, 1022, 629];
  static const List<int> _classPrefix7 = [2672, 2026, 2748, 942, 2697, 1005, 1022, 623];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0], [1], [2], [3], [4], [5], [6], [7], [8], [9], [10], [11], [12], [13], [14], [15], [16], [17], [18],
    [19], [20], [21], [22], [23], [24], [25], [26], [27], [28], [29], [30], [31],
  ];
}
