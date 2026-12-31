// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `textLinkVariants`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `variant` axis of `textLinkVariants` (default `muted`); `css` is the value as written in the raft-ui source.
enum RaftTextLinkRecipeVariant {
  muted('muted'), strong('strong');
  const RaftTextLinkRecipeVariant(this.css); final String css;
}

/// Resolved slots of [RaftTextLinkRecipe].
class RaftTextLinkRecipeStyle {
  const RaftTextLinkRecipeStyle({required this.base});
  final RaftSlotStyle base;
  Map<String, RaftSlotStyle> get slots => {'base': base};
}

/// raft-ui recipe `textLinkVariants` (`dist/components/text-link/text-link.mjs`, index.mjs:2272).
///
/// Used by: TextLink.
abstract final class RaftTextLinkRecipe {
  static const String recipeName = 'textLinkVariants';
  static const List<String> slotNames = ['base'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('variant', ['muted', 'strong'], 'muted', false),
    RaftRecipeAxis('inline', ['true', 'false'], null, true)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftTextLinkRecipeStyle resolve({
    RaftTextLinkRecipeVariant? variant, bool? inline, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([variant?.css, inline?.toString()], states, tokens);
    return RaftTextLinkRecipeStyle(base: s[0]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    _classPrefix1,
    [..._classPrefix1, 1039, 824, 837, 825],
    _classPrefix2,
    [..._classPrefix2, 1039, 824, 837, 825],
  ];
  static const List<int> _classPrefix0 = [2697, 1456, 2930, 2398, 2464, 1562, 1471, 1481];
  static const List<int> _classPrefix1 = [..._classPrefix0, 1576, 2855, 1953];
  static const List<int> _classPrefix2 = [..._classPrefix0, 1580, 2850];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0], [1], [0], [2], [3], [2],
  ];
}
