// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `buttonSplitMenu`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `variant` axis of `buttonSplitMenu` (default `default`); `css` is the value as written in the raft-ui source.
enum RaftButtonSplitMenuRecipeVariant {
  primary('primary'), warning('warning'), danger('danger'), default_('default');
  const RaftButtonSplitMenuRecipeVariant(this.css); final String css;
}

/// `size` axis of `buttonSplitMenu` (default `md`); `css` is the value as written in the raft-ui source.
enum RaftButtonSplitMenuRecipeSize {
  md('md'), lg('lg');
  const RaftButtonSplitMenuRecipeSize(this.css); final String css;
}

/// Resolved slots of [RaftButtonSplitMenuRecipe].
class RaftButtonSplitMenuRecipeStyle {
  const RaftButtonSplitMenuRecipeStyle({required this.base});
  final RaftSlotStyle base;
  Map<String, RaftSlotStyle> get slots => {'base': base};
}

/// raft-ui recipe `buttonSplitMenu` (`dist/components/button/button-split.mjs`, index.mjs:10967).
///
/// Used by: ButtonSplitMenu.
abstract final class RaftButtonSplitMenuRecipe {
  static const String recipeName = 'buttonSplitMenu';
  static const List<String> slotNames = ['base'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('variant', ['primary', 'warning', 'danger', 'default'], 'default', false),
    RaftRecipeAxis('size', ['md', 'lg'], 'md', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftButtonSplitMenuRecipeStyle resolve({
    RaftButtonSplitMenuRecipeVariant? variant, RaftButtonSplitMenuRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([variant?.css, size?.css], states, tokens);
    return RaftButtonSplitMenuRecipeStyle(base: s[0]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2314, 2709, 2633, 2683, 1565, 785, 1394, 2957, 754],
    [2314, 2709, 2633, 2683, 1565, 785, 1394, 2959, 2277, 753, 2221],
    [2314, 2709, 2633, 2683, 1565, 785, 1393, 2957, 754],
    [2314, 2709, 2633, 2683, 1565, 785, 1393, 2959, 2277, 753, 2221],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0], [1], [0], [1], [0], [1], [2], [3],
  ];
}
