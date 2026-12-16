// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `status`.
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
    [2665, 2022, 2741, 938, 1018, 625, 2751, 2689, 999],
    [..._classPrefix0, 2756],
    [..._classPrefix0, 2757],
    [..._classPrefix0, 2767],
    [2665, 2022, 2741, 938, 1018, 624, 2751, 2689, 999],
    [..._classPrefix1, 2756],
    [..._classPrefix1, 2757],
    [..._classPrefix1, 2767],
    [2665, 2022, 2741, 938, 1018, 622, 2751, 2689, 999],
    [..._classPrefix2, 2756],
    [..._classPrefix2, 2757],
    [..._classPrefix2, 2767],
    [2665, 2022, 2741, 938, 1018, 623, 2751, 2689, 999],
    [..._classPrefix3, 2756],
    [..._classPrefix3, 2757],
    [..._classPrefix3, 2767],
    [2665, 2022, 2741, 938, 1018, 620, 2751, 2689, 999],
    [..._classPrefix4, 2756],
    [..._classPrefix4, 2757],
    [..._classPrefix4, 2767],
    [2665, 2022, 2741, 938, 1018, 626, 2751, 2689, 999],
    [..._classPrefix5, 2756],
    [..._classPrefix5, 2757],
    [..._classPrefix5, 2767],
    [2665, 2022, 2741, 938, 1018, 627, 2751, 2689, 999],
    [..._classPrefix6, 2756],
    [..._classPrefix6, 2757],
    [..._classPrefix6, 2767],
    [2665, 2022, 2741, 938, 1018, 621, 2751, 2689, 999],
    [..._classPrefix7, 2756],
    [..._classPrefix7, 2757],
    [..._classPrefix7, 2767],
  ];
  static const List<int> _classPrefix0 = [2665, 2022, 2741, 938, 2690, 1001, 1018, 625];
  static const List<int> _classPrefix1 = [2665, 2022, 2741, 938, 2690, 1001, 1018, 624];
  static const List<int> _classPrefix2 = [2665, 2022, 2741, 938, 2690, 1001, 1018, 622];
  static const List<int> _classPrefix3 = [2665, 2022, 2741, 938, 2690, 1001, 1018, 623];
  static const List<int> _classPrefix4 = [2665, 2022, 2741, 938, 2690, 1001, 1018, 620];
  static const List<int> _classPrefix5 = [2665, 2022, 2741, 938, 2690, 1001, 1018, 626];
  static const List<int> _classPrefix6 = [2665, 2022, 2741, 938, 2690, 1001, 1018, 627];
  static const List<int> _classPrefix7 = [2665, 2022, 2741, 938, 2690, 1001, 1018, 621];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0], [1], [2], [3], [4], [5], [6], [7], [8], [9], [10], [11], [12], [13], [14], [15], [16], [17], [18],
    [19], [20], [21], [22], [23], [24], [25], [26], [27], [28], [29], [30], [31],
  ];
}
