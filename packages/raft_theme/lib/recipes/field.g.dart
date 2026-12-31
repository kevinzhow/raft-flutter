// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `field`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `size` axis of `field` (default `md`); `css` is the value as written in the raft-ui source.
enum RaftFieldRecipeSize {
  sm('sm'), md('md');
  const RaftFieldRecipeSize(this.css); final String css;
}

/// Resolved slots of [RaftFieldRecipe].
class RaftFieldRecipeStyle {
  const RaftFieldRecipeStyle({
    required this.root, required this.item, required this.label, required this.description,
    required this.error});
  final RaftSlotStyle root, item, label, description, error;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'item': item, 'label': label, 'description': description, 'error': error};
}

/// raft-ui recipe `field` (`dist/components/field/field.mjs`, index.mjs:9246).
///
/// Used by: Field, FieldDescription, FieldError, FieldItem, FieldLabel.
abstract final class RaftFieldRecipe {
  static const String recipeName = 'field';
  static const List<String> slotNames = ['root', 'item', 'label', 'description', 'error'];
  static const List<RaftRecipeAxis> axes = [RaftRecipeAxis('size', ['sm', 'md'], 'md', false)];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftFieldRecipeStyle resolve({
    RaftFieldRecipeSize? size, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([size?.css], states, tokens);
    return RaftFieldRecipeStyle(root: s[0], item: s[1], label: s[2], description: s[3], error: s[4]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1744, 1522, 1527, 1589],
    [..._classPrefix0, 2841],
    [1001, 2986, 1690, 1579, 2855, 2841, 1580],
    [2986, 1690, 2841, 2852],
    [2986, 1690, 2841, 1580, 2846],
    [..._classPrefix0, 2849],
    [1001, 2986, 1690, 1579, 2855, 2849, 1580],
  ];
  static const List<int> _classPrefix0 = [1745, 1522, 2051, 1590, 166, 100, 128, 145];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4], [0, 5, 6, 3, 4],
  ];
}
