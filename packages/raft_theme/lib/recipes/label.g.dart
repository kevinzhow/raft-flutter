// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `label`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `size` axis of `label` (default `md`); `css` is the value as written in the raft-ui source.
enum RaftLabelRecipeSize {
  sm('sm'), md('md');
  const RaftLabelRecipeSize(this.css); final String css;
}

/// Resolved slots of [RaftLabelRecipe].
class RaftLabelRecipeStyle {
  const RaftLabelRecipeStyle({required this.root, required this.asterisk, required this.sub});
  final RaftSlotStyle root, asterisk, sub;
  Map<String, RaftSlotStyle> get slots => {'root': root, 'asterisk': asterisk, 'sub': sub};
}

/// raft-ui recipe `label` (`dist/components/label/label.mjs`, index.mjs:9145).
///
/// Used by: Label, LabelAsterisk, LabelSub.
abstract final class RaftLabelRecipe {
  static const String recipeName = 'label';
  static const List<String> slotNames = ['root', 'asterisk', 'sub'];
  static const List<RaftRecipeAxis> axes = [RaftRecipeAxis('size', ['sm', 'md'], 'md', false)];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftLabelRecipeStyle resolve({
    RaftLabelRecipeSize? size, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([size?.css], states, tokens);
    return RaftLabelRecipeStyle(root: s[0], asterisk: s[1], sub: s[2]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [..._classPrefix0, 2841, 1580],
    [1691, 2852],
    [2369, 1691, 1578, 2907, 2852],
    [..._classPrefix0, 2849, 1580],
  ];
  static const List<int> _classPrefix0 = [1751, 2027, 2976, 2049, 1588, 1062, 2726, 1285, 1292, 1579, 2855];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2], [3, 1, 2],
  ];
}
