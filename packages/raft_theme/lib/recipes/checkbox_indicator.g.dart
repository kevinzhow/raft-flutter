// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `checkboxIndicator`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `shape` axis of `checkboxIndicator` (default `square`); `css` is the value as written in the raft-ui source.
enum RaftCheckboxIndicatorRecipeShape {
  square('square'), circle('circle');
  const RaftCheckboxIndicatorRecipeShape(this.css); final String css;
}

/// Resolved slots of [RaftCheckboxIndicatorRecipe].
class RaftCheckboxIndicatorRecipeStyle {
  const RaftCheckboxIndicatorRecipeStyle({required this.root});
  final RaftSlotStyle root;
  Map<String, RaftSlotStyle> get slots => {'root': root};
}

/// raft-ui recipe `checkboxIndicator` (`dist/components/checkbox/checkbox-indicator.mjs`, index.mjs:5142).
///
/// Used by: CheckboxIndicator.
abstract final class RaftCheckboxIndicatorRecipe {
  static const String recipeName = 'checkboxIndicator';
  static const List<String> slotNames = ['root'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('shape', ['square', 'circle'], 'square', false),
    RaftRecipeAxis('checked', ['true', 'false'], null, true),
    RaftRecipeAxis('disabled', ['true', 'false'], 'false', false),
    RaftRecipeAxis('previewOnHover', ['true', 'false'], 'false', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftCheckboxIndicatorRecipeStyle resolve({
    RaftCheckboxIndicatorRecipeShape? shape, bool? checked, bool? disabled, bool? previewOnHover,
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([shape?.css, checked?.toString(), disabled?.toString(), previewOnHover?.toString()], states, tokens);
    return RaftCheckboxIndicatorRecipeStyle(root: s[0]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [..._classPrefix1, 1731],
    _classPrefix1,
    [..._classPrefix2, 1731],
    _classPrefix2,
    [..._classPrefix3, 2726, 1012, 960, 2864],
    [..._classPrefix3, 1011, 959, 2853, 2726],
    [..._classPrefix4, 1731],
    _classPrefix4,
    [..._classPrefix5, 1731],
    _classPrefix5,
    [..._classPrefix6, 2726, 1012, 960, 2864],
    [..._classPrefix6, 1011, 959, 2853, 2726],
  ];
  static const List<int> _classPrefix0 = [2027, 2769, 2748, 2049, 2054, 2726, 2711, 1005];
  static const List<int> _classPrefix1 = [..._classPrefix0, 501, 486, 517, 2883, 1012, 956];
  static const List<int> _classPrefix2 = [..._classPrefix0, 1019, 501, 486, 517, 973, 2883];
  static const List<int> _classPrefix3 = [2027, 2769, 2748, 2049, 2054, 2711, 1005, 501, 486, 517];
  static const List<int> _classPrefix4 = [2027, 2769, 2748, 2049, 2054, 2726, 1005, 501, 486, 517, 2706, 2883, 1012, 956];
  static const List<int> _classPrefix5 = [2027, 2769, 2748, 2049, 2054, 2726, 1005, 1019, 501, 486, 517, 2706, 973, 2883];
  static const List<int> _classPrefix6 = [2027, 2769, 2748, 2049, 2054, 1005, 501, 486, 517, 2706];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0], [1], [2], [3], [4], [4], [5], [5], [0], [1], [2], [3], [6], [7], [8], [9], [10], [10], [11], [11],
    [6], [7], [8], [9],
  ];
}
